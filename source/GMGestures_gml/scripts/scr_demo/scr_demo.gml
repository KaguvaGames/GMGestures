// The demo of GMGestures: a wizard holds back slimes by drawing runes. Each rune is a spell; draw one anywhere with the
// mouse or a finger. "Teach a rune" lets you draw a rune of your own three times; it then casts the arcane wave.
// Everything is drawn with lines, circles and text: the demo has no pictures, sounds or fonts of its own.

/// True when the demo was started with -<name>, <name>=1 in a browser's address, the environment variable
/// GMGESTURES_<NAME>, or the word in an included file demo_switches.txt.
function demo_switch(name) {
    var i, t, f;
    if (os_browser == browser_not_a_browser) if (environment_get_variable("GMGESTURES_" + string_upper(name)) != "") return true;
    for (i = 0; i <= parameter_count(); i++) {
        t = parameter_string(i);
        if (t == "-" + name || string_pos(name + "=", t) > 0) return true;
    }
    if (os_browser == browser_not_a_browser && file_exists("demo_switches.txt")) {
        f = file_text_open_read("demo_switches.txt");
        t = file_text_read_string(f);
        file_text_close(f);
        return string_pos(name, t) > 0;
    }
    return false;
}

#macro DEMO_WIZ_X 190
#macro DEMO_WIZ_Y 560
#macro DEMO_MY_RUNE "my rune"
#macro DEMO_SAVE "gmgestures_my_rune.json"

