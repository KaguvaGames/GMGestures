// The self-test of GMGestures. It runs with GMGESTURES_AUTOTEST=1, the argument -autotest, ?autotest=1 in a browser,
// or the word autotest in an included file demo_switches.txt. The log (gmgestures_log.txt) ends with RESULT=PASS or
// RESULT=FAIL; in a browser it is sent to the test server. "SUM" lines are checksums that must be the same on every platform.
// The drawings it recognises are in datafiles/gestures/recorded.json (tools/make_recordings.py).

function test_web() {
    return os_browser != browser_not_a_browser;
}

function test_log(line) {
    array_push(global.test.lines, line);
    show_debug_message("[gmgestures] " + line);
    if (test_web()) return;
    var f = file_text_open_append("gmgestures_log.txt");  // at once: a crash must not take the log with it
    file_text_write_string(f, line);
    file_text_writeln(f);
    file_text_close(f);
}

function test_ok(good, what) {
    if (good) {
        global.test.pass++;
        return true;
    }
    global.test.fail++;
    if (global.test.fail <= 80) test_log("FAIL " + global.test.title + ": " + what);
    return false;
}

function test_same(a, b, what) {
    return test_ok(typeof(a) == typeof(b) && a == b, what + ": " + string(a) + " (" + typeof(a) + "), expected " + string(b) + " (" + typeof(b) + ")");
}

/// Two hashes of the bytes of a text, as 16 hex digits. Only + * mod on whole numbers below 2^53: the same everywhere.
function test_hash(text) {
    var n = string_byte_length(text), b = buffer_create(n + 1, buffer_fixed, 1), h1 = 5381, h2 = 7, i, c;
    buffer_write(b, buffer_text, text);
    for (i = 0; i < n; i++) {
        c = buffer_peek(b, i, buffer_u8);
        h1 = (h1 * 33 + c) mod 4294967296;
        h2 = (h2 * 131 + c + 1) mod 2147483647;
    }
    buffer_delete(b);
    return test_hex(h1, 8) + test_hex(h2, 8);
}

function test_hex(v, digits) {
    var s = "";
    repeat (digits) {
        s = string_char_at("0123456789abcdef", (v mod 16) + 1) + s;
        v = floor(v / 16);
    }
    return s;
}

/// Writes a checksum line: the same text must give the same line on every platform.
function test_sum(name, text) {
    var h = test_hash(text);
    array_push(global.test.sums, name + " " + h);
    test_log("SUM " + name + " " + h + " (" + string(string_length(text)) + " chars)");
    test_save_text("gmgestures_sum_" + name + ".txt", text);
}

function test_save_text(file, text) {
    if (test_web()) {
        http_request("/save?name=" + file, "POST", ds_map_create(), text);
        return;
    }
    var b = buffer_create(string_byte_length(text) + 1, buffer_grow, 1);
    buffer_write(b, buffer_text, text);
    buffer_save(b, file);
    buffer_delete(b);
}

function test_num(v) {
    return string_format(v, 1, 3);
}

// ---- the queue ------------------------------------------------------------------------------------------------------

function test_begin() {
    global.test = { lines: [], sums: [], pass: 0, fail: 0, jobs: [], done: false, quit_in: 30, title: "", t0: get_timer(), speed: [], rec: undefined };
    if (!test_web() && file_exists("gmgestures_log.txt")) file_delete("gmgestures_log.txt");
    test_log("GMGestures " + GESTURES_VERSION + ", GameMaker " + GM_runtime_version + (test_web() ? ", browser" : ", os " + string(os_type)) + (code_is_compiled() ? ", compiled" : ""));
    test_add("recordings", test_recordings);
    test_add("basics", test_basics_api);
    test_add("mistakes", test_mistakes);
    test_add("same shape anywhere", test_invariance);
    test_add("$Q", function() { test_algorithm("q", GESTURES_DOLLAR_Q, false, 0, true); });
    test_add("$P", function() { test_algorithm("p", GESTURES_DOLLAR_P, false, 0, true); });
    test_add("$1", function() { test_algorithm("one", GESTURES_DOLLAR_1, true, 0, false); });
    test_add("$Q directional", function() { test_algorithm("q_dir", GESTURES_DOLLAR_Q, true, 0, false); });
    test_add("$P directional", function() { test_algorithm("p_dir", GESTURES_DOLLAR_P, true, 0, false); });
    test_add("$1 turned up to 30 degrees", function() { test_algorithm("one_turn", GESTURES_DOLLAR_1, true, 30, false); });
    test_add("$Q with 16 points", function() { test_algorithm("q16", GESTURES_DOLLAR_Q, false, 0, true, 16, 0.85, 0.05); });
    test_add("drawn by a person", test_people);
    test_add("learning from examples", test_learning);
    test_add("ranking", test_ranking);
    test_add("JSON", test_json);
    test_add("capture", test_capture);
    test_add("demo: spells", test_demo_spells);
    test_add("speed", test_speed);
    test_add("speed of GML itself", test_basics);
}

