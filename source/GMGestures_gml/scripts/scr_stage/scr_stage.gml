// What the pages of the demo share: lines of light, sparks, hand-drawn strokes, and the clips that are made unattended.
// Everything is placed in a picture of 1280 x 720, whatever the size it is drawn at.

#macro STAGE_W 1280
#macro STAGE_H 720
#macro INK_REACH 70         // how far the light of a line goes

/// The things all pages use. They are made once.
function stage_kit() {
    static _k = undefined;
    if (_k == undefined) _k = { cone: stage_dot(false), dot: stage_dot(true), ink: -1, scale: 1, sparks: [] };
    return _k;
}

/// A round dot of 128 points: soft, or a cone whose brightness is the distance to the edge.
function stage_dot(_soft) {
    var _s = surface_create(128, 128);
    surface_set_target(_s);
    draw_clear_alpha(c_black, 1);
    draw_set_circle_precision(64);
    if (_soft) for (var _i = 62; _i > 0; _i--) {
        var _f = 1 - _i / 62, _v = 255 * _f * _f * (3 - 2 * _f);
        draw_set_colour(make_colour_rgb(_v, _v, _v));
        draw_circle(64, 64, _i, false);
    }
    else draw_circle_colour(64, 64, 63, c_white, c_black, false);
    draw_set_circle_precision(24);
    draw_set_colour(c_white);
    surface_reset_target();
    var _r = sprite_create_from_surface(_s, 0, 0, 128, 128, false, false, 64, 64);
    surface_free(_s);
    return _r;
}

/// From here on, 1280 x 720 fills the surface that is being drawn on, which is _w wide.
function stage_open(_w) {
    var _z = _w / STAGE_W;
    stage_kit().scale = _z;
    matrix_set(matrix_world, matrix_build(0, 0, 0, 0, 0, 0, _z, _z, 1));
}
function stage_close() { matrix_set(matrix_world, matrix_build_identity()); }

/// Draws on another surface for a while, _w points wide for the 1280; stage_off goes back.
function stage_on(_surface, _w) {
    var _stack = stage_on_stack();
    array_push(_stack, [matrix_get(matrix_world), stage_kit().scale]);
    surface_set_target(_surface);
    stage_open(_w);
}
function stage_on_stack() { static _stack = []; return _stack; }
function stage_off() {
    var _stack = stage_on_stack(), _m = array_pop(_stack);
    surface_reset_target();
    matrix_set(matrix_world, _m[0]);
    stage_kit().scale = _m[1];
}

/// A surface for the 1280 x 720, _w points wide: the one given, or a new one when it is gone or has another size.
function stage_surface(_surface, _w) {
    if (surface_exists(_surface) && surface_get_width(_surface) != _w) surface_free(_surface);
    if (!surface_exists(_surface)) _surface = surface_create(_w, _w * 9 div 16);
    return _surface;
}

/// The whole picture, for a shader: v_uv goes from 0 to 1.
function stage_quad(_x1 = 0, _y1 = 0, _x2 = STAGE_W, _y2 = STAGE_H) {
    draw_primitive_begin(pr_trianglestrip);
    draw_vertex_texture(_x1, _y1, _x1 / STAGE_W, _y1 / STAGE_H);
    draw_vertex_texture(_x2, _y1, _x2 / STAGE_W, _y1 / STAGE_H);
    draw_vertex_texture(_x1, _y2, _x1 / STAGE_W, _y2 / STAGE_H);
    draw_vertex_texture(_x2, _y2, _x2 / STAGE_W, _y2 / STAGE_H);
    draw_primitive_end();
}

function stage_colour(_c) { return [colour_get_red(_c) / 255, colour_get_green(_c) / 255, colour_get_blue(_c) / 255]; }
function stage_ease(_a, _b, _t) { var _f = clamp((_t - _a) / (_b - _a), 0, 1); return _f * _f * (3 - 2 * _f); }

// ---- strokes ---------------------------------------------------------------------------------------------------------

