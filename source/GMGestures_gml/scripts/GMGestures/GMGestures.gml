// GMGestures: recognises shapes drawn with a mouse or a finger, all in GML.
// Uses the $1, $P and $Q recognisers of Wobbrock, Wilson, Li, Anthony and Vatavu (BSD licence: see LICENSE-THIRD-PARTY.txt).
// Every public function starts with gestures_. Names that start with __gestures_ are inside workings.

#macro GESTURES_VERSION "1.0.0"
/// $Q: strokes in any order and direction (the default)
#macro GESTURES_DOLLAR_Q 0
/// $P: the same as $Q without its shortcuts: much slower, about as accurate
#macro GESTURES_DOLLAR_P 1
/// $1: the strokes in the order and direction drawn, optionally turned; the fastest
#macro GESTURES_DOLLAR_1 2

// How far apart the points of a shape are, after it is made the same size: the RMS distance from its middle is 100.
#macro __GESTURES_SIZE 100
// Half the width of the lookup table's square: points further out than this share its edge cells.
#macro __GESTURES_HALF 250
// How much a point's direction counts, against its place, when the direction matters.
#macro __GESTURES_DIR_WEIGHT 3125
// Confidence 1 means the runner-up is at least this much further away than the best (1.5 = 50 % further).
#macro __GESTURES_CONF_RATIO 1.5

// ---- recognisers ----------------------------------------------------------------------------------------------------

/// @func gestures_create([algorithm], [builtin])
/// @desc Makes a recogniser: a set of templates (example drawings, each with a label) and the settings to compare
/// @desc drawings with them. `algorithm` is GESTURES_DOLLAR_Q (the default), GESTURES_DOLLAR_P or GESTURES_DOLLAR_1.
/// @desc `builtin` (true by default) adds the built-in shapes; pass false to start empty and add your own.
/// @returns {struct} the recogniser
function gestures_create(algorithm = GESTURES_DOLLAR_Q, builtin = true) {
    var r = {
        algorithm: GESTURES_DOLLAR_Q,
        directional: false,
        rotation: 0,
        n: 24,
        lut_size: 8,
        min_similarity: 0.7,
        min_confidence: 0.3,
        templates: [],
        // scratch, reused by every call so recognising makes almost nothing for the garbage collector
        raw_x: [], raw_y: [], raw_s: [],
        cand: undefined,
        rx: [], ry: [], rux: [], ruy: [], rem: [],
        order_buf: [], key_buf: [],
    };
    gestures_set_algorithm(r, algorithm);
    if (builtin) gestures_add_builtin(r);
    return r;
}

/// @func gestures_set_algorithm(recogniser, algorithm)
/// @desc GESTURES_DOLLAR_Q: compares the drawing's points as a cloud, so the strokes may come in any order and either
/// @desc direction. GESTURES_DOLLAR_P: the same idea without $Q's shortcuts: about 40 times slower, about as accurate;
/// @desc for checking $Q's answers or for small template sets. GESTURES_DOLLAR_1: compares the points in the order they
/// @desc were drawn, so the order and direction of the strokes count, and can allow for a turned drawing
/// @desc (gestures_set_rotation). The fastest: about half $Q's time.
function gestures_set_algorithm(recogniser, algorithm) {
    if (algorithm != GESTURES_DOLLAR_P && algorithm != GESTURES_DOLLAR_1) algorithm = GESTURES_DOLLAR_Q;
    recogniser.algorithm = algorithm;
}

/// @func gestures_set_directional(recogniser, directional)
/// @desc For $Q and $P: true makes the direction of each stroke count (a line drawn left to right is not one drawn right
/// @desc to left), while the order of the strokes stays free. $1 always takes the direction into account.
/// @desc Shapes added with `either` = true are still taken both ways round.
function gestures_set_directional(recogniser, directional) {
    recogniser.directional = directional ? true : false;
}

/// @func gestures_set_rotation(recogniser, degrees)
/// @desc For $1: how far a drawing may be turned, either way, and still match (0, the default, = not at all; up to 180).
/// @desc A game usually wants 0 or a little, so an arrow up is not an arrow right.
function gestures_set_rotation(recogniser, degrees) {
    recogniser.rotation = clamp(abs(degrees), 0, 180);
}

/// @func gestures_set_threshold(recogniser, similarity, [confidence])
/// @desc Below these a drawing is "no match": `similarity` from 0 to 1 (0.7 by default), `confidence` from 0 to 1 (0.3
/// @desc by default). Raise them to turn down sloppy drawings, lower them to accept more.
function gestures_set_threshold(recogniser, similarity, confidence = undefined) {
    recogniser.min_similarity = clamp(similarity, 0, 1);
    if (confidence != undefined) recogniser.min_confidence = clamp(confidence, 0, 1);
}

/// @func gestures_set_points(recogniser, points)
/// @desc How many points each drawing is turned into before it is compared (8 to 64, 24 by default). More is a little
/// @desc more accurate and slower ($Q and $P get slower with the square of it).
function gestures_set_points(recogniser, points) {
    points = clamp(floor(points + 0.5), 8, 64);
    if (points == recogniser.n) return;
    recogniser.n = points;
    recogniser.cand = undefined;
    var t = recogniser.templates;
    for (var i = 0; i < array_length(t); i++) __gestures_prepare(recogniser, t[i]);
}