function test_add(name, f) {
    array_push(global.test.jobs, { title: name, f: f });
}

/// One job a frame, from the Draw event.
function test_step() {
    var T = global.test;
    if (T.done) {
        T.quit_in--;
        if (T.quit_in == 0 && !test_web()) game_end();
        return;
    }
    if (array_length(T.jobs) == 0) {
        test_finish();
        return;
    }
    var job = T.jobs[0];
    array_delete(T.jobs, 0, 1);
    T.title = job.title;
    var p0 = T.pass, f0 = T.fail, t0 = get_timer();
    job.f();
    test_log(job.title + ": " + string(T.pass - p0) + " passed, " + string(T.fail - f0) + " failed, " + string(round((get_timer() - t0) / 1000)) + " ms");
}

function test_finish() {
    var T = global.test, alltext = "";
    for (var i = 0; i < array_length(T.sums); i++) alltext += T.sums[i] + "\n";
    test_log("HASH " + test_hash(alltext) + " of " + string(array_length(T.sums)) + " checksums");
    for (i = 0; i < array_length(T.speed); i++) test_log(T.speed[i]);
    test_log("RESULT=" + (T.fail == 0 ? "PASS" : "FAIL") + " passed " + string(T.pass) + " failed " + string(T.fail) + " in " + string(round((get_timer() - T.t0) / 1000000)) + " s");
    if (test_web()) {
        var text = "";
        for (i = 0; i < array_length(T.lines); i++) text += T.lines[i] + "\n";
        test_save_text("gmgestures_log.txt", text);
    }
    T.done = true;
}

// ---- the recordings -------------------------------------------------------------------------------------------------

function test_read_file(name) {
    if (!file_exists(name)) return "";
    var f = file_text_open_read(name), s = "";
    while (!file_text_eof(f)) {
        s += file_text_read_string(f) + "\n";
        file_text_readln(f);
    }
    file_text_close(f);
    return s;
}

function test_recordings() {
    var text = test_read_file("gestures/recorded.json");
    test_ok(string_length(text) > 1000, "gestures/recorded.json is there");
    var data = json_parse(text), list = data[$ "drawings"], out = [], i, e, shapes = 0, scribbles = 0;
    for (i = 0; i < array_length(list); i++) {
        e = list[i];
        array_push(out, { label: e[$ "label"], free: e[$ "free"] == true, strokes: e[$ "strokes"] });
        if (e[$ "label"] == "") scribbles++;
        else shapes++;
    }
    global.test.rec = out;
    test_same(shapes, 240, "shapes recorded");
    test_same(scribbles, 40, "scribbles recorded");
    // the numbers as read: a checksum of their sum, so a platform that reads them differently shows here
    var sum = 0, n = 0, j, k, st;
    for (i = 0; i < array_length(out); i++) {
        st = out[i].strokes;
        for (j = 0; j < array_length(st); j++) for (k = 0; k < array_length(st[j]); k++) {
            sum += st[j][k];
            n++;
        }
    }
    test_sum("recordings", string(n) + " numbers, sum " + string(sum));
}

// ---- the API --------------------------------------------------------------------------------------------------------

