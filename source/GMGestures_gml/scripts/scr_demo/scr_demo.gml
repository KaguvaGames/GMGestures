// The demo of GMGestures: a wizard duels with a golem by drawing runes. Each rune is a spell; draw one anywhere with the
// mouse or a finger. "Teach a rune" lets you draw a rune of your own three times; it then casts the arcane wave.
// The scene and the spells are worked out by the shader shd_duel: the demo has no pictures, models or sounds.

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
        foe: demo_new_foe(), spells: [], hits: 0, blocked: 0, shake: 0, hurt: 0, staff: 0, shield_seen: 0, light: [1, 0.6, 0.2],
        hp: 5, hp_max: 5, shield: 0, time: 0, canvas: -1, wide: 0, glow: -1, last_info: "Draw a rune anywhere with the mouse or a finger",
        casts: 0, fizzles: 0, kills: 0, last_spell: "", last_text: "The golem wakes", last_colour: c_white,
        last_strokes: undefined, last_fade: 0, last_ok: false,
        teaching: false, teach_count: 0, drawn: 0, use_files: use_files, shots: shots, btn_down: false,
        film: undefined, eye: [0, 0, 0, 1.75],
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
        D.film = demo_film_begin();
        D.last_text = "Runes drawn by a person, with a finger";
        D.last_info = "GMGestures finds out which one it is, in plain GML";
    }
}