// ---- templates ------------------------------------------------------------------------------------------------------

/// @func gestures_add(recogniser, label, strokes, [either])
/// @desc Adds an example drawing with its label. Add a few (3 to 5) examples of each label, drawn as your players will
/// @desc draw them. `strokes` is an array of strokes, each an array of numbers x0, y0, x1, y1, ... (the shape of
/// @desc gestures_capture_strokes). Size and place don't matter. `either` (false by default) says the shape may be
/// @desc drawn either way round: a directional recogniser then also takes it reversed.
/// @returns {real} the number of templates now, or -1 if the strokes hold no points
function gestures_add(recogniser, label, strokes, either = false) {
    var packed = __gestures_pack(strokes);
    if (packed == undefined) return -1;
    __gestures_add_packed(recogniser, string(label), packed, either ? true : false);
    return array_length(recogniser.templates);
}

/// @func gestures_add_builtin(recogniser, [labels])
/// @desc Adds the built-in shapes: circle, triangle, square, star, x, plus, check, caret, v, zigzag, lightning, spiral,
/// @desc heart, wave, infinity, pigtail, arrow_right, arrow_left, arrow_up, arrow_down, line, line_vertical, hourglass, m.
/// @desc `labels`, an array, adds only those. Each is one example drawn the usual way; arrows are two strokes, the
/// @desc line first; x and plus are two strokes.
/// @returns {real} the number of templates now
function gestures_add_builtin(recogniser, labels = undefined) {
    var b = __gestures_builtin_shapes();
    for (var i = 0; i < array_length(b); i++) {
        var e = b[i];
        if (is_array(labels) && !__gestures_in(labels, e[0])) continue;
        __gestures_add_packed(recogniser, e[0], __gestures_pack(e[2]), e[1]);
    }
    return array_length(recogniser.templates);
}

/// @func gestures_builtin_labels()
/// @desc The labels of the built-in shapes, each once, in the order gestures_add_builtin adds them. Some shapes have more
/// @desc than one example (the ways people draw them), so there are more templates than labels.
/// @returns {array} labels
function gestures_builtin_labels() {
    var b = __gestures_builtin_shapes(), out = [];
    for (var i = 0; i < array_length(b); i++) if (!__gestures_in(out, b[i][0])) array_push(out, b[i][0]);
    return out;
}

/// @func gestures_remove(recogniser, label)
/// @desc Removes every example with this label.
/// @returns {real} how many were removed
function gestures_remove(recogniser, label) {
    var t = recogniser.templates, n = 0;
    label = string(label);
    for (var i = array_length(t) - 1; i >= 0; i--) {
        if (t[i].label != label) continue;
        if (!t[i].twin) n++;
        array_delete(t, i, 1);
    }
    return n;
}

/// @func gestures_clear(recogniser)
/// @desc Removes all templates.
function gestures_clear(recogniser) {
    recogniser.templates = [];
}

/// @func gestures_count(recogniser, [label])
/// @desc How many examples the recogniser holds, of one label or of all.
/// @returns {real} count
function gestures_count(recogniser, label = undefined) {
    var t = recogniser.templates, n = 0;
    for (var i = 0; i < array_length(t); i++) {
        if (t[i].twin) continue;
        if (label == undefined || t[i].label == string(label)) n++;
    }
    return n;
}

/// @func gestures_labels(recogniser)
/// @desc The different labels the recogniser knows, in the order they were first added.
/// @returns {array} labels
function gestures_labels(recogniser) {
    var t = recogniser.templates, out = [];
    for (var i = 0; i < array_length(t); i++) if (!__gestures_in(out, t[i].label)) array_push(out, t[i].label);
    return out;
}

/// @func gestures_template_strokes(recogniser, label, [example])
/// @desc The strokes of an example of a label (the first by default), in a box 1000 wide, to draw it as a hint.
/// @returns {array} strokes, or undefined if there is no such example
function gestures_template_strokes(recogniser, label, example = 0) {
    var t = recogniser.templates, k = 0;
    for (var i = 0; i < array_length(t); i++) {
        if (t[i].twin || t[i].label != string(label)) continue;
        if (k == example) return t[i].strokes;
        k++;
    }
    return undefined;
}

// ---- recognising ----------------------------------------------------------------------------------------------------