function test_basics_api() {
    var r = gestures_create(GESTURES_DOLLAR_Q, false), res;
    test_same(gestures_count(r), 0, "starts empty");
    res = gestures_recognize(r, [[0, 0, 10, 10]]);
    test_same(res.gesture, "", "nothing to match");
    test_same(res.matched, false, "nothing matched");
    test_same(gestures_add_builtin(r), 48, "built-in templates with their reversed twins");
    test_same(gestures_count(r), 28, "built-in examples");
    test_same(gestures_count(r, "lightning"), 3, "three examples of lightning");
    test_same(array_length(gestures_labels(r)), 24, "built-in labels");
    test_same(array_length(gestures_builtin_labels()), 24, "gestures_builtin_labels");
    var labs = gestures_labels(r);
    test_same(labs[0], "circle", "first label");
    test_ok(is_array(gestures_template_strokes(r, "star")), "a template's strokes");
    test_ok(is_array(gestures_template_strokes(r, "star", 1)), "a second example of star");
    test_same(gestures_template_strokes(r, "star", 2), undefined, "no third example");
    test_same(gestures_template_strokes(r, "nope"), undefined, "no such label");
    test_same(gestures_remove(r, "circle"), 1, "removed circle");
    test_same(gestures_count(r), 27, "one fewer");
    test_same(gestures_count(r, "circle"), 0, "no circle left");
    test_same(gestures_remove(r, "circle"), 0, "nothing more to remove");
    test_same(gestures_add(r, "circle", gestures_template_strokes(r, "heart")), 47, "add returns the template count");
    test_same(gestures_count(r, "circle"), 1, "circle back");
    gestures_clear(r);
    test_same(gestures_count(r), 0, "cleared");
    var r2 = gestures_create();
    test_same(gestures_count(r2), 28, "built in by default");
    test_same(r2.algorithm, GESTURES_DOLLAR_Q, "$Q by default");
    gestures_set_algorithm(r2, 99);
    test_same(r2.algorithm, GESTURES_DOLLAR_Q, "an unknown algorithm is $Q");
    var r3 = gestures_create(GESTURES_DOLLAR_1, false);
    gestures_add_builtin(r3, ["x", "plus", "nope"]);
    test_same(gestures_count(r3), 2, "only the labels asked for");
    test_same(r3.algorithm, GESTURES_DOLLAR_1, "$1 asked for");
    // each template matches itself
    var labels = gestures_builtin_labels(), i;
    for (var a = 0; a < 3; a++) {
        gestures_set_algorithm(r2, a);
        gestures_set_directional(r2, a == 1);
        for (i = 0; i < array_length(labels); i++) {
            res = gestures_recognize(r2, gestures_template_strokes(r2, labels[i]));
            test_same(res.gesture, labels[i], "algorithm " + string(a) + " finds " + labels[i] + " itself");
            test_ok(res.similarity > 0.99, labels[i] + " similar to itself (" + string(res.similarity) + ")");
        }
    }
    // the threshold
    var rq = gestures_create(), scribble = [[0, 0, 40, 10, 10, 50, 60, 70, 20, 5, 90, 90, 0, 60, 80, 0]];
    gestures_set_threshold(rq, 1);
    res = gestures_recognize(rq, scribble);
    test_same(res.gesture, "", "no match at threshold 1");
    test_ok(res.best != "", "a nearest label even so");
    gestures_set_threshold(rq, 0, 0);
    res = gestures_recognize(rq, scribble);
    test_same(res.gesture, res.best, "anything matches at threshold 0");
    gestures_set_threshold(rq, 0.7, 0.25);
    test_same(rq.min_confidence, 0.25, "confidence threshold");
    gestures_set_rotation(rq, -400);
    test_same(rq.rotation, 180, "rotation kept within 180");
    gestures_set_points(rq, 3);
    test_same(rq.n, 8, "at least 8 points");
    gestures_set_points(rq, 24);
    test_same(gestures_recognize(rq, gestures_template_strokes(rq, "spiral")).gesture, "spiral", "templates follow the number of points");
}

function test_mistakes() {
    var r = gestures_create(), res, bad = [undefined, 5, "x", [], [[]], [["a", "b"]], [[1]], [undefined, [1, "c"]]], i;
    for (i = 0; i < array_length(bad); i++) {
        res = gestures_recognize(r, bad[i]);
        test_same(res.gesture, "", "no match for bad strokes " + string(i));
        test_same(gestures_add(r, "bad", bad[i]), -1, "bad strokes not added " + string(i));
    }
    test_same(gestures_count(r), 28, "nothing bad was added");
    // a tap: one point. It matches nothing well, and doesn't break anything
    res = gestures_recognize(r, [[100, 100]]);
    test_ok(is_string(res.best), "a single point");
    res = gestures_recognize(r, [[100, 100, 100, 100, 100, 100]]);
    test_ok(is_string(res.best), "the same point again and again");
    // NaN and infinity are dropped, the rest counts
    var circle = gestures_template_strokes(r, "circle"), dirty = [[]], k;
    for (k = 0; k < array_length(circle[0]); k += 2) {
        array_push(dirty[0], circle[0][k], circle[0][k + 1]);
        if (k == 10) array_push(dirty[0], NaN, 5, infinity, 3);
    }
    test_same(gestures_recognize(r, dirty).gesture, "circle", "NaN and infinity dropped");
    test_ok(gestures_add(r, "big", [[0, 0, 1000000000, 1000000000]]) > 0, "huge numbers");
    test_ok(gestures_add(r, "small", [[0, 0, 0.0001, 0.00005]]) > 0, "tiny numbers");
    test_same(gestures_from_json(r, "not json"), -1, "not JSON");
    test_same(gestures_from_json(r, "{\"templates\":5}"), -1, "not a template set");
    test_same(gestures_from_json(r, "{\"templates\":[{\"label\":\"a\"}]}"), -1, "a template without strokes");
    test_same(gestures_count(r), 30, "bad JSON changed nothing");
    test_same(gestures_load(r, "no_such_file.json"), -1, "no such file");
}