/// The runes of the spell book: built-in shape, spell, colour.
function demo_book() {
    return [
        ["triangle", "fire", #ff7a2f],
        ["lightning", "lightning", #ffe14d],
        ["circle", "shield", #59c3ff],
        ["heart", "heal", #ff5c8a],
        ["spiral", "vortex", #b27dff],
        ["star", "meteor", #ffb14d],
    ];
}

function demo_begin(shots, use_files = false) {
    var D = {
        rec: gestures_create(GESTURES_DOLLAR_Q, false),
        cap: gestures_capture_create(0.35),
        book: demo_book(),
        monsters: [], effects: [], bolts: [],
        hp: 5, hp_max: 5, shield: 0, time: 0, spawn_in: 1, rng: 12345,
        casts: 0, fizzles: 0, kills: 0, last_spell: "", last_text: "Draw a rune anywhere", last_colour: c_white,
        last_strokes: undefined, last_fade: 0, last_ok: false,
        teaching: false, teach_count: 0, drawn: 0, use_files: use_files, shots: shots, btn_down: false,
        replay: undefined,
    };
    global.demo = D;
    var labels = [];
    for (var i = 0; i < array_length(D.book); i++) array_push(labels, D.book[i][0]);
    gestures_add_builtin(D.rec, labels);
    if (use_files) {
        // the rune taught last time
        var mine = gestures_create(GESTURES_DOLLAR_Q, false);
        if (gestures_load(mine, DEMO_SAVE) > 0) {
            var k = 0, st;
            while (true) {
                st = gestures_template_strokes(mine, DEMO_MY_RUNE, k);
                if (st == undefined) break;
                gestures_add(D.rec, DEMO_MY_RUNE, st);
                k++;
            }
        }
    }
    if (shots) {
        // the picture for the README: a star drawn from the recordings, one point a step
        var parsed = json_parse(test_read_file("gestures/recorded.json")), data = parsed[$ "drawings"];
        for (i = 0; i < array_length(data); i++) if (data[i][$ "label"] == "star") break;
        D.replay = { strokes: data[i][$ "strokes"], s: 0, p: 0, wait: 40 };
        repeat (5) demo_spawn();
        repeat (120) demo_step_world(1 / 60);
    }
}

function demo_end() {
    global.demo = undefined;
}

/// One reading of the mouse or finger (also what the self-test feeds in).
function demo_input(mx, my, pressed, time) {
    var D = global.demo;
    if (pressed && !D.btn_down && !gestures_capture_is_drawing(D.cap)) {
        var b = demo_button_at(mx, my);
        if (b != "") {
            D.btn_down = true;
            if (b == "teach") demo_teach_start();
            else if (b == "forget") demo_forget();
            return;
        }
    }
    if (D.btn_down) {
        if (!pressed) D.btn_down = false;
        return;
    }
    if (!gestures_capture_add(D.cap, mx, my, pressed, time)) return;
    var strokes = gestures_capture_strokes(D.cap);
    D.last_strokes = strokes;
    D.last_fade = 1;
    if (D.teaching) {
        gestures_add(D.rec, DEMO_MY_RUNE, strokes);
        demo_log_drawing("teach", strokes, undefined, 0);
        D.teach_count++;
        D.last_ok = true;
        if (D.teach_count < 3) D.last_text = "Good. Draw it again (" + string(D.teach_count + 1) + " of 3)";
        else {
            D.teaching = false;
            D.last_text = "Learned! Your rune casts the arcane wave";
            if (D.use_files) {
                var mine = gestures_create(GESTURES_DOLLAR_Q, false), k = 0, st;
                while (true) {
                    st = gestures_template_strokes(D.rec, DEMO_MY_RUNE, k);
                    if (st == undefined) break;
                    gestures_add(mine, DEMO_MY_RUNE, st);
                    k++;
                }
                gestures_save(mine, DEMO_SAVE);
            }
        }
        D.last_colour = c_white;
        return;
    }
    var t0 = get_timer(), res = gestures_recognize(D.rec, strokes), us = get_timer() - t0;
    var info = "   similarity " + string_format(res.similarity, 1, 2) + ", confidence " + string_format(res.confidence, 1, 2) + ", " + string_format(us / 1000, 1, 2) + " ms";
    D.last_ok = res.matched;
    demo_log_drawing("cast", strokes, res, us);
    if (res.matched) {
        var sp = demo_spell_of(res.gesture);
        D.last_text = res.gesture + ": " + string_upper(sp[0]) + "!" + info;
        D.last_colour = sp[1];
        demo_cast(sp[0]);
    } else {
        D.fizzles++;
        D.last_text = "The spell fizzles (nearest: " + res.best + ")" + info;
        D.last_colour = #8a8f99;
    }
}

/// Writes each drawing down (when the demo keeps files): one JSON line in gmgestures_drawings.txt with the strokes, the
/// answer and the time, and a line in the debug log, so a person's drawings can be read back and replayed.
function demo_log_drawing(kind, strokes, res, us) {
    var D = global.demo;
    if (!D.use_files) return;
    D.drawn++;
    var line = { n: D.drawn, kind: kind, us: us, strokes: strokes };
    if (res != undefined) {
        line.gesture = res.gesture; line.best = res.best; line.second = res.second;
        line.similarity = res.similarity; line.confidence = res.confidence; line.matched = res.matched;
    }
    var f = file_text_open_append("gmgestures_drawings.txt");
    file_text_write_string(f, json_stringify(line));
    file_text_writeln(f);
    file_text_close(f);
    if (res == undefined) show_debug_message("[gmgestures] DRAWN " + string(D.drawn) + " teach");
    else show_debug_message("[gmgestures] DRAWN " + string(D.drawn) + " " + kind + " best=" + res.best + " matched="
        + (res.matched ? "yes" : "no") + " similarity=" + string_format(res.similarity, 1, 2) + " confidence="
        + string_format(res.confidence, 1, 2) + " us=" + string(us));
    // the strokes in the debug log too, in whole numbers and in pieces short enough for Android's log
    var t = "[";
    for (var i = 0; i < array_length(strokes); i++) {
        var st = strokes[i];
        t += (i > 0 ? ",[" : "[");
        for (var k = 0; k < array_length(st); k++) t += (k > 0 ? "," : "") + string(round(st[k]));
        t += "]";
    }
    t += "]";
    var parts = ceil(string_length(t) / 3000);
    for (var p = 0; p < parts; p++) show_debug_message("[gmgestures] STROKES " + string(D.drawn) + " " + string(p + 1) + "/"
        + string(parts) + " " + string_copy(t, p * 3000 + 1, 3000));
    if (D.drawn == 30) show_debug_message("[gmgestures] HAND DONE 30 drawings");
}

function demo_spell_of(label) {
    var D = global.demo;
    for (var i = 0; i < array_length(D.book); i++) if (D.book[i][0] == label) return [D.book[i][1], D.book[i][2]];
    return ["arcane wave", #7dffb0];
}

function demo_teach_start() {
    var D = global.demo;
    gestures_remove(D.rec, DEMO_MY_RUNE);
    gestures_capture_clear(D.cap);
    D.teaching = true;
    D.teach_count = 0;
    D.last_text = "Draw your own rune (1 of 3)";
    D.last_colour = c_white;
}

function demo_forget() {
    var D = global.demo;
    gestures_remove(D.rec, DEMO_MY_RUNE);
    D.teaching = false;
    D.last_text = "Your rune is forgotten";
    if (D.use_files && file_exists(DEMO_SAVE)) file_delete(DEMO_SAVE);
}

function demo_buttons() {
    var D = global.demo, out = [["teach", D.teaching ? "Teaching..." : "Teach a rune", 20, 650, 190, 44]];
    if (gestures_count(D.rec, DEMO_MY_RUNE) > 0 && !D.teaching) array_push(out, ["forget", "Forget my rune", 220, 650, 190, 44]);
    return out;
}

function demo_button_at(mx, my) {
    var b = demo_buttons();
    for (var i = 0; i < array_length(b); i++) if (point_in_rectangle(mx, my, b[i][2], b[i][3], b[i][2] + b[i][4], b[i][3] + b[i][5])) return b[i][0];
    return "";
}

// ---- the world ------------------------------------------------------------------------------------------------------

function demo_rand(n) {
    var D = global.demo;
    D.rng = (D.rng * 16807) mod 2147483647;
    return D.rng mod n;
}

function demo_spawn() {
    var D = global.demo, yy = 330 + demo_rand(300);
    var size = 18 + demo_rand(14);
    array_push(D.monsters, { px: 1320, py: yy, size: size, vel: 40 + demo_rand(40), frozen: 0, wob: demo_rand(100) });
}

function demo_kill(i) {
    var D = global.demo, m = D.monsters[i];
    array_push(D.effects, { kind: "pop", px: m.px, py: m.py, t: 0, life: 0.4, col: #7be36b, r: m.size });
    array_delete(D.monsters, i, 1);
    D.kills++;
}

function demo_nearest(px, py) {
    var D = global.demo, best = -1, bd = infinity;
    for (var i = 0; i < array_length(D.monsters); i++) {
        var d = point_distance(px, py, D.monsters[i].px, D.monsters[i].py);
        if (d < bd) {
            bd = d;
            best = i;
        }
    }
    return best;
}

function demo_cast(spell) {
    var D = global.demo, i, k;
    D.casts++;
    D.last_spell = spell;
    switch (spell) {
        case "fire":
            k = demo_nearest(DEMO_WIZ_X, DEMO_WIZ_Y);
            var tx = (k >= 0) ? D.monsters[k].px : 900, ty = (k >= 0) ? D.monsters[k].py : 450;
            array_push(D.bolts, { px: DEMO_WIZ_X + 30, py: DEMO_WIZ_Y - 60, tx: tx, ty: ty, vel: 900 });
            break;
        case "lightning":
            for (k = 0; k < 3; k++) {
                i = demo_nearest(DEMO_WIZ_X, DEMO_WIZ_Y);
                if (i < 0) break;
                array_push(D.effects, { kind: "zap", px: D.monsters[i].px, py: D.monsters[i].py, t: 0, life: 0.35, col: #ffe14d, r: 0 });
                demo_kill(i);
            }
            break;
        case "shield":
            D.shield = 6;
            break;
        case "heal":
            D.hp = D.hp_max;
            array_push(D.effects, { kind: "ring", px: DEMO_WIZ_X, py: DEMO_WIZ_Y - 40, t: 0, life: 0.8, col: #ff5c8a, r: 90 });
            break;
        case "vortex":
            array_push(D.effects, { kind: "vortex", px: 820, py: 480, t: 0, life: 1.6, col: #b27dff, r: 230 });
            break;
        case "meteor":
            array_push(D.effects, { kind: "meteor", px: 760, py: 470, t: 0, life: 0.9, col: #ffb14d, r: 600 });
            break;
        default:
            array_push(D.effects, { kind: "wave", px: DEMO_WIZ_X, py: DEMO_WIZ_Y - 40, t: 0, life: 0.9, col: #7dffb0, r: 520 });
            break;
    }
}

function demo_step_world(dt) {
    var D = global.demo, i, m, e;
    D.time += dt;
    D.shield = max(0, D.shield - dt);
    D.last_fade = max(0, D.last_fade - dt * 0.5);
    D.spawn_in -= dt;
    if (D.spawn_in <= 0) {
        demo_spawn();
        D.spawn_in = 1.2 + demo_rand(100) / 100;
    }
    for (i = array_length(D.monsters) - 1; i >= 0; i--) {
        m = D.monsters[i];
        m.px -= m.vel * dt;
        if (m.px < DEMO_WIZ_X + 40 + (D.shield > 0 ? 70 : 0)) {
            if (D.shield > 0) demo_kill(i);
            else {
                array_delete(D.monsters, i, 1);
                D.hp--;
                if (D.hp <= 0) D.hp = D.hp_max;  // it's a demo: the wizard just gets up again
            }
        }
    }
    for (i = array_length(D.bolts) - 1; i >= 0; i--) {
        var b = D.bolts[i], d = point_distance(b.px, b.py, b.tx, b.ty), stp = b.vel * dt;
        if (d <= stp) {
            array_push(D.effects, { kind: "boom", px: b.tx, py: b.ty, t: 0, life: 0.45, col: #ff7a2f, r: 90 });
            for (var k = array_length(D.monsters) - 1; k >= 0; k--) if (point_distance(b.tx, b.ty, D.monsters[k].px, D.monsters[k].py) < 90) demo_kill(k);
            array_delete(D.bolts, i, 1);
        } else {
            b.px += (b.tx - b.px) / d * stp;
            b.py += (b.ty - b.py) / d * stp;
        }
    }
    for (i = array_length(D.effects) - 1; i >= 0; i--) {
        e = D.effects[i];
        var was = e.t;
        e.t += dt;
        // the big spells strike halfway through
        if (was < e.life / 2 && e.t >= e.life / 2 && (e.kind == "vortex" || e.kind == "meteor" || e.kind == "wave")) {
            for (k = array_length(D.monsters) - 1; k >= 0; k--) if (point_distance(e.px, e.py, D.monsters[k].px, D.monsters[k].py) < e.r) demo_kill(k);
        }
        if (e.t >= e.life) array_delete(D.effects, i, 1);
    }
}

function demo_step() {
    var D = global.demo;
    if (D.replay != undefined) {
        var R = D.replay, t = get_timer();
        if (R.wait > 0) R.wait--;
        else if (R.s < array_length(R.strokes)) {
            var st = R.strokes[R.s];
            if (R.p < array_length(st)) {
                demo_input(st[R.p] - 120, st[R.p + 1] - 40, true, t);
                R.p += 2;
            } else {
                demo_input(0, 0, false, t);
                R.s++;
                R.p = 0;
            }
        } else demo_input(0, 0, false, t);
    } else demo_input(device_mouse_x(0), device_mouse_y(0), device_mouse_check_button(0, mb_left), get_timer());
    demo_step_world(min(delta_time / 1000000, 0.05));
}

// ---- drawing --------------------------------------------------------------------------------------------------------

function demo_draw() {
    var D = global.demo, i, k, m, e, a;
    draw_clear(#1d2333);
    draw_set_colour(#2b3550);
    draw_rectangle(0, 300, room_width, room_height, false);
    draw_set_colour(#34405f);
    for (i = 0; i < 12; i++) draw_line_width(0, 300 + i * 36, room_width, 300 + i * 36, 1);
    // the wizard
    var wx = DEMO_WIZ_X, wy = DEMO_WIZ_Y;
    if (D.shield > 0) {
        draw_set_alpha(0.25 + 0.1 * sin(D.time * 8));
        draw_set_colour(#59c3ff);
        draw_circle(wx, wy - 40, 110, false);
        draw_set_alpha(1);
    }
    draw_set_colour(#4b3a8f);
    draw_triangle(wx - 38, wy + 30, wx + 38, wy + 30, wx, wy - 60, false);
    draw_set_colour(#f2d3b1);
    draw_circle(wx, wy - 62, 20, false);
    draw_set_colour(#3a2c73);
    draw_triangle(wx - 30, wy - 72, wx + 30, wy - 72, wx + 6, wy - 140, false);
    draw_set_colour(#ffe14d);
    draw_circle(wx + 6, wy - 140, 5, false);
    draw_set_colour(#8a5a2b);
    draw_line_width(wx + 34, wy + 30, wx + 46, wy - 80, 5);
    // slimes
    for (i = 0; i < array_length(D.monsters); i++) {
        m = D.monsters[i];
        var sq = 1 + 0.12 * sin(D.time * 6 + m.wob);
        draw_set_colour(#4fbf5a);
        draw_ellipse(m.px - m.size * sq, m.py - m.size / sq, m.px + m.size * sq, m.py + m.size * 0.8, false);
        draw_set_colour(c_white);
        draw_circle(m.px - m.size * 0.35, m.py - m.size * 0.25, m.size * 0.22, false);
        draw_circle(m.px + m.size * 0.2, m.py - m.size * 0.25, m.size * 0.22, false);
        draw_set_colour(#10141f);
        draw_circle(m.px - m.size * 0.42, m.py - m.size * 0.25, m.size * 0.1, false);
        draw_circle(m.px + m.size * 0.13, m.py - m.size * 0.25, m.size * 0.1, false);
    }
    // spells
    for (i = 0; i < array_length(D.bolts); i++) {
        draw_set_colour(#ff7a2f);
        draw_circle(D.bolts[i].px, D.bolts[i].py, 14, false);
        draw_set_colour(#ffe14d);
        draw_circle(D.bolts[i].px, D.bolts[i].py, 7, false);
    }
    for (i = 0; i < array_length(D.effects); i++) {
        e = D.effects[i];
        var f = e.t / e.life;
        draw_set_colour(e.col);
        draw_set_alpha(1 - f);
        switch (e.kind) {
            case "zap":
                var px = e.px, py = -10;
                for (k = 1; k <= 6; k++) {
                    var nx = e.px + ((k mod 2) ? 18 : -18), ny = e.py * k / 6;
                    if (k == 6) nx = e.px;
                    draw_line_width(px, py, nx, ny, 5);
                    px = nx;
                    py = ny;
                }
                break;
            case "vortex":
                for (k = 0; k < 40; k++) {
                    var ang = k * 0.5 + e.t * 9, rr = e.r * (1 - k / 40) * (1 - f * 0.6);
                    draw_circle(e.px + cos(ang) * rr, e.py + sin(ang) * rr * 0.6, 6, false);
                }
                break;
            case "meteor":
                if (f < 0.5) {
                    var mx = lerp(e.px + 300, e.px, f * 2), my = lerp(-60, e.py, f * 2);
                    draw_circle(mx, my, 40, false);
                } else draw_circle(e.px, e.py, e.r * (f - 0.5) * 2, true);
                break;
            default:
                draw_circle(e.px, e.py, max(4, e.r * (e.kind == "pop" ? 1 + f : f)), e.kind != "pop" && e.kind != "boom");
        }
        draw_set_alpha(1);
    }
    // what was drawn last, fading out, and what is being drawn
    if (D.last_strokes != undefined && D.last_fade > 0 && !gestures_capture_is_drawing(D.cap)) {
        draw_set_alpha(D.last_fade);
        draw_set_colour(D.last_ok ? D.last_colour : #8a8f99);
        demo_draw_strokes_at(D.last_strokes, 6);
        draw_set_alpha(1);
    }
    draw_set_colour(D.teaching ? #7dffb0 : #ffe9a8);
    gestures_capture_draw(D.cap, 6);
    // the spell book
    draw_set_alpha(0.85);
    draw_set_colour(#141927);
    draw_roundrect(10, 10, 410, 236, false);
    draw_set_alpha(1);
    draw_set_halign(fa_center);
    draw_set_valign(fa_top);
    var cnt = array_length(D.book) + (gestures_count(D.rec, DEMO_MY_RUNE) > 0 ? 1 : 0);
    for (i = 0; i < cnt; i++) {
        var lab = (i < array_length(D.book)) ? D.book[i][0] : DEMO_MY_RUNE, sp = demo_spell_of(lab);
        var bx = 20 + (i mod 4) * 98, by = 20 + (i div 4) * 108;
        draw_set_colour(sp[1]);
        gestures_draw_strokes(gestures_template_strokes(D.rec, lab), bx + 14, by, 70, 70, 3);
        draw_set_colour(c_white);
        draw_text(bx + 49, by + 74, sp[0]);
    }
    draw_set_halign(fa_left);
    // the last result
    draw_set_colour(D.last_colour);
    draw_text_transformed(430, 22, D.last_text, 1.4, 1.4, 0);
    draw_set_colour(#c8cede);
    draw_text(430, 58, "Draw a rune anywhere with the mouse or a finger. Runes of two strokes are fine.");
    // life
    for (i = 0; i < D.hp_max; i++) {
        draw_set_colour(i < D.hp ? #ff5c8a : #3a4058);
        draw_circle(DEMO_WIZ_X - 60 + i * 30, DEMO_WIZ_Y + 60, 10, false);
    }
    // buttons
    var bt = demo_buttons();
    for (i = 0; i < array_length(bt); i++) {
        draw_set_colour(#3a4a7a);
        draw_roundrect(bt[i][2], bt[i][3], bt[i][2] + bt[i][4], bt[i][3] + bt[i][5], false);
        draw_set_colour(c_white);
        draw_set_halign(fa_center);
        draw_set_valign(fa_middle);
        draw_text(bt[i][2] + bt[i][4] / 2, bt[i][3] + bt[i][5] / 2, bt[i][1]);
        draw_set_halign(fa_left);
        draw_set_valign(fa_top);
    }
}

/// Draws strokes where they were drawn.
function demo_draw_strokes_at(strokes, w) {
    for (var i = 0; i < array_length(strokes); i++) {
        var a = strokes[i];
        for (var j = 0; j + 3 < array_length(a); j += 2) {
            draw_line_width(a[j], a[j + 1], a[j + 2], a[j + 3], w);
            draw_circle(a[j + 2], a[j + 3], w / 2, false);
        }
    }
}