/// @func gestures_recognize(recogniser, strokes)
/// @desc Compares a drawing with the templates. The result is a struct:
/// @desc `gesture`: the label it matched, or "" for no match (below the thresholds of gestures_set_threshold);
/// @desc `best`: the nearest label even when it didn't match ("" when nothing comes within a similarity of 0.5, or of
/// @desc the threshold if that is lower); `similarity`: its score from 0 (nothing alike) to 1 (the
/// @desc same shape); `confidence`: from 0 (the runner-up is as near) to 1 (the runner-up is at least half as far again);
/// @desc `second`: the runner-up's label ("" if none); `matched`: true when `gesture` isn't "".
/// @returns {struct} the result
function gestures_recognize(recogniser, strokes) {
    var res = { gesture: "", best: "", second: "", similarity: 0, confidence: 0, matched: false };
    var c = __gestures_candidate(recogniser, strokes);
    if (c == undefined) return res;
    var alg = recogniser.algorithm, dir = recogniser.directional || alg == GESTURES_DOLLAR_1;
    var t = recogniser.templates, nt = array_length(t), n = c.n;
    var best_label = undefined, da, db = infinity, i, k, tp, bound, d;
    var cap = __GESTURES_CONF_RATIO * __GESTURES_CONF_RATIO;
    // nothing further than similarity 0.5 (or the threshold, if lower) can match: don't spend time on it
    var far = (1 - min(0.5, recogniser.min_similarity)) * __gestures_scale(alg, dir);
    da = (alg == GESTURES_DOLLAR_Q) ? far * far * n * (n + 1) / 2 : far;
    if (recogniser.min_similarity <= 0) da = infinity;
    if (alg == GESTURES_DOLLAR_Q) {
        // $Q: lower bounds first, then the most promising templates first, giving up on each as soon as it can't win
        var w = dir ? __GESTURES_DIR_WEIGHT : 0;
        // two start points from each side, half the points apart: $Q tries sqrt(n) of them; two gave the same results
        // on our recordings in half the time
        var step = n div 2, order = recogniser.order_buf, key = recogniser.key_buf, m = 0, j, kk;
        for (i = 0; i < nt; i++) {
            tp = t[i];
            if (tp.twin && !dir) continue;
            kk = __gestures_lower_bound(c, tp, step, w);
            // insertion sort, nearest first
            j = m;
            while (j > 0 && key[j - 1] > kk) {
                key[j] = key[j - 1];
                order[j] = order[j - 1];
                j--;
            }
            key[j] = kk;
            order[j] = i;
            m++;
        }
        for (k = 0; k < m; k++) {
            // nearest first: once a bound reaches the most any template could still need, none of the rest can
            if (key[k] >= ((best_label == undefined) ? da : cap * da)) break;
            tp = t[order[k]];
            // until something comes near, look only for that; a runner-up only counts next to a best
            bound = (tp.label == best_label || best_label == undefined) ? da : min(db, cap * da);
            if (key[k] >= bound) continue;
            d = __gestures_match_q(recogniser, c, tp, bound, w, step);
            if (d < bound) {
                if (tp.label == best_label) da = d;
                else if (d < da) {
                    if (best_label != undefined) {
                        db = da;
                        res.second = best_label;
                    }
                    best_label = tp.label;
                    da = d;
                } else {
                    db = d;
                    res.second = tp.label;
                }
            }
        }
        da = sqrt(da / (n * (n + 1) / 2));
        db = sqrt(db / (n * (n + 1) / 2));
    } else {
        var w2 = dir ? __GESTURES_DIR_WEIGHT : 0;
        for (i = 0; i < nt; i++) {
            tp = t[i];
            if (tp.twin && !dir) continue;
            bound = (tp.label == best_label || best_label == undefined) ? da : min(db, __GESTURES_CONF_RATIO * da);
            if (alg == GESTURES_DOLLAR_P) d = __gestures_match_p(recogniser, c, tp, bound, w2);
            else d = __gestures_match_1(c, tp, bound, recogniser.rotation);
            if (d < bound) {
                if (tp.label == best_label) da = d;
                else if (d < da) {
                    if (best_label != undefined) {
                        db = da;
                        res.second = best_label;
                    }
                    best_label = tp.label;
                    da = d;
                } else {
                    db = d;
                    res.second = tp.label;
                }
            }
        }
    }
    if (best_label == undefined) {
        res.second = "";
        return res;
    }
    res.best = best_label;
    res.similarity = clamp(1 - da / __gestures_scale(alg, dir), 0, 1);
    if (da <= 0) res.confidence = (db > 0) ? 1 : 0;
    else res.confidence = clamp((db - da) / ((__GESTURES_CONF_RATIO - 1) * da), 0, 1);
    res.matched = res.similarity >= recogniser.min_similarity && res.confidence >= recogniser.min_confidence;
    if (res.matched) res.gesture = best_label;
    return res;
}