function test_invariance() {
    var rec = global.test.rec, r = gestures_create(), i, j, k, d, moved, a, b, worst = 0, what = "";
    for (var alg = 0; alg < 3; alg++) {
        gestures_set_algorithm(r, alg);
        for (i = 0; i < array_length(rec); i += 7) {
            d = rec[i].strokes;
            moved = [];
            for (j = 0; j < array_length(d); j++) {
                var st = [];
                for (k = 0; k < array_length(d[j]); k += 2) array_push(st, d[j][k] * 3.5 - 4000, d[j][k + 1] * 3.5 + 777);
                array_push(moved, st);
            }
            a = gestures_recognize(r, d);
            b = gestures_recognize(r, moved);
            test_same(b.best, a.best, "same best when bigger and moved, drawing " + string(i));
            var diff = max(abs(a.similarity - b.similarity), abs(a.confidence - b.confidence));
            if (diff > worst) {
                worst = diff;
                what = "algorithm " + string(alg) + ", drawing " + string(i) + ": " + string_format(a.similarity, 1, 8) + "/" + string_format(a.confidence, 1, 8) + " against " + string_format(b.similarity, 1, 8) + "/" + string_format(b.confidence, 1, 8);
            }
        }
    }
    // GML compares numbers less than 0.00001 apart as equal: compare them grown a million times
    test_ok(worst * 1000000 < 1, "same similarity when bigger and moved (" + what + ")");
}

/// Recognises every recording (only those drawn in the usual order and direction when `ordered`) and checks how many
/// come out right. The results, rounded, are a checksum.
function test_algorithm(name, alg, directional, rotation, free_ok, points = 24, min_right = 0.88, max_wrong_best = 0.03) {
    var rec = global.test.rec, r = gestures_create(alg), i, res, e, text = "";
    gestures_set_directional(r, directional);
    gestures_set_rotation(r, rotation);
    gestures_set_points(r, points);
    var right = 0, wrong = 0, missed = 0, shapes = 0, scribbles = 0, taken = 0, wrong_best = 0, sim_right = 0, sims = [];
    for (i = 0; i < array_length(rec); i++) {
        e = rec[i];
        if (e.free && e.label != "" && !free_ok) continue;
        res = gestures_recognize(r, e.strokes);
        text += string(i) + " " + res.best + " " + test_num(res.similarity) + " " + test_num(res.confidence) + " " + res.gesture + "\n";
        if (e.label == "") {
            scribbles++;
            if (res.matched) taken++;
            continue;
        }
        shapes++;
        if (res.best != e.label) wrong_best++;
        if (res.gesture == e.label) right++;
        else if (res.matched) wrong++;
        else missed++;
        if (res.best == e.label) array_push(sims, res.similarity);
    }
    array_sort(sims, true);
    var med = array_length(sims) ? sims[array_length(sims) div 2] : 0;
    test_log("  " + name + ": " + string(shapes) + " shapes: " + string(right) + " right, " + string(missed) + " no match, " + string(wrong) + " wrong (nearest wrong " + string(wrong_best)
        + "); " + string(scribbles) + " scribbles: " + string(taken) + " taken for a shape; median similarity when right " + test_num(med));
    test_ok(right >= shapes * min_right, name + ": at least " + string(min_right * 100) + " % right (" + string(right) + " of " + string(shapes) + ")");
    test_ok(wrong_best <= shapes * max_wrong_best, name + ": nearest shape wrong at most " + string(max_wrong_best * 100) + " % (" + string(wrong_best) + ")");
    test_ok(wrong <= shapes * 0.03, name + ": at most 3 % taken for another shape (" + string(wrong) + ")");
    test_ok(taken <= scribbles * 0.2, name + ": at most 20 % of scribbles taken for a shape (" + string(taken) + ")");
    test_sum(name, text);
}