function demo_end() {
    var D = global.demo;
    if (surface_exists(D.canvas)) surface_free(D.canvas);
    if (surface_exists(D.glow)) surface_free(D.glow);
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
    var info = "similarity " + string_format(res.similarity, 1, 2) + ", confidence " + string_format(res.confidence, 1, 2) + ", " + string_format(us / 1000, 1, 2) + " ms";
    D.last_ok = res.matched;
    D.last_info = info;
    demo_log_drawing("cast", strokes, res, us);
    if (res.matched) {
        var sp = demo_spell_of(res.gesture);
        D.last_text = (res.gesture == sp[0] ? "" : res.gesture + ": ") + sp[0] + "!";
        D.last_colour = sp[1];
        demo_cast(sp[0]);
    } else {
        D.fizzles++;
        D.last_text = "The spell fizzles (nearest: " + res.best + ")";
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
    D.last_info = "Any shape you like, three times";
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
    var D = global.demo, out = [["teach", D.teaching ? "Teaching..." : "Teach a rune", 20, 600, 190, 50]];
    if (gestures_count(D.rec, DEMO_MY_RUNE) > 0 && !D.teaching) array_push(out, ["forget", "Forget my rune", 220, 600, 190, 50]);
    return out;
}

function demo_button_at(mx, my) {
    var b = demo_buttons();
    for (var i = 0; i < array_length(b); i++) if (point_in_rectangle(mx, my, b[i][2], b[i][3], b[i][2] + b[i][4], b[i][3] + b[i][5])) return b[i][0];
    return "";
}

// ---- the world ------------------------------------------------------------------------------------------------------

/// A golem that comes out of the mist
function demo_new_foe() {
    return { near: -2.2, back: 0, arms: 0, broken: 0, hp: 4, wait: 5, rock: 0, dead: 0 };
}

/// How long each spell is seen, when it strikes (0..1), and what it takes from the golem
function demo_spell_facts(spell) {
    switch (spell) {
        case "fire": return [1.5, 0.42, 1];
        case "lightning": return [0.9, 0.08, 1];
        case "vortex": return [2.3, 0.45, 1];
        case "meteor": return [2.2, 0.45, 2];
        case "heal": return [1.7, 0.3, 0];
        case "shield": return [0.6, 0.3, 0];
    }
    return [1.4, 0.5, 2];   // the arcane wave
}

function demo_cast(spell) {
    var D = global.demo, i;
    D.casts++;
    D.last_spell = spell;
    for (i = array_length(D.spells) - 1; i >= 0; i--) if (D.spells[i].name == spell) array_delete(D.spells, i, 1);
    array_push(D.spells, { name: spell, t: 0 });
    if (spell == "shield") D.shield = 6;
}

function demo_strike(spell) {
    var D = global.demo, F = D.foe, facts = demo_spell_facts(spell), hurt = facts[2];
    if (spell == "heal") D.hp = D.hp_max;
    if (hurt == 0 || F.hp <= 0) return;
    D.hits++;
    D.shake = spell == "meteor" ? 1 : 0.35;
    F.hp -= hurt;
    F.back = 1;
    F.near = max(-1, F.near - 0.35);
    if (F.rock == 0) F.arms = 0;
    F.wait = max(F.wait, 1.6);
    if (F.hp <= 0) {
        F.hp = 0;
        D.kills++;
    }
}

function demo_step_world(dt) {
    var D = global.demo, F = D.foe, i, s, f, was;
    D.time += dt;
    D.shield = max(0, D.shield - dt);
    D.last_fade = max(0, D.last_fade - dt * 2.2);
    D.shake = max(0, D.shake - dt * 1.6);
    D.hurt = max(0, D.hurt - dt * 1.5);
    for (i = array_length(D.spells) - 1; i >= 0; i--) {
        s = D.spells[i];
        f = demo_spell_facts(s.name);
        was = s.t;
        s.t += dt / f[0];
        if (was < f[1] && s.t >= f[1]) demo_strike(s.name);
        if (s.t >= 1) array_delete(D.spells, i, 1);
    }
    // the staff goes up for a drawing and for a spell
    var up = (array_length(D.spells) > 0 || gestures_capture_is_drawing(D.cap)) ? 1 : 0;
    D.staff += (up - D.staff) * (1 - exp(-dt * 7));
    D.shield_seen += ((D.shield > 0 ? 1 : 0) - D.shield_seen) * (1 - exp(-dt * 6));
    var col = array_length(D.spells) > 0 ? demo_colour_of(D.spells[array_length(D.spells) - 1].name) : #ffc65a;
    for (i = 0; i < 3; i++) {
        var c = (i == 0 ? colour_get_red(col) : (i == 1 ? colour_get_green(col) : colour_get_blue(col))) / 255;
        D.light[i] += (c * c - D.light[i]) * (1 - exp(-dt * 8));
    }
    // the golem
    F.back = max(0, F.back - dt * 1.5);
    if (F.hp <= 0) {
        F.dead += dt;
        F.broken = clamp((F.dead - 0.15) / 1.5, 0, 1);
        F.arms = max(0, F.arms - dt * 2);
        F.rock = 0;
        if (F.dead > 3) D.foe = demo_new_foe();
        return;
    }
    if (F.near < 0) F.near += dt * 0.55;
    else F.near = min(1, F.near + dt * 0.03);
    F.wait -= dt;
    if (F.rock > 0) {
        F.rock += dt / 0.9;
        F.arms = max(0, F.arms - dt * 3);
        if (F.rock >= 1) {
            F.rock = 0;
            F.wait = 5;
            D.shake = 0.5;
            if (D.shield <= 0) {
                D.hurt = 1;
                D.hp--;
                if (D.hp <= 0) D.hp = D.hp_max;     // it's a demo: the wizard just gets up again
            } else D.blocked++;
        }
    } else if (F.wait <= 0 && F.near >= 0) {
        F.arms = min(1, F.arms + dt * 0.7);
        if (F.arms >= 1) F.rock = 0.001;
    } else F.arms = max(0, F.arms - dt * 2);
}

function demo_colour_of(spell) {
    var D = global.demo;
    for (var i = 0; i < array_length(D.book); i++) if (D.book[i][1] == spell) return D.book[i][2];
    return #7dffb0;
}

/// How far a spell is, 0 when it isn't cast
function demo_spell_at(spell) {
    var D = global.demo;
    for (var i = 0; i < array_length(D.spells); i++) if (D.spells[i].name == spell) return max(0.001, D.spells[i].t);
    return 0;
}

function demo_step() {
    var D = global.demo;
    if (D.film != undefined) {
        demo_film_step();
        return;
    }
    demo_input(device_mouse_x(0), device_mouse_y(0), device_mouse_check_button(0, mb_left), get_timer());
    demo_step_world(min(delta_time / 1000000, 0.05));
}

// ---- the film: GMGESTURES_SHOW=1, 30 pictures a second in the folder show -------------------------------------------

/// The runes in it were drawn by a person, with a finger on a phone (gestures/people.json); the recogniser gets them point by point
function demo_film_begin() {
    var file = json_parse(test_read_file("gestures/people.json")), data = file[$ "drawings"], out = [], i, k;
    var want = [["triangle", 4.6], ["circle", 8.6], ["lightning", 13.2], ["heart", 17.0], ["spiral", 20.6], ["star", 25.2]];
    for (k = 0; k < array_length(want); k++) {
        for (i = 0; i < array_length(data); i++) {
            if (data[i][$ "label"] != want[k][0]) continue;
            if (gestures_recognize(global.demo.rec, data[i][$ "strokes"]).gesture == want[k][0]) break;
        }
        // to one size, beside the golem
        var st = data[i][$ "strokes"], x1 = infinity, y1 = infinity, x2 = -infinity, y2 = -infinity, a, j, fit = [], n = 0;
        for (a = 0; a < array_length(st); a++) for (j = 0; j < array_length(st[a]); j += 2) {
            x1 = min(x1, st[a][j]);
            x2 = max(x2, st[a][j]);
            y1 = min(y1, st[a][j + 1]);
            y2 = max(y2, st[a][j + 1]);
        }
        var z = 250 / max(x2 - x1, y2 - y1);
        for (a = 0; a < array_length(st); a++) {
            var line = [];
            for (j = 0; j < array_length(st[a]); j += 2) {
                array_push(line, 985 + (st[a][j] - (x1 + x2) / 2) * z, 290 + (st[a][j + 1] - (y1 + y2) / 2) * z);
                n++;
            }
            array_push(fit, line);
        }
        array_push(out, { at: want[k][1], strokes: fit, points: n, s: 0, p: 0 });
    }
    return { runes: out, i: 0, number: 0, clock: 0 };
}

function demo_film_step() {
    var D = global.demo, R = D.film, dt = 1 / 30;
    R.clock += dt;
    var t = R.clock * 1000000, down = false;
    if (R.i < array_length(R.runes) && R.clock >= R.runes[R.i].at) {
        var r = R.runes[R.i], each = max(1, ceil(r.points / 30));   // a rune takes about a second
        repeat (each) {
            if (r.s >= array_length(r.strokes)) break;
            var st = r.strokes[r.s];
            if (r.p < array_length(st)) {
                demo_input(st[r.p], st[r.p + 1], true, t);
                r.p += 2;
                down = true;
            } else {
                demo_input(0, 0, false, t);
                r.s++;
                r.p = 0;
                break;
            }
        }
        if (r.s >= array_length(r.strokes)) R.i++;
    }
    if (!down) demo_input(0, 0, false, t);
    // the golem throws its rock when the shield is up
    if (R.clock > 6.6 && R.clock < 6.65) D.foe.wait = 1.7;
    if (R.clock > 13 && D.foe.rock == 0 && D.foe.arms == 0) D.foe.wait = 9;
    demo_step_world(dt);
}

/// After the picture is on the screen
function demo_film_keep() {
    var R = global.demo.film;
    screen_save("show/" + string_replace_all(string_format(R.number, 4, 0), " ", "0") + ".png");
    R.number++;
    if (R.clock > 29) game_end();
}

// ---- drawing --------------------------------------------------------------------------------------------------------

function demo_say(px, py, text, col, scale = 1, shade = 0.7) {
    var a = draw_get_alpha();
    draw_set_colour(c_black);
    draw_set_alpha(a * shade);
    draw_text_transformed(px + 1.5, py + 1.5, text, scale, scale, 0);
    draw_set_alpha(a);
    draw_set_colour(col);
    draw_text_transformed(px, py, text, scale, scale, 0);
}

/// The widest of `_sizes` (small to large) that the graphics card draws in time: measured once, at the start. _draw(width) draws the scene on a
/// surface that wide and returns the surface; reading a point of it makes the graphics card finish
function demo_best_width(_sizes, _draw)
{
    surface_getpixel(_draw(320), 2, 2);             // the first picture also makes the shader ready
    var _t0 = get_timer(), _s = -1;
    repeat (4) _s = _draw(480);
    surface_getpixel(_s, 2, 2);
    var _ms = (get_timer() - _t0) / 4000, _best = _sizes[0];
    for (var _i = 1; _i < array_length(_sizes); _i++) if (_ms * sqr(_sizes[_i] / 480) < 17) _best = _sizes[_i];
    return _best;
}

/// The scene, on a surface of its own: slow graphics cards draw it smaller
function demo_draw_scene() {
    var D = global.demo;
    if (D.wide == 0) D.wide = D.shots ? 1280 : demo_best_width([480, 640, 800, 960, 1280], demo_draw_canvas);
    demo_draw_canvas(D.wide);
    gpu_set_tex_filter(true);
    draw_surface_stretched(D.canvas, 0, 0, room_width, room_height);
    gpu_set_tex_filter(false);
}

function demo_draw_canvas(w) {
    var D = global.demo, F = D.foe, h = w * 9 / 16;
    if (surface_exists(D.canvas) && surface_get_width(D.canvas) != w) surface_free(D.canvas);
    if (!surface_exists(D.canvas)) D.canvas = surface_create(w, h);
    surface_set_target(D.canvas);
    demo_draw_duel(w, h);
    surface_reset_target();
    return D.canvas;
}

/// The duel itself, w x h on the surface that is being drawn on
function demo_draw_duel(w, h) {
    var D = global.demo, F = D.foe;
    shader_set(shd_duel);
    shader_set_uniform_f(shader_get_uniform(shd_duel, "u_view"), 16 / 9, D.time, 0.28 * sin(D.time * 0.21), D.shake * D.shake);
    shader_set_uniform_f(shader_get_uniform(shd_duel, "u_eye"), D.eye[0], D.eye[1], D.eye[2], D.eye[3]);
    shader_set_uniform_f(shader_get_uniform(shd_duel, "u_foe"), F.near, F.back * F.back * (3 - 2 * F.back), F.arms * F.arms * (3 - 2 * F.arms), F.broken);
    shader_set_uniform_f(shader_get_uniform(shd_duel, "u_spell"), demo_spell_at("fire"), demo_spell_at("lightning"), D.shield_seen, demo_spell_at("vortex"));
    shader_set_uniform_f(shader_get_uniform(shd_duel, "u_spell2"), demo_spell_at("meteor"), demo_spell_at("heal"), demo_spell_at("arcane wave"), F.rock);
    shader_set_uniform_f(shader_get_uniform(shd_duel, "u_staff"), D.light[0], D.light[1], D.light[2], D.staff);
    draw_primitive_begin(pr_trianglestrip);
    draw_vertex_texture(0, 0, 0, 0);
    draw_vertex_texture(w, 0, 1, 0);
    draw_vertex_texture(0, h, 0, 1);
    draw_vertex_texture(w, h, 1, 1);
    draw_primitive_end();
    shader_reset();
}

/// The duel for the clips (scr_stage): the scene and the runes, no words
function demo_draw_clip() {
    var D = global.demo;
    demo_draw_duel(STAGE_W, STAGE_H);
    if (D.hurt > 0) {
        draw_set_alpha(0.25 * D.hurt);
        draw_set_colour(#a01010);
        draw_rectangle(0, 0, STAGE_W, STAGE_H, false);
        draw_set_alpha(1);
    }
    if (D.last_strokes != undefined && D.last_fade > 0 && !gestures_capture_is_drawing(D.cap)) {
        // the rune flies into the tip of the staff
        var g = clamp(sqr(1 - D.last_fade) * 1.15, 0, 0.96), pts = strokes_spread(D.last_strokes, 260), tip = demo_tip();
        for (var i = 0; i < array_length(pts); i += 2) {
            pts[i] = lerp(pts[i], tip[0], g);
            pts[i + 1] = lerp(pts[i + 1], tip[1], g);
        }
        ink_draw(pts, D.last_colour, 0.35 + 1.1 * D.last_fade, D.time, 1 - 0.5 * g);
    }
    var now = D.cap.finished ? [] : gestures_capture_strokes(D.cap);
    if (array_length(now) > 0) ink_draw(strokes_spread(now, clamp(D.cap.count * 4, 30, 420)), #ffb040, 1, D.time);
    sparks_draw();
}

/// Where the tip of the staff is in the picture
function demo_tip() { return demo_place(-1.02, 2.42 + 0.42 * global.demo.staff, 0.62 + 0.25 * global.demo.staff); }

/// Where a point of the duel is in the picture: the camera of shd_duel
function demo_place(x3, y3, z3) {
    var D = global.demo, side = 0.28 * sin(D.time * 0.21), ox = -1.55 + side + D.eye[0], oy = 2.35 + D.eye[1], oz = -4.5 + D.eye[2];
    var lx = 0.45 + side * 0.4 - ox, ly = 1.78 - oy, lz = 3.2 - oz, l = sqrt(lx * lx + ly * ly + lz * lz);
    lx /= l; ly /= l; lz /= l;
    var rl = sqrt(lx * lx + lz * lz), rx = lz / rl, rz = -lx / rl, ux = ly * rz, uy = lz * rx - lx * rz, uz = -ly * rx;
    var px = x3 - ox, py = y3 - oy, pz = z3 - oz, deep = px * lx + py * ly + pz * lz;
    return [STAGE_W / 2 + STAGE_H / 2 * D.eye[3] * (px * rx + pz * rz) / deep, STAGE_H / 2 - STAGE_H / 2 * D.eye[3] * (px * ux + py * uy + pz * uz) / deep];
}

/// Strokes of light. Band by band from the widest and darkest to the thin white one, on black, then added to the picture:
/// that way nothing gets brighter where a stroke crosses itself
function demo_draw_glow(strokes, col, power, to_x = 0, to_y = 0, gone = 0) {
    var D = global.demo, bands = 11, b, i, j;
    if (!surface_exists(D.glow)) D.glow = surface_create(room_width, room_height);
    surface_set_target(D.glow);
    draw_clear(c_black);
    for (b = 0; b <= bands; b++) {
        var f = b / bands, wide = lerp(64, 6, power2(f)) * (1 - 0.6 * gone);
        draw_set_colour(b == bands ? merge_colour(col, c_white, 0.85) : merge_colour(c_black, col, f * 0.9));
        for (i = 0; i < array_length(strokes); i++) {
            var a = strokes[i];
            for (j = 0; j + 1 < array_length(a); j += 2) {
                var px = lerp(a[j], to_x, gone), py = lerp(a[j + 1], to_y, gone);
                draw_circle(px, py, wide / 2, false);
                if (j > 0) draw_line_width(lerp(a[j - 2], to_x, gone), lerp(a[j - 1], to_y, gone), px, py, wide);
            }
        }
    }
    surface_reset_target();
    gpu_set_blendmode(bm_add);
    draw_surface_ext(D.glow, 0, 0, 1, 1, 0, c_white, clamp(power, 0, 1));
    gpu_set_blendmode(bm_normal);
}
function power2(f) { return 1 - (1 - f) * (1 - f); }

function demo_draw() {
    var D = global.demo, i, k;
    draw_set_font(fnt_gestures);
    draw_clear(c_black);
    demo_draw_scene();
    if (D.hurt > 0) {
        draw_set_alpha(0.35 * D.hurt);
        draw_set_colour(#a01010);
        draw_rectangle(0, 0, room_width, room_height, false);
        draw_set_alpha(1);
    }
    // the rune flies into the staff, or fades when it was none
    if (D.last_strokes != undefined && D.last_fade > 0 && !gestures_capture_is_drawing(D.cap)) {
        var g = 1 - D.last_fade;
        if (D.last_ok) demo_draw_glow(D.last_strokes, D.last_colour, 1.2 * D.last_fade + 0.3, 545, 262, D.teaching ? 0 : clamp(g * g * 1.15, 0, 0.94));
        else demo_draw_glow(D.last_strokes, #8a8f99, D.last_fade);
    }
    var now = D.cap.finished ? [] : gestures_capture_strokes(D.cap);
    if (array_length(now) > 0) demo_draw_glow(now, D.teaching ? #30ff80 : #ffb030, 1);
    // the spell book: the runes along the bottom
    var cnt = array_length(D.book) + (gestures_count(D.rec, DEMO_MY_RUNE) > 0 ? 1 : 0), left = D.film == undefined ? 440 : 640 - cnt * 60;
    draw_set_halign(fa_center);
    draw_set_valign(fa_top);
    for (i = 0; i < cnt; i++) {
        var lab = (i < array_length(D.book)) ? D.book[i][0] : DEMO_MY_RUNE, sp = demo_spell_of(lab), bx = left + i * 120, lit = demo_spell_at(sp[0]) > 0;
        draw_set_alpha(lit ? 0.75 : 0.45);
        draw_set_colour(lit ? merge_colour(c_black, sp[1], 0.4) : #070a16);
        draw_roundrect_ext(bx + 5, 600, bx + 115, 712, 16, 16, false);
        draw_set_alpha(1);
        draw_set_colour(sp[1]);
        gestures_draw_strokes(gestures_template_strokes(D.rec, lab), bx + 32, 610, 56, 56, 3);
        demo_say(bx + 60, 676, sp[0], c_white, 0.78);
    }
    draw_set_halign(fa_left);
    // what the recogniser said
    demo_say(24, 16, D.last_text, D.last_colour, 1.25);
    if (D.last_info != "") demo_say(26, 60, D.last_info, #c8d2ea, 0.85);
    // life: the wizard's, and the golem's under its feet
    for (i = 0; i < D.hp_max; i++) {
        draw_set_colour(i < D.hp ? #ff5c8a : #30364e);
        draw_circle(38 + i * 26, 575, 8, false);
    }
    if (D.foe.hp > 0 && D.foe.near > -0.6) for (i = 0; i < 4; i++) {
        draw_set_colour(i < D.foe.hp ? #ff7a2f : #30364e);
        draw_circle(1150 + i * 26, 575, 8, false);
    }
    if (D.film != undefined) return;
    var bt = demo_buttons();
    for (i = 0; i < array_length(bt); i++) {
        draw_set_alpha(0.75);
        draw_set_colour(#26345f);
        draw_roundrect_ext(bt[i][2], bt[i][3], bt[i][2] + bt[i][4], bt[i][3] + bt[i][5], 14, 14, false);
        draw_set_alpha(1);
        draw_set_halign(fa_center);
        draw_set_valign(fa_middle);
        demo_say(bt[i][2] + bt[i][4] / 2, bt[i][3] + bt[i][5] / 2, bt[i][1], c_white, 0.85);
        draw_set_halign(fa_left);
        draw_set_valign(fa_top);
    }
}