/// @func gestures_ranking(recogniser, strokes)
/// @desc Every label with its similarity to the drawing, nearest first: an array of structs { label, similarity }.
/// @desc Slower than gestures_recognize (it takes no shortcuts); for showing how near each shape was, or for tuning.
/// @returns {array} the ranking
function gestures_ranking(recogniser, strokes) {
    var out = [], c = __gestures_candidate(recogniser, strokes);
    if (c == undefined) return out;
    var alg = recogniser.algorithm, dir = recogniser.directional || alg == GESTURES_DOLLAR_1;
    var t = recogniser.templates, n = c.n, labels = [], dist = [], i, d, k;
    var w = dir ? __GESTURES_DIR_WEIGHT : 0, step = n div 2;
    for (i = 0; i < array_length(t); i++) {
        if (t[i].twin && !dir) continue;
        if (alg == GESTURES_DOLLAR_Q) {
            __gestures_lower_bound(c, t[i], step, w);
            d = sqrt(__gestures_match_q(recogniser, c, t[i], infinity, w, step) / (n * (n + 1) / 2));
        } else if (alg == GESTURES_DOLLAR_P) d = __gestures_match_p(recogniser, c, t[i], infinity, w);
        else d = __gestures_match_1(c, t[i], infinity, recogniser.rotation);
        k = __gestures_index(labels, t[i].label);
        if (k < 0) {
            array_push(labels, t[i].label);
            array_push(dist, d);
        } else if (d < dist[k]) dist[k] = d;
    }
    var sc = __gestures_scale(alg, dir);
    for (i = 0; i < array_length(labels); i++) {
        // insertion by distance, nearest first; equal distances keep the order the labels were added in
        var e = { label: labels[i], similarity: clamp(1 - dist[i] / sc, 0, 1), dist: dist[i] };
        k = array_length(out);
        while (k > 0 && out[k - 1].dist > e.dist) k--;
        array_insert(out, k, e);
    }
    for (i = 0; i < array_length(out); i++) variable_struct_remove(out[i], "dist");
    return out;
}

// ---- saving and loading ---------------------------------------------------------------------------------------------

/// @func gestures_to_json(recogniser)
/// @desc All the templates as JSON text, to save or send. The points are whole numbers in a box 1000 wide, so the text
/// @desc is the same on every platform.
/// @returns {string} JSON
function gestures_to_json(recogniser) {
    var t = recogniser.templates, s = "{\"gmgestures\":1,\"templates\":[", first = true;
    for (var i = 0; i < array_length(t); i++) {
        if (t[i].twin) continue;
        s += (first ? "\n" : ",\n") + "{\"label\":" + __gestures_quote(t[i].label) + ",\"either\":" + (t[i].either ? "true" : "false") + ",\"strokes\":[";
        first = false;
        var st = t[i].strokes;
        for (var k = 0; k < array_length(st); k++) {
            var a = st[k], p = "[";
            for (var j = 0; j < array_length(a); j++) p += (j ? "," : "") + string(a[j]);
            s += (k ? "," : "") + p + "]";
        }
        s += "]}";
    }
    return s + "\n]}\n";
}

/// @func gestures_from_json(recogniser, json, [replace])
/// @desc Reads templates written by gestures_to_json. `replace` (true by default) removes the recogniser's templates
/// @desc first; false adds to them. A text that isn't a template set changes nothing.
/// @returns {real} how many examples were read, or -1 if the text isn't a template set
function gestures_from_json(recogniser, json, replace = true) {
    var data;
    try {
        data = json_parse(json);
    } catch (e) {
        return -1;
    }
    if (!is_struct(data)) return -1;
    var list = data[$ "templates"];
    if (!is_array(list)) return -1;
    var keep = [], i, e2, packed;
    for (i = 0; i < array_length(list); i++) {
        e2 = list[i];
        if (!is_struct(e2)) return -1;
        packed = __gestures_pack(e2[$ "strokes"]);
        if (packed == undefined || e2[$ "label"] == undefined) return -1;
        array_push(keep, [string(e2[$ "label"]), packed, e2[$ "either"] == true]);
    }
    if (replace) recogniser.templates = [];
    for (i = 0; i < array_length(keep); i++) __gestures_add_packed(recogniser, keep[i][0], keep[i][1], keep[i][2]);
    return array_length(keep);
}

/// @func gestures_save(recogniser, filename)
/// @desc Writes the templates to a file (in the game's save area; in a browser, its local storage).
/// @returns {bool} true when written
function gestures_save(recogniser, filename) {
    var f = file_text_open_write(filename);
    if (f < 0) return false;
    file_text_write_string(f, gestures_to_json(recogniser));
    file_text_close(f);
    return true;
}

/// @func gestures_load(recogniser, filename, [replace])
/// @desc Reads templates from a file written by gestures_save, or an included file. `replace` as in gestures_from_json.
/// @returns {real} how many examples were read, or -1 if there is no such file or it isn't a template set
function gestures_load(recogniser, filename, replace = true) {
    if (!file_exists(filename)) return -1;
    var f = file_text_open_read(filename), s = "";
    if (f < 0) return -1;
    while (!file_text_eof(f)) {
        s += file_text_read_string(f) + "\n";
        file_text_readln(f);
    }
    file_text_close(f);
    return gestures_from_json(recogniser, s, replace);
}

// ---- drawing --------------------------------------------------------------------------------------------------------