function test_learning() {
    // three drawings of each shape become the templates; the other seven must be recognised
    var rec = global.test.rec, i, e, seen = {}, text = "";
    for (var alg = 0; alg < 2; alg++) {
        var r = gestures_create(alg == 0 ? GESTURES_DOLLAR_Q : GESTURES_DOLLAR_1, false), right = 0, total = 0, res;
        seen = {};
        for (i = 0; i < array_length(rec); i++) {
            e = rec[i];
            if (e.label == "" || e.free) continue;
            var k = seen[$ e.label] ?? 0;
            if (k < 3) {
                gestures_add(r, e.label, e.strokes);
                seen[$ e.label] = k + 1;
            }
        }
        test_same(gestures_count(r), 72, "three examples of each shape");
        for (i = 0; i < array_length(rec); i++) {
            e = rec[i];
            if (e.label == "") continue;
            if (alg == 1 && e.free) continue;
            // skip the examples themselves: the first three ordered drawings of each shape
            if (!e.free && (i mod 10) < 3) continue;
            res = gestures_recognize(r, e.strokes);
            total++;
            if (res.best == e.label) right++;
            text += string(alg) + " " + string(i) + " " + res.best + " " + test_num(res.similarity) + " " + test_num(res.confidence) + "\n";
        }
        test_log("  learned " + (alg == 0 ? "$Q" : "$1") + ": nearest right " + string(right) + " of " + string(total));
        test_ok(right >= total * 0.9, "learned shapes recognised (" + string(right) + " of " + string(total) + ")");
    }
    test_sum("learning", text);
}

function test_ranking() {
    var rec = global.test.rec, r = gestures_create(), i, rk, res, same = 0, total = 0;
    for (i = 0; i < array_length(rec); i += 13) {
        rk = gestures_ranking(r, rec[i].strokes);
        res = gestures_recognize(r, rec[i].strokes);
        test_same(array_length(rk), 24, "a ranking has every label");
        // the ranking tries every start point, so it may find a match a little nearer than gestures_recognize's shortcuts
        if (rk[0].label == res.best) same++;
        test_ok(rk[0].similarity >= res.similarity - 0.000001, "the ranking at least as near, drawing " + string(i));
        total++;
        var down = true;
        for (var k = 1; k < array_length(rk); k++) if (rk[k].similarity > rk[k - 1].similarity) down = false;
        test_ok(down, "ranking nearest first");
    }
    test_ok(same >= total - 1, "the ranking's first is the best (" + string(same) + " of " + string(total) + ")");
}

function test_json() {
    var r = gestures_create(), j = gestures_to_json(r), r2 = gestures_create(GESTURES_DOLLAR_Q, false);
    test_same(gestures_from_json(r2, j), 28, "read back 28 examples");
    test_same(gestures_count(r2), 28, "28 examples");
    test_same(gestures_to_json(r2), j, "the same JSON again");
    test_sum("builtin_json", j);
    // a learned set with an odd label
    var r3 = gestures_create(GESTURES_DOLLAR_Q, false);
    gestures_add(r3, "rune \"fire\" \\ ñ", global.test.rec[5].strokes);
    gestures_add(r3, "rune 2", global.test.rec[25].strokes, true);
    var j3 = gestures_to_json(r3), r4 = gestures_create(GESTURES_DOLLAR_Q, false);
    test_same(gestures_from_json(r4, j3), 2, "read back the learned set");
    var labs4 = gestures_labels(r4);
    test_same(labs4[0], "rune \"fire\" \\ ñ", "a label with quotes and a backslash");
    test_same(gestures_to_json(r4), j3, "learned JSON again");
    test_same(array_length(r4.templates), 3, "the either-way example has its twin again");
    test_same(gestures_from_json(r4, j3, false), 2, "added, not replaced");
    test_same(gestures_count(r4), 4, "now four");
    test_sum("learned_json", j3);
    // the same results after the round trip
    var rec = global.test.rec, same = true;
    for (var i = 0; i < array_length(rec); i += 3) {
        var a = gestures_recognize(r, rec[i].strokes), b = gestures_recognize(r2, rec[i].strokes);
        if (a.best != b.best || abs(a.similarity - b.similarity) > 0.000001) same = false;
    }
    test_ok(same, "same results after JSON");
    // files
    test_ok(gestures_save(r3, "gmgestures_test_set.json"), "saved");
    var r5 = gestures_create(GESTURES_DOLLAR_Q, false);
    test_same(gestures_load(r5, "gmgestures_test_set.json"), 2, "loaded");
    test_same(gestures_to_json(r5), j3, "the file holds the same set");
    if (!test_web()) file_delete("gmgestures_test_set.json");
}