/// Points spread evenly over strokes: [x, y, x, y, ...], about _count of them.
function strokes_spread(_strokes, _count) {
    var _all = 0, _i, _j, _a, _out = [];
    for (_i = 0; _i < array_length(_strokes); _i++) {
        _a = _strokes[_i];
        for (_j = 2; _j + 1 < array_length(_a); _j += 2) _all += point_distance(_a[_j - 2], _a[_j - 1], _a[_j], _a[_j + 1]);
    }
    var _step = max(0.01, _all / max(1, _count)), _left = 0;
    for (_i = 0; _i < array_length(_strokes); _i++) {
        _a = _strokes[_i];
        if (array_length(_a) < 4) { array_push(_out, _a[0], _a[1]); continue; }
        for (_j = 2; _j + 1 < array_length(_a); _j += 2) {
            var _d = point_distance(_a[_j - 2], _a[_j - 1], _a[_j], _a[_j + 1]);
            while (_left < _d) {
                array_push(_out, lerp(_a[_j - 2], _a[_j], _left / _d), lerp(_a[_j - 1], _a[_j + 1], _left / _d));
                _left += _step;
            }
            _left -= _d;
        }
    }
    return _out;
}

/// Strokes at another place and size: their box gets its middle at _x, _y and its longer side _size.
function strokes_fit(_strokes, _x, _y, _size, _angle = 0) {
    var _b = strokes_box(_strokes), _z = _size / max(1, _b[2] - _b[0], _b[3] - _b[1]), _out = [], _c = dcos(_angle), _s = dsin(_angle);
    for (var _i = 0; _i < array_length(_strokes); _i++) {
        var _a = _strokes[_i], _n = [];
        for (var _j = 0; _j + 1 < array_length(_a); _j += 2) {
            var _u = (_a[_j] - (_b[0] + _b[2]) / 2) * _z, _v = (_a[_j + 1] - (_b[1] + _b[3]) / 2) * _z;
            array_push(_n, _x + _u * _c - _v * _s, _y + _u * _s + _v * _c);
        }
        array_push(_out, _n);
    }
    return _out;
}

function strokes_box(_strokes) {
    var _r = [infinity, infinity, -infinity, -infinity];
    for (var _i = 0; _i < array_length(_strokes); _i++) for (var _j = 0, _a = _strokes[_i]; _j + 1 < array_length(_a); _j += 2) {
        _r[0] = min(_r[0], _a[_j]); _r[1] = min(_r[1], _a[_j + 1]);
        _r[2] = max(_r[2], _a[_j]); _r[3] = max(_r[3], _a[_j + 1]);
    }
    return _r;
}

// ---- lines of light --------------------------------------------------------------------------------------------------