/// @func gestures_draw_strokes(strokes, x, y, width, height, [line_width], [start_dots])
/// @desc Draws strokes fitted into a box (keeping their shape), in the current draw colour: a template as a hint, or what
/// @desc the player drew. `start_dots` (false by default) marks where each stroke starts, for direction-aware runes.
function gestures_draw_strokes(strokes, x, y, width, height, line_width = 3, start_dots = false) {
    if (!is_array(strokes)) return;
    var x0 = infinity, y0 = infinity, x1 = -infinity, y1 = -infinity, i, j, a;
    for (i = 0; i < array_length(strokes); i++) {
        a = strokes[i];
        for (j = 0; j + 1 < array_length(a); j += 2) {
            x0 = min(x0, a[j]);
            x1 = max(x1, a[j]);
            y0 = min(y0, a[j + 1]);
            y1 = max(y1, a[j + 1]);
        }
    }
    if (x0 > x1) return;
    var pad = line_width, s = min((width - 2 * pad) / max(x1 - x0, 1), (height - 2 * pad) / max(y1 - y0, 1));
    var ox = x + width / 2 - (x0 + x1) / 2 * s, oy = y + height / 2 - (y0 + y1) / 2 * s;
    for (i = 0; i < array_length(strokes); i++) {
        a = strokes[i];
        for (j = 0; j + 3 < array_length(a); j += 2) {
            draw_line_width(ox + a[j] * s, oy + a[j + 1] * s, ox + a[j + 2] * s, oy + a[j + 3] * s, line_width);
            draw_circle(ox + a[j + 2] * s, oy + a[j + 3] * s, line_width / 2, false);
        }
        if (array_length(a) >= 2) draw_circle(ox + a[0] * s, oy + a[1] * s, start_dots ? line_width * 1.6 : line_width / 2, false);
    }
}

// ---- inside workings ------------------------------------------------------------------------------------------------

/// The distance at which the similarity reaches 0, for each algorithm: chosen with the recordings of the self-test so a
/// similarity of 0.75 separated their shapes from scribbles about equally well in each. The default threshold, 0.7 with a
/// confidence of 0.3, was then chosen on drawings by a person (datafiles/gestures/people.json), which score lower.
function __gestures_scale(alg, dir) {
    if (alg == GESTURES_DOLLAR_P) return dir ? 100 : 80;
    if (alg == GESTURES_DOLLAR_1) return 110;
    return dir ? 110 : 100;
}

function __gestures_in(arr, v) {
    return __gestures_index(arr, v) >= 0;
}

function __gestures_index(arr, v) {
    for (var i = 0; i < array_length(arr); i++) if (arr[i] == v) return i;
    return -1;
}

function __gestures_quote(s) {
    var out = "\"", i, ch, o;
    for (i = 1; i <= string_length(s); i++) {
        ch = string_char_at(s, i);
        o = ord(ch);
        if (ch == "\"" || ch == "\\") out += "\\" + ch;
        else if (o < 32) out += "\\u00" + string_char_at("0123456789abcdef", (o div 16) + 1) + string_char_at("0123456789abcdef", (o mod 16) + 1);
        else out += ch;
    }
    return out + "\"";
}

/// The strokes as whole numbers in a box 1000 wide (the shape kept), dropping what isn't a point; undefined if none.
function __gestures_pack(strokes) {
    if (!is_array(strokes)) return undefined;
    var x0 = infinity, y0 = infinity, x1 = -infinity, y1 = -infinity, i, j, a, vx, vy, good = [];
    for (i = 0; i < array_length(strokes); i++) {
        a = strokes[i];
        if (!is_array(a)) continue;
        var pts = [];
        for (j = 0; j + 1 < array_length(a); j += 2) {
            vx = a[j];
            vy = a[j + 1];
            if (!is_numeric(vx) || !is_numeric(vy)) continue;
            if (is_nan(vx) || is_nan(vy) || is_infinity(vx) || is_infinity(vy)) continue;
            array_push(pts, real(vx), real(vy));
            x0 = min(x0, vx);
            x1 = max(x1, vx);
            y0 = min(y0, vy);
            y1 = max(y1, vy);
        }
        if (array_length(pts) > 0) array_push(good, pts);
    }
    if (array_length(good) == 0) return undefined;
    var s = 1000 / max(x1 - x0, y1 - y0, 0.000000001), out = [];
    for (i = 0; i < array_length(good); i++) {
        a = good[i];
        var p = array_create(array_length(a));
        for (j = 0; j < array_length(a); j += 2) {
            p[j] = floor((a[j] - x0) * s + 0.5);
            p[j + 1] = floor((a[j + 1] - y0) * s + 0.5);
        }
        array_push(out, p);
    }
    return out;
}

function __gestures_add_packed(recogniser, label, packed, either) {
    var t = { label: label, strokes: packed, either: either, twin: false };
    __gestures_prepare(recogniser, t);
    array_push(recogniser.templates, t);
    if (either) {
        // the same strokes backwards, last stroke first: what a directional recogniser compares with too
        var rev = [], i, j, a, b, m = array_length(packed);
        for (i = m - 1; i >= 0; i--) {
            a = packed[i];
            b = array_create(array_length(a));
            for (j = 0; j < array_length(a); j += 2) {
                b[j] = a[array_length(a) - 2 - j];
                b[j + 1] = a[array_length(a) - 1 - j];
            }
            array_push(rev, b);
        }
        var tw = { label: label, strokes: rev, either: true, twin: true };
        __gestures_prepare(recogniser, tw);
        array_push(recogniser.templates, tw);
    }
}

/// Fills a template's points for the recogniser's number of points.
function __gestures_prepare(recogniser, t) {
    var r = __gestures_normalize(recogniser, t.strokes, undefined, true);
    t.n = r.n;
    t.px = r.px;
    t.py = r.py;
    t.pux = r.pux;
    t.puy = r.puy;
    t.pg = r.pg;
    t.lut = r.lut;
    t.lb = array_create(r.n + 1, 0);
    t.lbn = 0;
}