function test_capture() {
    var cap = gestures_capture_create(0.4), t = 1000000, d = global.test.rec[40].strokes, i, k, done = 0, text = "";
    // "x" drawn as two strokes, with a short pause between them
    test_ok(!gestures_capture_is_drawing(cap), "not drawing at first");
    for (i = 0; i < array_length(d); i++) {
        for (k = 0; k < array_length(d[i]); k += 2) {
            if (gestures_capture_add(cap, d[i][k], d[i][k + 1], true, t)) done++;
            t += 16667;
        }
        if (gestures_capture_add(cap, 0, 0, false, t)) done++;
        t += 200000;
        if (gestures_capture_add(cap, 0, 0, false, t)) done++;
        if (i == 0) test_ok(gestures_capture_is_drawing(cap), "drawing between strokes");
    }
    test_same(done, 0, "not finished while it may go on");
    t += 250000;
    test_same(gestures_capture_add(cap, 0, 0, false, t), true, "finished after the wait");
    test_same(gestures_capture_add(cap, 0, 0, false, t + 100000), false, "finished once");
    var s = gestures_capture_strokes(cap);
    test_same(array_length(s), array_length(d), "stroke count");
    test_same(s[0][0], d[0][0], "first point");
    test_ok(gestures_capture_point_count(cap) > 10, "points counted");
    test_ok(!gestures_capture_is_drawing(cap), "not drawing when finished");
    var r = gestures_create();
    test_same(gestures_recognize(r, s).best, global.test.rec[40].label, "the captured drawing is recognised");
    // a new press starts a new drawing and leaves the old strokes as they were
    gestures_capture_add(cap, 5, 5, true, t + 200000);
    test_same(array_length(gestures_capture_strokes(cap)), 1, "a new drawing");
    test_same(array_length(s), array_length(d), "the old strokes kept");
    // points closer than 2 apart are left out
    gestures_capture_add(cap, 6, 5, true, t + 210000);
    gestures_capture_add(cap, 9, 5, true, t + 220000);
    var cs = gestures_capture_strokes(cap);
    test_same(array_length(cs[0]), 4, "a point 1 away left out");
    gestures_capture_clear(cap);
    test_same(array_length(gestures_capture_strokes(cap)), 0, "cleared");
    // wait 0: each stroke is a drawing
    var c0 = gestures_capture_create(0);
    gestures_capture_add(c0, 0, 0, true, 0);
    gestures_capture_add(c0, 50, 0, true, 1);
    test_same(gestures_capture_add(c0, 50, 0, false, 2), true, "finished when let go");
    for (i = 0; i < array_length(s); i++) text += string(array_length(s[i])) + ":" + string(s[i][0]) + "," + string(s[i][1]) + " ";
    test_sum("capture", text);
}

// ---- the demo -------------------------------------------------------------------------------------------------------