/// Draws points as light, added to the picture. Each point is a cone and the brightest wins, so the surface holds the distance to the
/// line and the shader makes a thin white line with a glow of it. _points: from strokes_spread
function ink_draw(_points, _colour, _power, _time, _thick = 1) {
    var _k = stage_kit(), _n = array_length(_points), _b = [STAGE_W, STAGE_H, 0, 0], _i, _r = INK_REACH * _thick;
    if (_n < 2 || _power <= 0) return;
    for (_i = 0; _i < _n; _i += 2) {
        _b[0] = min(_b[0], _points[_i]); _b[1] = min(_b[1], _points[_i + 1]);
        _b[2] = max(_b[2], _points[_i]); _b[3] = max(_b[3], _points[_i + 1]);
    }
    _b = [max(0, _b[0] - _r), max(0, _b[1] - _r), min(STAGE_W, _b[2] + _r), min(STAGE_H, _b[3] + _r)];
    if (_b[2] <= _b[0] || _b[3] <= _b[1]) return;
    var _z = _k.scale, _w = ceil(STAGE_W * min(1.5, _z));
    _k.ink = stage_surface(_k.ink, _w);
    stage_on(_k.ink, _w);
    draw_clear_alpha(c_black, 1);
    gpu_set_blendmode_ext(bm_one, bm_one);
    gpu_set_blendequation(bm_eq_max);
    gpu_set_tex_filter(true);
    for (_i = 0; _i < _n; _i += 2) draw_sprite_ext(_k.cone, 0, _points[_i], _points[_i + 1], _r / 63, _r / 63, 0, c_white, 1);
    gpu_set_blendequation(bm_eq_add);
    stage_off();
    gpu_set_blendmode_ext(bm_one, bm_one);
    shader_set(shd_ink);
    var _c = stage_colour(_colour);
    shader_set_uniform_f(shader_get_uniform(shd_ink, "u_ink"), _c[0], _c[1], _c[2], _power);
    shader_set_uniform_f(shader_get_uniform(shd_ink, "u_time"), _time);
    draw_primitive_begin_texture(pr_trianglestrip, surface_get_texture(_k.ink));
    draw_vertex_texture(_b[0], _b[1], _b[0] / STAGE_W, _b[1] / STAGE_H);
    draw_vertex_texture(_b[2], _b[1], _b[2] / STAGE_W, _b[1] / STAGE_H);
    draw_vertex_texture(_b[0], _b[3], _b[0] / STAGE_W, _b[3] / STAGE_H);
    draw_vertex_texture(_b[2], _b[3], _b[2] / STAGE_W, _b[3] / STAGE_H);
    draw_primitive_end();
    shader_reset();
    gpu_set_tex_filter(false);
    gpu_set_blendmode(bm_normal);
}

// ---- sparks ----------------------------------------------------------------------------------------------------------

/// One spark: place, speed, seconds, size, colour, how much the air slows it, how hard it falls
function spark(_x, _y, _vx, _vy, _life, _size, _colour, _drag = 2, _fall = 60) {
    array_push(stage_kit().sparks, [_x, _y, _vx, _vy, _life, _life, _size, _colour, _drag, _fall, random(1)]);
}

function sparks_burst(_x, _y, _count, _speed, _colour, _life = 1, _size = 5, _fall = 60) {
    repeat (_count) {
        var _a = random(360), _v = _speed * sqrt(random(1));
        spark(_x, _y, lengthdir_x(_v, _a), lengthdir_y(_v, _a), _life * random_range(0.4, 1), _size * random_range(0.5, 1), _colour, 2.5, _fall);
    }
}

function sparks_step(_dt) {
    var _s = stage_kit().sparks, _n = array_length(_s), _w = 0;
    for (var _i = 0; _i < _n; _i++) {
        var _p = _s[_i], _f = exp(-_dt * _p[8]);
        _p[4] -= _dt;
        if (_p[4] <= 0) continue;
        _p[2] *= _f;
        _p[3] = _p[3] * _f + _p[9] * _dt;
        _p[0] += _p[2] * _dt;
        _p[1] += _p[3] * _dt;
        _s[_w++] = _p;
    }
    array_resize(_s, _w);
}

function sparks_draw() {
    var _k = stage_kit(), _s = _k.sparks;
    gpu_set_blendmode_ext(bm_one, bm_one);
    gpu_set_tex_filter(true);
    for (var _i = array_length(_s) - 1; _i >= 0; _i--) {
        var _p = _s[_i], _f = _p[4] / _p[5], _b = _f * (0.7 + 0.3 * sin(_p[4] * 40 + _p[10] * 40)), _v = point_distance(0, 0, _p[2], _p[3]), _z = _p[6] / 24 * (0.5 + 0.5 * _f);
        draw_sprite_ext(_k.dot, 0, _p[0], _p[1], _z * (1 + _v * 0.0045), _z, point_direction(0, 0, _p[2], _p[3]), merge_colour(c_black, _p[7], _b), 1);
        draw_sprite_ext(_k.dot, 0, _p[0], _p[1], _z * 0.35, _z * 0.35, 0, merge_colour(c_black, c_white, _b), 1);
    }
    gpu_set_tex_filter(false);
    gpu_set_blendmode(bm_normal);
}

// ---- a page ----------------------------------------------------------------------------------------------------------