/// The drawing to recognise, in the recogniser's own scratch arrays; undefined if it has no points.
function __gestures_candidate(recogniser, strokes) {
    if (!is_array(strokes) || array_length(recogniser.templates) == 0) return undefined;
    if (recogniser.cand == undefined || recogniser.cand.n != recogniser.n) {
        var n = recogniser.n;
        recogniser.cand = { n: n, px: array_create(n, 0), py: array_create(n, 0), pux: array_create(n, 0), puy: array_create(n, 0), pg: array_create(n, 0), lut: [], ps: array_create(n, 0) };
        recogniser.rx = array_create(n, 0);
        recogniser.ry = array_create(n, 0);
        recogniser.rux = array_create(n, 0);
        recogniser.ruy = array_create(n, 0);
        recogniser.rem = array_create(n, 0);
    }
    return __gestures_normalize(recogniser, strokes, recogniser.cand, false);
}

/// Turns strokes into n points evenly spaced along them, centred on their middle and scaled to the same size, each with
/// the direction of its stroke there and its cell in $Q's grid. Into `into` if given (reused), else into new arrays.
/// Templates (`with_lut`) also get $Q's lookup table: the nearest point to the middle of each cell.
function __gestures_normalize(recogniser, strokes, into, with_lut) {
    var n = recogniser.n, L = recogniser.lut_size;
    var xs = recogniser.raw_x, ys = recogniser.raw_y, ss = recogniser.raw_s, cnt = 0, s, k, i, st, m, vx, vy, d, dx, dy;
    for (s = 0; s < array_length(strokes); s++) {
        st = strokes[s];
        if (!is_array(st)) continue;
        m = array_length(st) - 1;
        for (k = 0; k < m; k += 2) {
            vx = st[k];
            vy = st[k + 1];
            if (!is_numeric(vx) || !is_numeric(vy)) continue;
            if (is_nan(vx) || is_nan(vy) || is_infinity(vx) || is_infinity(vy)) continue;
            if (cnt > 0) if (ss[cnt - 1] == s && xs[cnt - 1] == vx && ys[cnt - 1] == vy) continue;
            xs[cnt] = vx;
            ys[cnt] = vy;
            ss[cnt] = s;
            cnt++;
        }
    }
    if (cnt == 0) return undefined;
    var r = into;
    if (r == undefined) r = { n: n, px: array_create(n, 0), py: array_create(n, 0), pux: array_create(n, 0), puy: array_create(n, 0), pg: array_create(n, 0), lut: with_lut ? array_create(L * L, 0) : [], ps: array_create(n, 0) };
    var px = r.px, py = r.py, ps = r.ps, total = 0;
    // even spacing along the strokes (the jumps between strokes don't count)
    for (i = 1; i < cnt; i++) if (ss[i] == ss[i - 1]) {
        dx = xs[i] - xs[i - 1];
        dy = ys[i] - ys[i - 1];
        total += sqrt(dx * dx + dy * dy);
    }
    px[0] = xs[0];
    py[0] = ys[0];
    ps[0] = ss[0];
    k = 1;
    if (total > 0) {
        var gap = total / (n - 1), D = 0, qx = xs[0], qy = ys[0], qs = ss[0], f;
        i = 1;
        while (i < cnt && k < n) {
            if (ss[i] == qs) {
                dx = xs[i] - qx;
                dy = ys[i] - qy;
                d = sqrt(dx * dx + dy * dy);
                if (d > 0 && D + d >= gap) {
                    f = (gap - D) / d;
                    qx += f * dx;
                    qy += f * dy;
                    px[k] = qx;
                    py[k] = qy;
                    ps[k] = qs;
                    k++;
                    D = 0;
                    continue;
                }
                D += d;
            }
            qx = xs[i];
            qy = ys[i];
            qs = ss[i];
            i++;
        }
    }
    while (k < n) {
        px[k] = xs[cnt - 1];
        py[k] = ys[cnt - 1];
        ps[k] = ss[cnt - 1];
        k++;
    }
    // the middle to 0, 0 and the same size: the RMS distance from the middle becomes __GESTURES_SIZE
    var cx = 0, cy = 0;
    for (i = 0; i < n; i++) {
        cx += px[i];
        cy += py[i];
    }
    cx /= n;
    cy /= n;
    var rms = 0;
    for (i = 0; i < n; i++) {
        px[i] -= cx;
        py[i] -= cy;
        rms += px[i] * px[i] + py[i] * py[i];
    }
    rms = sqrt(rms / n);
    var sc = (rms > 0) ? __GESTURES_SIZE / rms : 1;
    // the size, the direction of the stroke at each point (from the unscaled points: the same directions) and the cell
    var pux = r.pux, puy = r.puy, pg = r.pg, a, b, len, cell = 2 * __GESTURES_HALF / L, gx, gy;
    for (i = 0; i < n; i++) {
        a = (i > 0 && ps[i - 1] == ps[i]) ? i - 1 : i;
        b = (i < n - 1 && ps[i + 1] == ps[i]) ? i + 1 : i;
        dx = px[b] - px[a];
        dy = py[b] - py[a];
        len = sqrt(dx * dx + dy * dy);
        if (len > 0) {
            pux[i] = dx / len;
            puy[i] = dy / len;
        } else {
            pux[i] = 0;
            puy[i] = 0;
        }
    }
    for (i = 0; i < n; i++) {
        px[i] *= sc;
        py[i] *= sc;
        gx = clamp(floor((px[i] + __GESTURES_HALF) / cell), 0, L - 1);
        gy = clamp(floor((py[i] + __GESTURES_HALF) / cell), 0, L - 1);
        pg[i] = gy * L + gx;
    }
    if (!with_lut) return r;
    var lut = r.lut, bi, bd, cxm, cym;
    for (gy = 0; gy < L; gy++) {
        cym = (gy + 0.5) * cell - __GESTURES_HALF;
        for (gx = 0; gx < L; gx++) {
            cxm = (gx + 0.5) * cell - __GESTURES_HALF;
            bi = 0;
            bd = infinity;
            for (i = 0; i < n; i++) {
                dx = px[i] - cxm;
                dy = py[i] - cym;
                d = dx * dx + dy * dy;
                if (d < bd) {
                    bd = d;
                    bi = i;
                }
            }
            lut[gy * L + gx] = bi;
        }
    }
    return r;
}