function test_demo_spells() {
    // draws three recorded runes into the demo through its own input path and checks the right spells go off
    demo_begin(false);
    repeat (900) demo_step_world(1 / 60);  // the golem comes out of the mist
    var D = global.demo, rec = global.test.rec, cast = [], i, want = ["triangle", "lightning", "circle"], k, j, t = 0;
    for (var w = 0; w < array_length(want); w++) {
        for (i = 0; i < array_length(rec); i++) if (rec[i].label == want[w] && !rec[i].free) break;
        var d = rec[i].strokes, before = D.casts;
        for (k = 0; k < array_length(d); k++) {
            for (j = 0; j < array_length(d[k]); j += 2) {
                demo_input(d[k][j], d[k][j + 1], true, t);
                t += 16667;
            }
            demo_input(0, 0, false, t);
            t += 100000;
        }
        repeat (30) {
            t += 16667;
            demo_input(0, 0, false, t);
        }
        test_same(D.casts, before + 1, "one spell for " + want[w]);
        array_push(cast, D.last_spell);
    }
    test_same(cast[0], "fire", "triangle casts fire");
    test_same(cast[1], "lightning", "lightning casts lightning");
    test_same(cast[2], "shield", "circle casts the shield");
    repeat (300) demo_step_world(1 / 60);
    test_same(D.hits, 2, "the fire and the lightning hit the golem");
    test_same(D.foe.hp, 2, "and it has half its life left");
    demo_cast("meteor");
    repeat (70) demo_step_world(1 / 60);
    if (os_browser == browser_not_a_browser) {
        // the scene and its shader, to look at: gmgestures_duel.png
        var pic = surface_create(room_width, room_height);
        surface_set_target(pic);
        demo_draw();
        surface_reset_target();
        surface_save(pic, "gmgestures_duel.png");
        // how long the graphics card needs for the scene: reading a point makes it finish
        var t0 = get_timer();
        surface_set_target(pic);
        repeat (10) demo_draw();
        surface_reset_target();
        surface_getpixel(pic, 5, 5);
        test_log("SPEED drawing the duel: " + string((get_timer() - t0) / 10000) + " ms a picture, " + string(D.wide) + " wide");
        // the other pages run too: one drawing in each, and a picture to look at
        var _names = ["sky", "letters", "tray", "pond"], _draw = [gestures_template_strokes(D.rec, "star"), letter_strokes("A"), gestures_template_strokes(gestures_create(GESTURES_DOLLAR_Q, true), "arrow_down"), pond_fish_strokes()];
        for (i = 0; i < 4; i++) {
            stage_go(_names[i]);
            repeat (_names[i] == "pond" ? 3 : 1) {
                var _hands = clip_hand(t / 1000000, strokes_fit(_draw[i], 620, 300, 260), 0.6);
                repeat (100) {
                    t += 16667;
                    var _h = clip_hand_at(_hands, t / 1000000);
                    global.stage_page.input(_h == undefined ? 0 : _h[0], _h == undefined ? 0 : _h[1], _h != undefined, t);
                    global.stage_page.update(1 / 60);
                }
            }
            if (!surface_exists(pic)) pic = surface_create(room_width, room_height);
            surface_set_target(pic);
            stage_draw();
            surface_reset_target();
            surface_save(pic, "gmgestures_" + _names[i] + ".png");
        }
        stage_go("duel");
        surface_free(pic);
    }
    repeat (50) demo_step_world(1 / 60);
    test_same(D.kills, 1, "a meteor ends it");
    // a scribble casts nothing
    var before2 = D.casts;
    for (i = 0; i < array_length(rec); i++) if (rec[i].label == "") break;
    d = rec[i].strokes;
    for (k = 0; k < array_length(d); k++) {
        for (j = 0; j < array_length(d[k]); j += 2) {
            demo_input(d[k][j], d[k][j + 1], true, t);
            t += 16667;
        }
        demo_input(0, 0, false, t);
        t += 100000;
    }
    repeat (30) {
        t += 16667;
        demo_input(0, 0, false, t);
    }
    test_same(D.casts, before2, "a scribble casts nothing");
    test_same(D.fizzles, 1, "it fizzles");
    // teaching a rune of your own
    demo_teach_start();
    for (var n = 0; n < 3; n++) {
        k = 0;
        for (i = 0; i < array_length(rec); i++) if (rec[i].label == "spiral" && !rec[i].free) {
            if (k == n) break;
            k++;
        }
        d = rec[i].strokes;
        for (j = 0; j < array_length(d[0]); j += 2) {
            demo_input(d[0][j], d[0][j + 1], true, t);
            t += 16667;
        }
        demo_input(0, 0, false, t);
        repeat (30) {
            t += 16667;
            demo_input(0, 0, false, t);
        }
    }
    test_same(D.teaching, false, "taught after three drawings");
    test_same(gestures_count(D.rec, "my rune"), 3, "three examples of the new rune");
    demo_end();
}

// ---- drawings by a person ------------------------------------------------------------------------------------------

/// 32 runes drawn with a finger on a phone (datafiles/gestures/people.json), judged as the demo does (its six runes) and
/// among all 24 built-in shapes, at the default thresholds.
function test_people() {
    var text = test_read_file("gestures/people.json");
    test_ok(string_length(text) > 1000, "gestures/people.json is there");
    var data = json_parse(text), list = data[$ "drawings"];
    test_same(array_length(list), 32, "drawings by a person");
    var book = ["triangle", "lightning", "circle", "heart", "spiral", "star"];
    for (var pass = 0; pass < 2; pass++) {
        var r = gestures_create(GESTURES_DOLLAR_Q, false), right = 0, wrong = 0, none = 0, sum = "", times = [], i, t0, res, lab;
        if (pass == 0) gestures_add_builtin(r, book);
        else gestures_add_builtin(r);
        for (i = 0; i < array_length(list); i++) {
            lab = list[i][$ "label"];
            t0 = get_timer();
            res = gestures_recognize(r, list[i][$ "strokes"]);
            array_push(times, get_timer() - t0);
            if (res.gesture == lab) right++;
            else if (res.gesture == "") none++;
            else wrong++;
            sum += res.best + string_format(res.similarity, 1, 3) + string_format(res.confidence, 1, 3) + ";";
        }
        array_sort(times, true);
        var tmean = 0;
        for (i = 0; i < array_length(times); i++) tmean += times[i];
        var name = (pass == 0) ? "people_book" : "people_all";
        test_log("  " + name + ": 32 drawings: " + string(right) + " right, " + string(none) + " no match, " + string(wrong) + " wrong; "
            + "microseconds median " + string(times[16]) + ", mean " + string_format(tmean / 32, 1, 0) + ", most " + string(times[31]));
        array_push(global.test.speed, "SPEED " + name + " (a person's drawings, " + ((pass == 0) ? "6 shapes" : "24 shapes") + "): median "
            + string(times[16]) + ", mean " + string_format(tmean / 32, 1, 0) + ", most " + string(times[31]));
        test_sum(name, sum);
        test_ok(wrong == 0, name + ": nothing taken for the wrong shape (" + string(wrong) + ")");
        test_ok(right >= ((pass == 0) ? 26 : 24), name + ": most found (" + string(right) + " of 32)");
    }
}