/// What every page has: a recogniser, the player's line, and what happens to it when it is finished.
function StagePage() constructor {
    rec = gestures_create(GESTURES_DOLLAR_Q, false);
    cap = gestures_capture_create(0.35);
    time = 0;
    pen = #ffc46a;              // the colour of the line while it is drawn
    fading = [];                // finished drawings that were no shape: [points, seconds left]
    last_x = undefined; last_y = 0;
    hint = "";

    /// A finished drawing: _res is the recogniser's answer. Each page has its own.
    static on_shape = function(_res, _strokes) { };
    static step = function(_dt) { };
    static draw = function() { };
    static free = function() { };

    static input = function(_x, _y, _down, _now) {
        if (_down) {
            if (last_x != undefined) repeat (2) {
                var _f = random(1);
                spark(lerp(last_x, _x, _f), lerp(last_y, _y, _f), random_range(-50, 50), random_range(-70, 30), random_range(0.3, 0.9), random_range(3, 7), pen, 2, 90);
            }
            last_x = _x; last_y = _y;
        } else last_x = undefined;
        if (!gestures_capture_add(cap, _x, _y, _down, _now)) return;
        var _s = gestures_capture_strokes(cap);
        if (gestures_capture_point_count(cap) > 5) {
            var _res = gestures_recognize(rec, _s);
            if (!_res.matched) array_push(fading, [strokes_spread(_s, 160), 1]);
            on_shape(_res, _s);
        }
        gestures_capture_clear(cap);
    };

    static update = function(_dt) {
        time += _dt;
        for (var _i = array_length(fading) - 1; _i >= 0; _i--) {
            fading[_i][1] -= _dt * 1.6;
            if (fading[_i][1] <= 0) array_delete(fading, _i, 1);
        }
        sparks_step(_dt);
        step(_dt);
    };

    /// The line that is being drawn, over the picture
    static draw_pen = function() {
        for (var _i = 0; _i < array_length(fading); _i++) ink_draw(fading[_i][0], #7f8aa8, fading[_i][1] * 0.8, time);
        var _s = gestures_capture_strokes(cap);
        if (array_length(_s) > 0) ink_draw(strokes_spread(_s, max(30, min(420, gestures_capture_point_count(cap) * 4))), pen, 1, time);
        sparks_draw();
    };
}

// ---- which page is open ----------------------------------------------------------------------------------------------

/// Opens a page; "duel" is the wizard's duel in scr_demo
function stage_go(_name) {
    if (!variable_global_exists("stage_page")) global.stage_page = undefined;
    if (global.stage_page != undefined) { global.stage_page.free(); global.stage_page = undefined; }
    stage_kit().sparks = [];
    global.stage_name = _name;
    global.stage_held = true;       // the press that chose the page draws nothing
    switch (_name) {
        case "sky": global.stage_page = new SkyPage(); break;
        case "letters": global.stage_page = new LettersPage(); break;
        case "tray": global.stage_page = new TrayPage(); break;
        case "pond": global.stage_page = new PondPage(); break;
    }
}

function stage_names() { return ["duel", "sky", "letters", "tray", "pond"]; }

/// The five round buttons at the top right
function stage_button(_i) { return [1018 + _i * 56, 38]; }

function stage_draw_buttons() {
    static _icons = undefined;
    if (_icons == undefined) {
        var _all = gestures_create(GESTURES_DOLLAR_Q, true);
        _icons = [gestures_template_strokes(_all, "lightning"), gestures_template_strokes(_all, "star"), letter_strokes("A"), gestures_template_strokes(_all, "arrow_right"), pond_fish_strokes()];
    }
    var _n = stage_names();
    for (var _i = 0; _i < array_length(_n); _i++) {
        var _b = stage_button(_i), _on = global.stage_name == _n[_i];
        draw_set_alpha(_on ? 0.85 : 0.5);
        draw_set_colour(_on ? #b06a20 : #141a30);
        draw_circle(_b[0], _b[1], 24, false);
        draw_set_alpha(1);
        draw_set_colour(c_white);
        var _f = strokes_fit(_icons[_i], _b[0], _b[1], 24);
        for (var _k = 0; _k < array_length(_f); _k++) for (var _j = 2; _j + 1 < array_length(_f[_k]); _j += 2) draw_line_width(_f[_k][_j - 2], _f[_k][_j - 1], _f[_k][_j], _f[_k][_j + 1], 2.5);
    }
}

/// True when the press belongs to the buttons, or to the page that was left
function stage_buttons_step() {
    var _down = device_mouse_check_button(0, mb_left), _x = device_mouse_x(0), _y = device_mouse_y(0), _n = stage_names();
    if (global.stage_held) { if (_down) return true; global.stage_held = false; }
    for (var _i = 0; _i < array_length(_n); _i++) {
        var _b = stage_button(_i);
        if ((device_mouse_check_button_pressed(0, mb_left) && point_distance(_x, _y, _b[0], _b[1]) < 27) || keyboard_check_pressed(ord("1") + _i)) {
            stage_go(_n[_i]);
            return true;
        }
    }
    return false;
}

function stage_step() {
    var _p = global.stage_page, _busy = stage_buttons_step();
    if (_p != global.stage_page || _p == undefined) return _busy;
    _p.input(device_mouse_x(0), device_mouse_y(0), !_busy && device_mouse_check_button(0, mb_left), get_timer());
    _p.update(min(delta_time / 1000000, 0.05));
    return true;
}

function stage_draw() {
    var _p = global.stage_page;
    _p.draw();
    _p.draw_pen();
    draw_set_font(fnt_gestures);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    demo_say(24, 16, _p.hint, c_white, 0.95);
}

// ---- clips -----------------------------------------------------------------------------------------------------------

/// A hand for the clips: draws strokes in _secs seconds, with the small mistakes of a hand when _shake > 0. They go through the same input as
/// the mouse, point by point, and the recogniser answers as in a game.
function clip_hand(_at, _strokes, _secs, _shake = 0, _seed = 1) {
    var _out = [], _all = 0, _i, _j, _len = [];
    for (_i = 0; _i < array_length(_strokes); _i++) {
        var _p = strokes_spread([_strokes[_i]], 90), _n = [], _l = 0;
        for (_j = 0; _j < array_length(_p); _j += 2) {
            var _u = _j * 0.021 + _seed * 7.3 + _i * 3.1;
            array_push(_n, _p[_j] + _shake * (sin(_u) + 0.6 * sin(_u * 2.3 + 1)), _p[_j + 1] + _shake * (cos(_u * 1.13 + 2) + 0.6 * sin(_u * 1.9 + 4)));
            if (_j > 0) _l += point_distance(_p[_j - 2], _p[_j - 1], _p[_j], _p[_j + 1]);
        }
        array_push(_out, _n);
        array_push(_len, _l);
        _all += _l;
    }
    var _t = _at, _list = [];
    for (_i = 0; _i < array_length(_out); _i++) {
        var _d = max(0.10, _secs * _len[_i] / max(1, _all));
        array_push(_list, [_t, _t + _d, _out[_i]]);
        _t += _d + 0.10;
    }
    return _list;
}

/// Where the hand is at _t: [x, y] or undefined when it is up
function clip_hand_at(_hands, _t) {
    for (var _i = 0; _i < array_length(_hands); _i++) {
        var _h = _hands[_i];
        if (_t < _h[0] || _t > _h[1]) continue;
        var _f = (_t - _h[0]) / (_h[1] - _h[0]);
        _f = lerp(_f, _f * _f * (3 - 2 * _f), 0.6);
        var _n = array_length(_h[2]) div 2, _g = _f * (_n - 1), _a = floor(_g), _b = min(_a + 1, _n - 1);
        return [lerp(_h[2][_a * 2], _h[2][_b * 2], _g - _a), lerp(_h[2][_a * 2 + 1], _h[2][_b * 2 + 1], _g - _a)];
    }
    return undefined;
}

/// GMGESTURES_CLIP=<name>[-<one picture in N>]: makes a clip unattended, each picture a step of 1/60 second, whatever time it takes to draw,
/// drawn at 3840 x 2160 and made smaller, without words and buttons. Raw pictures of 1920 x 1080 (or PNG with N) in the save folder.
function clip_begin(_what) {
    var _p = string_split(_what, "-");
    random_set_seed(11);
    global.clip = { name: _p[0], every: array_length(_p) > 1 ? max(1, real(_p[1])) : 1, frame: 0, long: 10, hands: [], act: undefined, big: -1, small: -1, wait: 0, t: 0, look: [640, 360, 1] };
    clip_script(global.clip);
    // the hand may be at work before the first picture
    var _first = 0;
    for (var _i = 0; _i < array_length(global.clip.hands); _i++) _first = min(_first, global.clip.hands[_i][0]);
    global.clip.frame = floor(_first * 60) - 2;
    while (global.clip.frame < 0) clip_step();
}

function clip_step() {
    var _c = global.clip, _dt = 1 / 60;
    _c.t = _c.frame / 60;
    var _hits = global.demo.hits;
    if (_c.act != undefined) _c.act(_c.t, _dt);
    repeat (2) {        // a finger sends about 120 points a second
        var _t = _c.t + _c.wait, _h = clip_hand_at(_c.hands, _t), _us = 1000000 + _t * 1000000;
        if (global.stage_page != undefined) global.stage_page.input(_h == undefined ? 0 : _h[0], _h == undefined ? 0 : _h[1], _h != undefined, _us);
        else {
            if (_h != undefined && random(1) < 0.8) spark(_h[0], _h[1], random_range(-60, 60), random_range(-80, 30), random_range(0.3, 0.9), random_range(3, 7), #ffb44a, 2, 90);
            demo_input(_h == undefined ? 0 : _h[0], _h == undefined ? 0 : _h[1], _h != undefined, _us);
        }
        _c.wait += _dt / 2;
    }
    _c.wait = 0;
    if (global.stage_page != undefined) global.stage_page.update(_dt);
    else {
        demo_step_world(_dt);
        sparks_step(_dt);
        if (global.demo.hits > _hits) {     // a blow throws sparks
            var _f = global.demo.foe, _p = demo_place(2.35 - 0.75 * _f.near, 2.2, 6.2 - 2.6 * _f.near), _big = global.demo.last_spell == "meteor";
            sparks_burst(_p[0], _p[1], _big ? 260 : 70, _big ? 950 : 480, demo_colour_of(global.demo.last_spell), _big ? 1.6 : 0.9, _big ? 11 : 8, 420);
        }
    }
    _c.frame++;
}

function clip_run() {
    var _c = global.clip, _z = _c.every > 4 ? 1920 : 3840;
    do { clip_step(); } until (_c.frame >= _c.long * 60 || (_c.frame - 1) mod _c.every == 0);
    if (!surface_exists(_c.big)) _c.big = surface_create(_z, _z * 9 / 16);
    surface_set_target(_c.big);
    draw_clear_alpha(c_black, 1);
    stage_open(_z);
    if (global.stage_page != undefined) { global.stage_page.draw(); global.stage_page.draw_pen(); }
    else demo_draw_clip();
    stage_close();
    surface_reset_target();
    if (!surface_exists(_c.small)) _c.small = surface_create(1920, 1080);
    surface_set_target(_c.small);
    gpu_set_blendmode_ext(bm_one, bm_zero);
    gpu_set_tex_filter(true);
    // the camera of the flat pages: the middle of what is seen, and how near
    var _q = _c.look[2], _u = clamp(_c.look[0] / STAGE_W - 0.5 / _q, 0, 1 - 1 / _q) * _z, _v = clamp(_c.look[1] / STAGE_H - 0.5 / _q, 0, 1 - 1 / _q) * _z * 9 / 16;
    draw_surface_part_ext(_c.big, _u, _v, _z / _q, _z * 9 / 16 / _q, 0, 0, 1920 / _z * _q, 1920 / _z * _q, c_white, 1);
    gpu_set_tex_filter(false);
    gpu_set_blendmode(bm_normal);
    surface_reset_target();
    var _name = "clip/" + _c.name + "_" + string_replace_all(string_format(_c.frame, 4, 0), " ", "0");
    if (_c.every > 1) surface_save(_c.small, _name + ".png");
    else {
        var _b = buffer_create(1920 * 1080 * 4, buffer_fixed, 1);
        buffer_get_surface(_b, _c.small, 0);
        buffer_save(_b, _name + ".raw");
        buffer_delete(_b);
    }
    draw_surface_stretched(_c.small, 0, 0, room_width, room_height);
    if (_c.frame >= _c.long * 60) { show_debug_message("clip done"); game_end(); }
}

/// A rune drawn by a person with a finger (gestures/people.json) that the duel's recogniser knows, at a place and size. _skip: not the first one
function clip_person(_label, _x, _y, _size, _skip = 0) {
    static _data = undefined;
    if (_data == undefined) _data = json_parse(test_read_file("gestures/people.json"))[$ "drawings"];
    for (var _i = 0; _i < array_length(_data); _i++) {
        if (_data[_i][$ "label"] != _label || gestures_recognize(global.demo.rec, _data[_i][$ "strokes"]).gesture != _label) continue;
        if (_skip-- <= 0) return strokes_fit(_data[_i][$ "strokes"], _x, _y, _size);
    }
    return [];
}

function clip_script(_c) {
    var _all = gestures_create(GESTURES_DOLLAR_Q, true), _i, _add = function(_c, _list) { _c.hands = array_concat(_c.hands, _list); };
    switch (_c.name) {
        case "meteor":
            _c.long = 6.7;
            global.demo.foe.near = 1;
            repeat (560) demo_step_world(1 / 60);
            global.demo.foe.hp = 2; global.demo.foe.wait = 9; global.demo.foe.near = 1;
            _add(_c, clip_hand(-0.45, clip_person("star", 1010, 225, 320), 1.05));
            _add(_c, clip_hand(4.75, clip_person("lightning", 1030, 240, 320, 2), 0.5));
            _c.act = function(_t, _dt) {
                var _d = global.demo;
                _d.eye = [-0.15 + 0.10 * _t, -1.25 + 0.08 * _t, 1.15 + 0.05 * _t, 1.86];
                if (_d.foe.dead > 1.6) { _d.foe = demo_new_foe(); _d.foe.near = -0.9; _d.foe.wait = 9; }
            };
            break;
        case "spells":
            _c.long = 9;
            repeat (560) demo_step_world(1 / 60);
            global.demo.foe.hp = 4; global.demo.foe.near = 1;
            _add(_c, clip_hand(-0.3, clip_person("triangle", 985, 250, 300, 1), 0.9));
            _add(_c, clip_hand(3.2, clip_person("spiral", 985, 250, 310), 1.1));
            _add(_c, clip_hand(7.0, clip_person("lightning", 985, 255, 330), 0.5));
            _c.act = function(_t, _dt) {
                var _d = global.demo;
                _d.foe.wait = 9;
                _d.eye = [0.7 - 0.13 * _t, -0.7 - 0.05 * _t, 1.0, 1.88];
            };
            break;
        case "shield":
            _c.long = 8.6;
            repeat (560) demo_step_world(1 / 60);
            global.demo.foe.hp = 4; global.demo.foe.near = 1; global.demo.foe.wait = 0; global.demo.foe.arms = 0.5; global.demo.hp = 3;
            _add(_c, clip_hand(-0.1, clip_person("circle", 985, 250, 290), 0.85));
            _add(_c, clip_hand(3.5, clip_person("heart", 985, 250, 290), 0.95));
            _add(_c, clip_hand(6.3, clip_person("triangle", 985, 250, 300), 0.7));
            _c.act = function(_t, _dt) {
                var _d = global.demo;
                if (_t > 2) _d.foe.wait = 9;
                _d.eye = [-0.7 + 0.13 * _t, -0.95 + 0.06 * _t, 0.7 + 0.03 * _t, 1.76];
            };
            break;
        case "fireworks":
            _c.long = 11;
            stage_go("sky");
            _add(_c, clip_hand(-0.55, clip_person("heart", 420, 205, 210), 0.95));
            _add(_c, clip_hand(1.35, clip_person("star", 880, 200, 230), 0.95));
            _add(_c, clip_hand(3.15, clip_person("spiral", 560, 190, 220), 0.95));
            _add(_c, clip_hand(4.95, clip_hand_source(_all, "infinity", 860, 200, 260), 0.85, 3, 4));
            _add(_c, clip_hand(6.55, clip_person("circle", 330, 190, 190), 0.6));
            _add(_c, clip_hand(7.65, clip_person("heart", 660, 190, 220, 1), 0.7));
            _add(_c, clip_hand(8.85, clip_person("star", 985, 190, 210, 1), 0.65));
            global.stage_page.cap.wait_us = 200000;
            _c.act = function(_t, _dt) { global.clip.look = [640 + 40 * sin(_t * 0.3), 330, 1.10 - 0.008 * _t]; };
            break;
        case "letters":
            _c.long = 9.6;
            stage_go("letters");
            var _w = "MAGIC", _at = -0.45, _secs = [0.95, 1.0, 1.0, 0.3, 0.75];
            for (_i = 0; _i < 5; _i++) {
                var _s = letter_strokes(string_char_at(_w, _i + 1)), _b = strokes_box(_s), _h = clip_hand(_at, strokes_fit(_s, [205, 436, 672, 840, 1018][_i] + 6 * sin(_i * 5), 288 + 9 * sin(_i * 3.3), 220 * max(1, (_b[2] - _b[0]) / (_b[3] - _b[1])), 3.5 * sin(_i * 7 + 1)), _secs[_i], 5, _i + 3);
                _add(_c, _h);
                _at = _h[array_length(_h) - 1][1] + 0.62;
            }
            global.stage_page.cap.wait_us = 260000;
            _c.act = function(_t, _dt) { global.clip.look = [640 + lerp(-110, 0, stage_ease(0, 7.5, _t)), 350 + 20 * stage_ease(5, 10, _t), lerp(1.22, 1.0, stage_ease(0, 8.5, _t))]; };
            break;
        case "arrows":
            _c.long = 10;
            stage_go("tray");
            global.stage_page.cap.wait_us = 200000;
            var _way = ["down", "right", "up", "left", "down", "right", "down"], _when = [-0.35, 1.05, 2.55, 3.95, 5.40, 6.60, 7.95], _px = [330, 560, 960, 760, 380, 560, 930], _py = [330, 470, 380, 210, 350, 430, 330];
            for (_i = 0; _i < 7; _i++) _add(_c, clip_hand(_when[_i], clip_hand_source(_all, "arrow_" + _way[_i], _px[_i], _py[_i], 190), 0.48, 4, _i + 2));
            break;
        case "pond":
            _c.long = 12;
            stage_go("pond");
            global.stage_page.cap.wait_us = 200000;
            var _f = pond_fish_strokes(), _place = [[420, 230, 4], [820, 250, -5], [610, 480, 2], [360, 420, -3], [860, 440, 5]], _go = [-0.5, 0.95, 2.4, 4.7, 7.4];
            for (_i = 0; _i < 5; _i++) _add(_c, clip_hand(_go[_i], strokes_fit(_f, _place[_i][0], _place[_i][1], 250, _place[_i][2]), 0.95, 5, _i + 2));
            _c.act = function(_t, _dt) { global.clip.look = [640, 360, 1.12 - 0.010 * _t]; };
            break;
    }
}
function clip_hand_source(_all, _name, _x, _y, _size) { return strokes_fit(gestures_template_strokes(_all, _name), _x, _y, _size); }