/// $Q's lower bounds of the cloud distance between the drawing c and the template t, one for each start point tried
/// (into t.lb), from the template's lookup table. Returns the smallest. ($Q also bounds the other way round with the
/// drawing's own table; leaving that out saves making the table for each drawing, and lost no accuracy in our tests.)
function __gestures_lower_bound(c, t, step, w) {
    var n = c.n, ax = c.px, ay = c.py, ag = c.pg, bx = t.px, by = t.py, blut = t.lut, lb = t.lb;
    var i = 0, j, dx, dy, d, sat = 0, lb0 = 0, k = 0, e, wq = w / 4, aux = c.pux, auy = c.puy, bux = t.pux, buy = t.puy;
    // lb[k] holds the running sum up to start point k first, then the bound for starting there
    while (i < n) {
        e = min(i + step, n);
        if (w > 0) {
            // with direction: the nearest point's direction counts too, at a quarter of its weight (an estimate, like
            // the rest of $Q's bound; at full weight it turned away too many right matches)
            for (; i < e; i++) {
                j = blut[ag[i]];
                dx = ax[i] - bx[j];
                dy = ay[i] - by[j];
                d = dx * dx + dy * dy;
                dx = aux[i] - bux[j];
                dy = auy[i] - buy[j];
                d += wq * (dx * dx + dy * dy);
                sat += d;
                lb0 += (n - i) * d;
            }
        } else for (; i < e; i++) {
            j = blut[ag[i]];
            dx = ax[i] - bx[j];
            dy = ay[i] - by[j];
            d = dx * dx + dy * dy;
            sat += d;
            lb0 += (n - i) * d;
        }
        k++;
        lb[k] = sat;  // the sum before start point k * step
    }
    // the bound of each start point
    var low = lb0, cnt = k, b;
    lb[0] = lb0;
    for (k = 1; k < cnt; k++) {
        b = lb0 + k * step * sat - n * lb[k];
        lb[k] = b;
        if (b < low) low = b;
    }
    t.lbn = cnt;
    return low;
}

/// $Q: the smallest greedy cloud distance between c and t over the start points worth trying, or `bound` if none beat
/// it. (Trying the start points nearest first prunes more, but $Q's bound is an estimate, and that turned away right
/// matches: they go in order.)
function __gestures_match_q(recogniser, c, t, bound, w, step) {
    var lb = t.lb, cnt = t.lbn, k, i = 0, d;
    for (k = 0; k < cnt; k++) {
        if (lb[k] < bound) {
            d = __gestures_cloud_q(recogniser, c, t, i, bound, w);
            if (d < bound) bound = d;
            if (lb[k] < bound) {
                d = __gestures_cloud_q(recogniser, t, c, i, bound, w);
                if (d < bound) bound = d;
            }
        }
        i += step;
    }
    return bound;
}