// ---- speed ----------------------------------------------------------------------------------------------------------

function test_speed() {
    var rec = global.test.rec, cfg = [["$Q", GESTURES_DOLLAR_Q, false, 24], ["$Q 16 points", GESTURES_DOLLAR_Q, false, 16], ["$Q directional", GESTURES_DOLLAR_Q, true, 24],
        ["$P", GESTURES_DOLLAR_P, false, 24], ["$1", GESTURES_DOLLAR_1, true, 24]];
    var line = "SPEED microseconds to recognise one drawing among the 24 built-in shapes (median, 90th percentile):";
    for (var cc = 0; cc < array_length(cfg); cc++) {
        var r = gestures_create(cfg[cc][1]), times = [], i, t0, every = (cfg[cc][1] == GESTURES_DOLLAR_P) ? 4 : 1;
        gestures_set_directional(r, cfg[cc][2]);
        gestures_set_points(r, cfg[cc][3]);
        gestures_recognize(r, rec[0].strokes);  // warm up
        for (var rep = 0; rep < (every == 1 ? 2 : 1); rep++) {
            for (i = 0; i < array_length(rec); i += every) {
                t0 = get_timer();
                gestures_recognize(r, rec[i].strokes);
                array_push(times, get_timer() - t0);
            }
        }
        array_sort(times, true);
        var tmean = 0;
        for (i = 0; i < array_length(times); i++) tmean += times[i];
        line += " " + cfg[cc][0] + " " + string(times[array_length(times) div 2]) + ", " + string(times[floor(array_length(times) * 0.9)]) + " (mean " + string_format(tmean / array_length(times), 1, 0) + ");";
    }
    // where $Q's time goes: making the drawing ready, and the lower bounds of every template
    var rq = gestures_create(), tn = 0, tl = 0, step = rq.n div 2, m = array_length(rq.templates), c;
    for (i = 0; i < array_length(rec); i++) {
        t0 = get_timer();
        repeat (10) c = __gestures_candidate(rq, rec[i].strokes);
        tn += get_timer() - t0;
        t0 = get_timer();
        repeat (10) for (var k = 0; k < m; k++) if (!rq.templates[k].twin) __gestures_lower_bound(c, rq.templates[k], step, 0);
        tl += get_timer() - t0;
    }
    line += " $Q parts, mean: making the drawing ready " + string_format(tn / 10 / array_length(rec), 1, 0) + ", lower bounds " + string_format(tl / 10 / array_length(rec), 1, 0) + ";";
    // making a template ready (once per example, when it is added)
    var r2 = gestures_create(GESTURES_DOLLAR_Q, false), t1 = get_timer();
    for (i = 0; i < 100; i++) gestures_add(r2, "a", rec[i].strokes);
    line += " adding an example " + string_format((get_timer() - t1) / 100, 1, 0) + ".";
    array_push(global.test.speed, line);
    test_log(line);
    test_ok(true, "measured");
}

function test_three(a, b, c) {
    return a;
}

function test_basics() {
    var n = 200000, i, t0, e, v = 0, s = { a: [1, 2], v: 1 }, arr = [1, 2], line = "SPEED GML here, ns each:";
    t0 = get_timer();
    for (i = 0; i < n; i++) { }
    e = get_timer() - t0;
    t0 = get_timer();
    for (i = 0; i < n; i++) v = test_three(i, s, 2);
    line += " function call " + string_format((get_timer() - t0 - e) * 1000 / n, 1, 0);
    t0 = get_timer();
    for (i = 0; i < n; i++) v = arr[1] * arr[0] + v;
    line += ", array read, * and + " + string_format((get_timer() - t0 - e) * 1000 / n, 1, 0);
    t0 = get_timer();
    for (i = 0; i < n; i++) v = sqrt(i);
    line += ", sqrt " + string_format((get_timer() - t0 - e) * 1000 / n, 1, 0);
    array_push(global.test.speed, line);
    test_log(line);
    test_ok(v != -1, "measured");
}