/// $Q's greedy matching of a's points to b's, starting at a's point `start`: each takes the nearest point of b still
/// free, earlier ones weighing more. Squared distances. Stops as soon as the sum reaches `bound`.
function __gestures_cloud_q(recogniser, a, b, start, bound, w) {
    var n = a.n, ax = a.px, ay = a.py, rx = recogniser.rx, ry = recogniser.ry, k, i = start, left = n, wt = n, s = 0, best, bk, d, dx, dy, qx, qy;
    // b's points still free, kept packed at the front: a taken point is swapped with the last free one
    array_copy(rx, 0, b.px, 0, n);
    array_copy(ry, 0, b.py, 0, n);
    if (w > 0) {
        var aux = a.pux, auy = a.puy, rux = recogniser.rux, ruy = recogniser.ruy, qux, quy, ex, ey;
        array_copy(rux, 0, b.pux, 0, n);
        array_copy(ruy, 0, b.puy, 0, n);
        repeat (n) {
            qx = ax[i];
            qy = ay[i];
            qux = aux[i];
            quy = auy[i];
            best = infinity;
            bk = 0;
            for (k = 0; k < left; k++) {
                dx = rx[k] - qx;
                dy = ry[k] - qy;
                ex = rux[k] - qux;
                ey = ruy[k] - quy;
                d = dx * dx + dy * dy + w * (ex * ex + ey * ey);
                if (d < best) {
                    best = d;
                    bk = k;
                }
            }
            left--;
            rx[bk] = rx[left];
            ry[bk] = ry[left];
            rux[bk] = rux[left];
            ruy[bk] = ruy[left];
            s += wt * best;
            if (s >= bound) return s;
            wt--;
            i++;
            if (i == n) i = 0;
        }
        return s;
    }
    repeat (n) {
        qx = ax[i];
        qy = ay[i];
        best = infinity;
        bk = 0;
        for (k = 0; k < left; k++) {
            dx = rx[k] - qx;
            dy = ry[k] - qy;
            d = dx * dx + dy * dy;
            if (d < best) {
                best = d;
                bk = k;
            }
        }
        left--;
        rx[bk] = rx[left];
        ry[bk] = ry[left];
        s += wt * best;
        if (s >= bound) return s;
        wt--;
        i++;
        if (i == n) i = 0;
    }
    return s;
}

/// $P: the greedy cloud distance (Euclidean, weights 1 to 1/n) from both sides and every step-th start point, as the
/// mean distance of a point to its match; `bound` (in the same unit) lets it give up early.
function __gestures_match_p(recogniser, c, t, bound, w) {
    var n = c.n, step = floor(sqrt(n)), i, d, sum = (n + 1) / 2;
    var b = (bound == infinity) ? infinity : bound * sum;
    for (i = 0; i < n; i += step) {
        d = __gestures_cloud_p(c, t, i, b, w, recogniser.rem);
        if (d < b) b = d;
        d = __gestures_cloud_p(t, c, i, b, w, recogniser.rem);
        if (d < b) b = d;
    }
    return b / sum;
}

function __gestures_cloud_p(a, b, start, bound, w, rem) {
    var n = a.n, ax = a.px, ay = a.py, bx = b.px, by = b.py, aux = a.pux, auy = a.puy, bux = b.pux, buy = b.puy;
    var k, j, i = start, left = n, s = 0, best, bk, d, dx, dy, ex, ey, step_k = 0;
    for (k = 0; k < n; k++) rem[k] = k;
    repeat (n) {
        best = infinity;
        bk = 0;
        for (k = 0; k < left; k++) {
            j = rem[k];
            dx = bx[j] - ax[i];
            dy = by[j] - ay[i];
            ex = bux[j] - aux[i];
            ey = buy[j] - auy[i];
            d = dx * dx + dy * dy + w * (ex * ex + ey * ey);
            if (d < best) {
                best = d;
                bk = k;
            }
        }
        left--;
        rem[bk] = rem[left];
        s += (1 - step_k / n) * sqrt(best);
        if (s >= bound) return s;
        step_k++;
        i++;
        if (i == n) i = 0;
    }
    return s;
}

/// $1: the mean distance between the points of c and t in drawing order, at the best turn within ±rotation degrees
/// (golden-section search to within 2 degrees).
function __gestures_match_1(c, t, bound, rotation) {
    var d = __gestures_path(c, t, 0, bound);
    if (rotation <= 0) return d;
    var phi = 0.5 * (sqrt(5) - 1), a = -degtorad(rotation), b = degtorad(rotation);
    var x1 = phi * a + (1 - phi) * b, f1 = __gestures_path(c, t, x1, infinity);
    var x2 = (1 - phi) * a + phi * b, f2 = __gestures_path(c, t, x2, infinity);
    while (abs(b - a) > degtorad(2)) {
        if (f1 < f2) {
            b = x2;
            x2 = x1;
            f2 = f1;
            x1 = phi * a + (1 - phi) * b;
            f1 = __gestures_path(c, t, x1, infinity);
        } else {
            a = x1;
            x1 = x2;
            f1 = f2;
            x2 = (1 - phi) * a + phi * b;
            f2 = __gestures_path(c, t, x2, infinity);
        }
    }
    return min(d, f1, f2);
}

function __gestures_path(c, t, angle, bound) {
    var n = c.n, cx = c.px, cy = c.py, tx = t.px, ty = t.py, s = 0, i, dx, dy, b = bound * n;
    if (angle == 0) {
        for (i = 0; i < n; i++) {
            dx = cx[i] - tx[i];
            dy = cy[i] - ty[i];
            s += sqrt(dx * dx + dy * dy);
            if (s >= b) return s / n;
        }
        return s / n;
    }
    var co = cos(angle), si = sin(angle);
    for (i = 0; i < n; i++) {
        dx = cx[i] * co - cy[i] * si - tx[i];
        dy = cx[i] * si + cy[i] * co - ty[i];
        s += sqrt(dx * dx + dy * dy);
        if (s >= b) return s / n;
    }
    return s / n;
}
