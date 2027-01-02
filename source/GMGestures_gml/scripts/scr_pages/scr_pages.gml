// Four pages that turn drawings into something else: fireworks, a neon sign of letters, a tray steered with arrows, and a pond where the
// player teaches a shape of their own. The pictures are worked out by shaders; there are no image files.

// ---- fireworks: the shape you draw bursts in the sky -----------------------------------------------------------------

function SkyPage() : StagePage() constructor {
    hint = "Draw a heart, a star, a spiral, a circle, a triangle, a lightning bolt...";
    gestures_add_builtin(rec, ["heart", "star", "spiral", "circle", "triangle", "infinity", "lightning", "square", "hourglass", "wave"]);
    gestures_set_threshold(rec, 0.66, 0.2);
    shells = [];
    fire = -1;
    static COLOURS = { heart: [ #ff3d7a, #ffb3c8], star: [ #ffc23d, #fff2b8], spiral: [ #a46bff, #7de0ff], circle: [ #45b8ff, #d8f4ff], triangle: [ #ff6a2a, #ffd27a], infinity: [ #39e6b0, #e2ffd0],
        lightning: [ #ffe65a, #9fd0ff], square: [ #62e07a, #f0ffc0], hourglass: [ #ff8a5a, #ffe0a0], wave: [ #4dd8ff, #c0a8ff] };

    static on_shape = function(_res, _strokes) {
        if (!_res.matched) return;
        var _b = strokes_box(_strokes);
        burst(_res.gesture, strokes_spread(_strokes, 300), (_b[0] + _b[2]) / 2, (_b[1] + _b[3]) / 2, max(_b[2] - _b[0], _b[3] - _b[1]) * 1.5);
    };

    /// The sparks start on the line that was drawn and fly to the clean shape, which is larger.
    static burst = function(_name, _from, _x, _y, _size) {
        var _c = COLOURS[$ _name], _to = strokes_spread(strokes_fit(gestures_template_strokes(rec, _name), _x, _y, _size), 300), _n = array_length(_to) div 2, _m = array_length(_from) div 2, _list = [], _b = strokes_box(_from), _w = max(1, _b[2] - _b[0]), _h = max(1, _b[3] - _b[1]), _q = strokes_box(_to);
        for (var _i = 0; _i < _n; _i++) {
            // from the nearest place of the drawn line, both looked at in one size
            var _u = _b[0] + (_to[_i * 2] - _q[0]) / max(1, _q[2] - _q[0]) * _w, _v = _b[1] + (_to[_i * 2 + 1] - _q[1]) / max(1, _q[3] - _q[1]) * _h, _j = 0, _near = infinity;
            for (var _k = irandom(2); _k < _m; _k += 3) { var _d = sqr(_from[_k * 2] - _u) + sqr(_from[_k * 2 + 1] - _v); if (_d < _near) { _near = _d; _j = _k * 2; } }
            repeat (3) array_push(_list, [_from[_j], _from[_j + 1], _to[_i * 2] + random_range(-5, 5), _to[_i * 2 + 1] + random_range(-5, 5), random(1), 0]);
        }
        repeat (230) {              // glitter that flies further, in all directions
            var _a = random(360), _r = _size * random_range(0.35, 0.95), _j2 = irandom(_m - 1) * 2;
            array_push(_list, [_from[_j2], _from[_j2 + 1], _x + lengthdir_x(_r, _a), _y + lengthdir_y(_r, _a), random(1), 1]);
        }
        array_push(shells, { age: 0, x: _x, y: _y, size: _size, c1: _c[0], c2: _c[1], list: _list });
        if (array_length(shells) > 8) array_shift(shells);
    };

    static step = function(_dt) {
        for (var _i = array_length(shells) - 1; _i >= 0; _i--) {
            shells[_i].age += _dt;
            if (shells[_i].age > 3.6) array_delete(shells, _i, 1);
        }
    };

    static light_of = function(_age) { return exp(-_age * 1.5) * min(1, _age * 14) + 0.5 * exp(-sqr(_age - 0.1) * 90); };

    static draw = function() {
        var _k = stage_kit(), _w = min(1920, ceil(STAGE_W * _k.scale)), _i, _j;
        fire = stage_surface(fire, _w);
        stage_on(fire, _w);
        draw_clear_alpha(c_black, 1);
        gpu_set_blendmode_ext(bm_one, bm_one);
        gpu_set_tex_filter(true);
        for (_i = 0; _i < array_length(shells); _i++) {
            var _s = shells[_i], _a = _s.age, _g = 1 - exp(-_a * 4.6), _h = 1 - exp(-max(0, _a - 0.035) * 4.6), _fall = 30 * sqr(max(0, _a - 0.7)), _fall2 = 30 * sqr(max(0, _a - 0.78));
            for (_j = 0; _j < array_length(_s.list); _j++) {
                var _p = _s.list[_j], _own = _p[5] == 1, _e = _p[4], _end = _own ? 1.3 + _e : 2.3 + 1.2 * _e;
                if (_a > _end) continue;
                var _x = lerp(_p[0], _p[2], _g) + (_e - 0.5) * 26 * max(0, _a - 0.9), _y = lerp(_p[1], _p[3], _g) + _fall * (0.6 + 0.8 * _e);
                var _x0 = lerp(_p[0], _p[2], _h), _y0 = lerp(_p[1], _p[3], _h) + _fall2 * (0.6 + 0.8 * _e);
                var _b = power(1 - _a / _end, 0.7) * (_own ? 0.55 : 1);
                if (_a > 1.1) _b *= 0.35 + 0.65 * abs(sin(_a * (14 + 10 * _e) + _e * 50));
                var _c = merge_colour(_s.c2, _s.c1, clamp(_a * 2.2 - 0.2 + _e * 0.3, 0, 1)), _z = (_own ? 0.085 : 0.125) * (0.7 + 0.5 * _e), _v = point_distance(_x0, _y0, _x, _y);
                draw_sprite_ext(_k.dot, 0, (_x + _x0) / 2, (_y + _y0) / 2, _z + _v / 90, _z, point_direction(_x0, _y0, _x, _y), merge_colour(c_black, _c, _b), 1);
                draw_sprite_ext(_k.dot, 0, _x, _y, _z * 0.42, _z * 0.42, 0, merge_colour(c_black, c_white, _b), 1);
            }
            // the flash, and a glow that stays over the shape
            var _q = exp(-_a * 9);
            draw_sprite_ext(_k.dot, 0, _s.x, _s.y, _s.size / 60 * (1 + _a), _s.size / 60 * (1 + _a), 0, merge_colour(c_black, _s.c2, 0.55 * _q), 1);
            draw_sprite_ext(_k.dot, 0, _s.x, _s.y, _s.size / 48, _s.size / 48, 0, merge_colour(c_black, _s.c1, 0.20 * exp(-_a * 1.2)), 1);
        }
        gpu_set_tex_filter(false);
        gpu_set_blendmode(bm_normal);
        var _now = gestures_capture_strokes(cap);
        if (array_length(_now) > 0) ink_draw(strokes_spread(_now, clamp(gestures_capture_point_count(cap) * 4, 30, 420)), pen, 0.9, time);
        stage_off();
        var _f = array_create(16, 0), _t = array_create(16, 0), _n = array_length(shells);
        for (_i = 0; _i < min(4, _n); _i++) {
            _s = shells[_n - 1 - _i];
            var _q2 = light_of(_s.age), _rgb = stage_colour(_s.c1);
            _f[_i * 4] = _s.x; _f[_i * 4 + 1] = _s.y; _f[_i * 4 + 2] = _q2; _f[_i * 4 + 3] = _s.size;
            for (_j = 0; _j < 3; _j++) _t[_i * 4 + _j] = _rgb[_j];
        }
        // the line in the player's hand lights the scene a little too
        gpu_set_tex_filter(true);
        shader_set(shd_sky);
        shader_set_uniform_f(shader_get_uniform(shd_sky, "u_time"), time);
        shader_set_uniform_f_array(shader_get_uniform(shd_sky, "u_flash"), _f);
        shader_set_uniform_f_array(shader_get_uniform(shd_sky, "u_tint"), _t);
        draw_primitive_begin_texture(pr_trianglestrip, surface_get_texture(fire));
        draw_vertex_texture(0, 0, 0, 0);
        draw_vertex_texture(STAGE_W, 0, 1, 0);
        draw_vertex_texture(0, STAGE_H, 0, 1);
        draw_vertex_texture(STAGE_W, STAGE_H, 1, 1);
        draw_primitive_end();
        shader_reset();
        gpu_set_tex_filter(false);
    };

    static free = function() { if (surface_exists(fire)) surface_free(fire); };
}

// ---- letters: each becomes a tube of neon ----------------------------------------------------------------------------

/// The capital letters as people write them: strokes in a box of 1000
function letter_strokes(_letter) {
    static _all = undefined;
    if (_all == undefined) {
        var _arc = function(_x, _y, _rx, _ry, _a, _b) {        // from the angle _a to _b, 0 is right, 90 down
            var _r = [];
            for (var _i = 0; _i <= 20; _i++) { var _t = lerp(_a, _b, _i / 20); array_push(_r, _x + _rx * dcos(_t), _y + _ry * dsin(_t)); }
            return _r;
        };
        _all = {
            A: [[0, 1000, 420, 0, 840, 1000], [150, 650, 690, 650]],
            B: [[0, 1000, 0, 0], array_concat([0, 0], _arc(330, 240, 290, 240, -90, 90), [0, 480], _arc(370, 740, 310, 260, -90, 90), [0, 1000])],
            C: [_arc(480, 500, 480, 500, -50, -310)],
            D: [[0, 1000, 0, 0], array_concat([0, 0], _arc(260, 500, 500, 500, -90, 90), [0, 1000])],
            E: [[640, 0, 0, 0, 0, 1000, 640, 1000], [0, 480, 540, 480]],
            F: [[640, 0, 0, 0, 0, 1000], [0, 480, 520, 480]],
            G: [array_concat(_arc(480, 500, 480, 500, -50, -350), [940, 560, 560, 560])],
            H: [[0, 0, 0, 1000], [700, 0, 700, 1000], [0, 500, 700, 500]],
            I: [[0, 0, 0, 1000]],
            J: [array_concat([520, 0, 520, 720], _arc(260, 720, 260, 280, 0, 180))],
            K: [[0, 0, 0, 1000], [640, 0, 0, 560], [190, 400, 660, 1000]],
            L: [[0, 0, 0, 1000, 600, 1000]],
            M: [[0, 1000, 60, 0, 480, 640, 900, 0, 960, 1000]],
            N: [[0, 1000, 0, 0, 700, 1000, 700, 0]],
            O: [_arc(480, 500, 480, 500, -90, 270)],
            P: [[0, 1000, 0, 0], array_concat([0, 0], _arc(340, 270, 300, 270, -90, 90), [0, 540])],
            Q: [_arc(480, 500, 480, 500, -90, 270), [620, 680, 960, 1040]],
            R: [[0, 1000, 0, 0], array_concat([0, 0], _arc(340, 260, 290, 260, -90, 90), [0, 520, 300, 520, 660, 1000])],
            S: [array_concat(_arc(320, 250, 290, 250, -40, -270), _arc(320, 750, 310, 250, -90, 140))],
            T: [[0, 0, 760, 0], [380, 0, 380, 1000]],
            U: [array_concat([0, 0, 0, 650], _arc(350, 650, 350, 350, 180, 0), [700, 0])],
            V: [[0, 0, 400, 1000, 800, 0]],
            W: [[0, 0, 260, 1000, 530, 260, 800, 1000, 1060, 0]],
            X: [[0, 0, 720, 1000], [720, 0, 0, 1000]],
            Y: [[0, 0, 370, 480, 740, 0], [370, 480, 370, 1000]],
            Z: [[0, 0, 700, 0, 0, 1000, 700, 1000]],
        };
    }
    return _all[$ _letter];
}

function LettersPage() : StagePage() constructor {
    hint = "Draw capital letters, one after the other";
    for (var _i = 0; _i < 26; _i++) { var _c = chr(ord("A") + _i); gestures_add(rec, _c, letter_strokes(_c), true); }
    gestures_set_threshold(rec, 0.62, 0.05);
    signs = [];                 // the letters on the wall
    tube = -1; light = -1;
    full = 0;
    static SLOTS = 6;
    static HUES = [ #ff3b6b, #ffb02e, #38e07b, #2fb8ff, #b36bff, #ff6a3d];

    static on_shape = function(_res, _strokes) {
        if (!_res.matched || full > 0) return;
        // a letter goes where it was drawn, a little tidier: to one line and one height
        var _b = strokes_box(_strokes), _h = 218, _t = letter_strokes(_res.gesture), _tb = strokes_box(_t), _z = _h / (_tb[3] - _tb[1]), _x = (_b[0] + _b[2]) / 2;
        for (var _i = 0; _i < array_length(signs); _i++) if (abs(signs[_i].x - _x) < 80) { array_delete(signs, _i, 1); break; }
        array_push(signs, { letter: _res.gesture, x: _x, age: 0, wide: (_tb[2] - _tb[0]) * _z / 2, hue: HUES[floor(clamp(_x / STAGE_W, 0, 0.99) * 6)], from: strokes_spread(_strokes, 190),
            to: strokes_spread(strokes_fit(_t, _x, 288, _h * max(1, (_tb[2] - _tb[0]) / (_tb[3] - _tb[1]))), 190), on: 0 });
        array_sort(signs, function(_a, _c) { return sign(_a.x - _c.x); });
        if (array_length(signs) >= SLOTS) full = 4;
        repeat (40) { var _p = signs[0]; _i = irandom(array_length(_strokes) - 1); var _s = _strokes[_i], _j = irandom(array_length(_s) div 2 - 1) * 2; spark(_s[_j], _s[_j + 1], random_range(-120, 120), random_range(-160, 60), random_range(0.4, 1.1), random_range(3, 7), pen, 2, 260); }
    };

    /// Neon that starts: it blinks a few times, then burns with a faint hum.
    static glow_at = function(_a) {
        if (_a < 0.34) return 0;
        _a -= 0.34;
        if (_a < 0.07) return 1.3;
        if (_a < 0.16) return 0.08;
        if (_a < 0.24) return 1.0;
        if (_a < 0.36) return 0.15;
        return 1 + 0.5 * exp(-(_a - 0.36) * 5) + 0.03 * sin(_a * 70);
    };

    static step = function(_dt) {
        for (var _i = 0; _i < array_length(signs); _i++) { signs[_i].age += _dt; signs[_i].on = glow_at(signs[_i].age); }
        if (full > 0) {
            full -= _dt;
            if (full <= 0) { signs = []; full = 0; }
        }
    };

    static draw = function() {
        var _k = stage_kit(), _w = ceil(STAGE_W * min(1.5, _k.scale)), _i, _j, _s, _n = array_length(signs), _p;
        tube = stage_surface(tube, _w);
        light = stage_surface(light, 320);
        gpu_set_tex_filter(true);
        // the distance to the tubes
        stage_on(tube, _w);
        draw_clear_alpha(c_black, 1);
        gpu_set_blendmode_ext(bm_one, bm_one);
        gpu_set_blendequation(bm_eq_max);
        for (_i = 0; _i < _n; _i++) {
            _s = signs[_i];
            _p = points_of(_s);
            for (_j = 0; _j + 1 < array_length(_p); _j += 2) draw_sprite_ext(_k.cone, 0, _p[_j], _p[_j + 1], 40 / 63, 40 / 63, 0, c_white, 1);
        }
        gpu_set_blendequation(bm_eq_add);
        stage_off();
        // the light they throw on the wall
        stage_on(light, 320);
        draw_clear_alpha(c_black, 1);
        for (_i = 0; _i < _n; _i++) {
            _s = signs[_i];
            _p = points_of(_s);
            var _c = merge_colour(c_black, _s.hue, 0.042 * min(1.4, _s.on));
            for (_j = 0; _j + 1 < array_length(_p); _j += 8) { draw_sprite_ext(_k.dot, 0, _p[_j], _p[_j + 1], 2.4, 2.4, 0, _c, 1); draw_sprite_ext(_k.dot, 0, _p[_j], _p[_j + 1], 7.5, 7.5, 0, merge_colour(c_black, _c, 0.40), 1); }
        }
        // the hand with its line of light
        var _now = gestures_capture_strokes(cap);
        if (array_length(_now) > 0) {
            _p = strokes_spread(_now, 40);
            for (_j = 0; _j + 1 < array_length(_p); _j += 2) draw_sprite_ext(_k.dot, 0, _p[_j], _p[_j + 1], 3.4, 3.4, 0, #0a0602, 1);
        }
        gpu_set_blendmode(bm_normal);
        stage_off();
        var _slot = array_create(SLOTS * 4, 0), _tint = array_create(SLOTS * 4, 0);
        for (_i = 0; _i < min(SLOTS, _n); _i++) {
            _s = signs[_i];
            var _rgb = stage_colour(_s.hue);
            _slot[_i * 4] = _s.x; _slot[_i * 4 + 1] = _s.wide + 26; _slot[_i * 4 + 2] = _s.on; _slot[_i * 4 + 3] = clamp(_s.age * 3.5, 0, 1);
            for (_j = 0; _j < 3; _j++) _tint[_i * 4 + _j] = _rgb[_j];
        }
        shader_set(shd_neon);
        shader_set_uniform_f(shader_get_uniform(shd_neon, "u_time"), time);
        shader_set_uniform_f_array(shader_get_uniform(shd_neon, "u_slot"), _slot);
        shader_set_uniform_f_array(shader_get_uniform(shd_neon, "u_tint"), _tint);
        var _u = shader_get_sampler_index(shd_neon, "u_light");
        texture_set_stage(_u, surface_get_texture(light));
        gpu_set_tex_filter_ext(_u, true);
        draw_primitive_begin_texture(pr_trianglestrip, surface_get_texture(tube));
        draw_vertex_texture(0, 0, 0, 0);
        draw_vertex_texture(STAGE_W, 0, 1, 0);
        draw_vertex_texture(0, STAGE_H, 0, 1);
        draw_vertex_texture(STAGE_W, STAGE_H, 1, 1);
        draw_primitive_end();
        shader_reset();
        gpu_set_tex_filter(false);
        for (_i = 0; _i < _n; _i++) if (signs[_i].age < 0.45) ink_draw(points_of(signs[_i]), merge_colour(pen, signs[_i].hue, clamp(signs[_i].age * 3, 0, 1)), 1 - signs[_i].age / 0.45, time);
    };

    /// The drawn line turns into the clean letter.
    static points_of = function(_s) {
        var _f = stage_ease(0.02, 0.30, _s.age);
        if (_f >= 1) return _s.to;
        var _n = array_length(_s.to), _m = array_length(_s.from), _r = array_create(_n);
        for (var _i = 0; _i < _n; _i += 2) {
            var _j = min(_m div 2 - 1, floor(_i * _m / _n / 2)) * 2;
            _r[_i] = lerp(_s.from[_j], _s.to[_i], _f);
            _r[_i + 1] = lerp(_s.from[_j + 1], _s.to[_i + 1], _f);
        }
        return _r;
    };

    static free = function() { if (surface_exists(tube)) surface_free(tube); if (surface_exists(light)) surface_free(light); };
}

// ---- arrows: they tilt a tray, and the ball rolls --------------------------------------------------------------------

/// The tray: 7 x 5 rooms. Each room is a number: 1 a wall on its right, 2 a wall below it, 4 a gem.
function tray_level() {
    return {
        home: [0, 0], goal: [5, 3],
        rooms: [
            1, 0, 0, 6, 0, 0, 0,
            0, 4, 2, 3, 0, 1, 0,
            5, 2, 0, 4, 0, 1, 5,
            0, 2, 0, 2, 2, 0, 0,
            2, 0, 0, 6, 2, 0, 1,
        ] };
}

function TrayPage() : StagePage() constructor {
    hint = "Draw an arrow: the tray tilts and the ball rolls";
    gestures_add_builtin(rec, ["arrow_right", "arrow_left", "arrow_up", "arrow_down"]);
    gestures_set_directional(rec, false);
    gestures_set_threshold(rec, 0.6, 0.1);
    pen = #7fe0ff;
    map = -1;
    sent = [];                  // arrows that were understood: [points, seconds]
    static COLS = 7; static ROWS = 5;

    static start = function() {
        var _l = tray_level();
        rooms = [];
        array_copy(rooms, 0, _l.rooms, 0, array_length(_l.rooms));
        home = _l.home; goal = _l.goal;
        ball = [home[0], home[1]];
        roll = [0, 0];
        tilt = [0, 0]; want = [0, 0];
        from = undefined; to = undefined; run = 0; way = [0, 0]; gems = 0; won = 0; queue = []; knock = 0;
    };
    start();

    static on_shape = function(_res, _strokes) {
        if (!_res.matched || won > 0) return;
        array_push(sent, [strokes_spread(_strokes, 200), 1]);
        array_push(queue, _res.gesture);
    };

    static wall = function(_x, _y, _dx, _dy) {
        if (_x + _dx < 0 || _y + _dy < 0 || _x + _dx >= COLS || _y + _dy >= ROWS) return true;
        if (_dx == 1) return (rooms[_y * COLS + _x] & 1) != 0;
        if (_dx == -1) return (rooms[_y * COLS + _x - 1] & 1) != 0;
        if (_dy == 1) return (rooms[_y * COLS + _x] & 2) != 0;
        return (rooms[(_y - 1) * COLS + _x] & 2) != 0;
    };

    static go = function(_name) {
        var _dx = (_name == "arrow_right") - (_name == "arrow_left"), _dy = (_name == "arrow_down") - (_name == "arrow_up"), _x = round(ball[0]), _y = round(ball[1]);
        want = [_dx, _dy];
        way = [_dx, _dy];
        from = [_x, _y];
        while (!wall(_x, _y, _dx, _dy)) { _x += _dx; _y += _dy; if (_x == goal[0] && _y == goal[1]) break; }
        to = [_x, _y];
        run = -0.14;            // the tray tilts first
    };

    static step = function(_dt) {
        var _i;
        for (_i = array_length(sent) - 1; _i >= 0; _i--) { sent[_i][1] -= _dt * 1.5; if (sent[_i][1] <= 0) array_delete(sent, _i, 1); }
        if (to == undefined && array_length(queue) > 0 && won == 0) go(array_shift(queue));
        for (_i = 0; _i < 2; _i++) tilt[_i] += (want[_i] - tilt[_i]) * (1 - exp(-_dt * 7));
        knock = max(0, knock - _dt * 3);
        if (to != undefined) {
            run += _dt;
            var _long = abs(to[0] - from[0]) + abs(to[1] - from[1]), _s = run <= 0 ? 0 : 5.5 * run * run, _old = [ball[0], ball[1]];
            if (_s >= _long) {
                // it knocks against the wall and comes back a little
                var _end = sqrt(_long / 5.5), _u = run - _end, _back = 0.10 * min(1, _long / 2) * abs(sin(_u * 13)) * exp(-_u * 7);
                if (_u < _dt && _long > 0) knock = 1;
                ball = [to[0] - way[0] * _back, to[1] - way[1] * _back];
                if (_u > 0.34) { from = undefined; to = undefined; want = [0, 0]; if (round(ball[0]) == goal[0] && round(ball[1]) == goal[1]) won = 0.001; }
            } else ball = [from[0] + way[0] * _s, from[1] + way[1] * _s];
            roll[0] += (ball[0] - _old[0]) / 0.27;
            roll[1] += (ball[1] - _old[1]) / 0.27;
            var _r = clamp(round(ball[1]), 0, ROWS - 1) * COLS + clamp(round(ball[0]), 0, COLS - 1);
            if ((rooms[_r] & 4) != 0) {
                rooms[_r] -= 4;
                gems++;
                var _q = place(round(ball[0]), 0.4, round(ball[1]));
                sparks_burst(_q[0], _q[1], 46, 420, #66f0ff, 0.9, 9, 240);
            }
        }
        if (won > 0) {
            if (won < 0.01) { var _g = place(goal[0], 0.3, goal[1]); sparks_burst(_g[0], _g[1], 190, 760, #ffc84a, 1.5, 11, 300); }
            won += _dt;
            if (won > 2.6) start();
        }
    };

    /// A point of the tray in the picture. The shader has the same camera.
    static place = function(_x, _h, _y) {
        var _px = _x - 3, _pz = 2 - _y, _py = _h, _a = tilt[0] * 0.16, _b = tilt[1] * 0.16;
        var _t = _px * cos(_a) + _py * sin(_a); _py = -_px * sin(_a) + _py * cos(_a); _px = _t;
        _t = _pz * cos(_b) - _py * sin(_b); _py = _pz * sin(_b) + _py * cos(_b); _pz = _t;
        // camera at 0, 8.4, -5.2, looking at 0, 0, -0.15
        var _dy = -8.4, _dz = 5.05, _l = sqrt(_dy * _dy + _dz * _dz); _dy /= _l; _dz /= _l;
        var _ox = _px, _oy = _py - 8.4, _oz = _pz + 5.2, _deep = _oy * _dy + _oz * _dz, _up = _oy * _dz - _oz * _dy;
        return [640 + 360 * 3.3 * _ox / _deep, 360 - 360 * 3.3 * _up / _deep];
    };

    static draw = function() {
        if (surface_exists(map) && surface_get_width(map) != COLS) surface_free(map);
        if (!surface_exists(map)) map = surface_create(COLS, ROWS);
        stage_on(map, STAGE_W);
        draw_clear_alpha(c_black, 1);
        gpu_set_blendmode_ext(bm_one, bm_zero);
        for (var _i = 0; _i < COLS * ROWS; _i++) {
            var _r = rooms[_i];
            draw_set_colour(make_colour_rgb((_r & 1) * 255, (_r & 2) * 127, (_r & 4) * 63));
            draw_rectangle(_i mod COLS, _i div COLS, _i mod COLS + 1, _i div COLS + 1, false);
        }
        draw_set_colour(c_white);
        gpu_set_blendmode(bm_normal);
        stage_off();
        shader_set(shd_tray);
        shader_set_uniform_f(shader_get_uniform(shd_tray, "u_view"), STAGE_W / STAGE_H, time, won, knock);
        shader_set_uniform_f(shader_get_uniform(shd_tray, "u_tilt"), tilt[0] * 0.16, tilt[1] * 0.16, goal[0], goal[1]);
        shader_set_uniform_f(shader_get_uniform(shd_tray, "u_ball"), ball[0], ball[1], roll[0], roll[1]);
        draw_primitive_begin_texture(pr_trianglestrip, surface_get_texture(map));
        draw_vertex_texture(0, 0, 0, 0);
        draw_vertex_texture(STAGE_W, 0, 1, 0);
        draw_vertex_texture(0, STAGE_H, 0, 1);
        draw_vertex_texture(STAGE_W, STAGE_H, 1, 1);
        draw_primitive_end();
        shader_reset();
        for (_i = 0; _i < array_length(sent); _i++) {
            // the arrow shoots off in its direction
            var _p = sent[_i][0], _n = array_length(_p), _q = array_create(_n), _f = sqr(1 - sent[_i][1]) * 260;
            for (var _j = 0; _j < _n; _j += 2) { _q[_j] = _p[_j] + way[0] * _f; _q[_j + 1] = _p[_j + 1] + way[1] * _f; }
            ink_draw(_q, #66e8ff, sent[_i][1], time);
        }
    };

    static free = function() { if (surface_exists(map)) surface_free(map); };
}

// ---- the pond: teach it a shape of your own --------------------------------------------------------------------------

/// A fish in one line, as one draws it
function pond_fish_strokes() {
    static _f = undefined;
    if (_f == undefined) {
        var _a = [1000, 120];
        for (var _i = 0; _i <= 24; _i++) { var _t = _i / 24; array_push(_a, 800 - 800 * sin(pi * _t), 500 - 320 * cos(pi * _t) * (0.35 + 0.65 * sin(pi * _t)) * -1); }
        _f = [[1000, 150, 760, 430, 600, 580, 430, 680, 270, 700, 120, 630, 0, 500, 120, 370, 270, 300, 430, 320, 600, 420, 760, 570, 1000, 850]];
    }
    return _f;
}

function PondPage() : StagePage() constructor {
    hint = "Draw your own shape three times, such as a fish: then the pond knows it";
    pen = #ffe2a0;
    gestures_set_threshold(rec, 0.6, 0);
    taught = [];                // the three examples: [points, strokes, seconds]
    fish = [];
    rings = [];
    knows = false; glow = 0; pad_time = 0;
    static MOST = 7;

    static on_shape = function(_res, _strokes) {
        var _p = strokes_spread(_strokes, 180), _b = strokes_box(_strokes);
        if (!knows) {
            fading = [];
            gestures_add(rec, "mine", _strokes, true);
            array_push(taught, { points: _p, strokes: _strokes, age: 0, gone: 0 });
            ring((_b[0] + _b[2]) / 2, (_b[1] + _b[3]) / 2, 1);
            if (array_length(taught) == 3) { knows = true; glow = 1; hint = "Learned! Now each one you draw comes alive"; }
            return;
        }
        if (_res.matched) spawn(_p, _strokes);
    };

    /// The drawing becomes a koi, where it was drawn and as long as it was drawn
    static spawn = function(_points, _strokes) {
        var _b = strokes_box(_strokes), _x = (_b[0] + _b[2]) / 2, _y = (_b[1] + _b[3]) / 2, _w = _b[2] - _b[0], _h = _b[3] - _b[1];
        // the nose is where the line turns furthest from its ends
        var _a = _strokes[0], _n = array_length(_a), _tx = (_a[0] + _a[_n - 2]) / 2, _ty = (_a[1] + _a[_n - 1]) / 2;
        var _dir = point_direction(_tx, _ty, _x, _y);
        if (array_length(fish) >= MOST) array_shift(fish);
        array_push(fish, { x: _x, y: _y, dir: _dir, speed: 14, size: clamp(max(_w, _h), 150, 300), age: 0, wag: random(6), bend: 0, kind: array_length(fish) mod 5, seed: random(50), points: _points, home: random(360) });
        ring(_x, _y, 1.4);
        sparks_burst(_x, _y, 60, 300, pen, 0.9, 7, 40);
    };

    static ring = function(_x, _y, _power) { array_push(rings, [_x, _y, 0, _power]); if (array_length(rings) > 8) array_shift(rings); };

    static step = function(_dt) {
        var _i, _f;
        glow = max(0, glow - _dt * 0.8);
        for (_i = array_length(rings) - 1; _i >= 0; _i--) { rings[_i][2] += _dt; if (rings[_i][2] > 2.6) array_delete(rings, _i, 1); }
        if (last_x != undefined) { pad_time -= _dt; if (pad_time < 0) { pad_time = 0.16; ring(last_x, last_y, 0.35); } }
        for (_i = 0; _i < array_length(taught); _i++) {
            _f = taught[_i];
            _f.age += _dt;
            if (knows) {
                // the examples come alive too, one after the other
                _f.gone += _dt;
                if (_f.gone > 1.0 + _i * 0.35) { spawn(_f.points, _f.strokes); array_delete(taught, _i, 1); _i--; }
            }
        }
        for (_i = 0; _i < array_length(fish); _i++) {
            _f = fish[_i];
            _f.age += _dt;
            var _go = stage_ease(0.25, 1.2, _f.age);
            // it swims in a wide circle round the middle and keeps away from the others
            var _tx = 640 + 330 * dcos(_f.home + time * 16), _ty = 360 - 165 * dsin(_f.home + time * 16);
            for (var _j = 0; _j < array_length(fish); _j++) if (_j != _i) {
                var _o = fish[_j], _d = point_distance(_f.x, _f.y, _o.x, _o.y);
                if (_d < 230 && _d > 1) { _tx += (_f.x - _o.x) / _d * (230 - _d) * 2.4; _ty += (_f.y - _o.y) / _d * (230 - _d) * 2.4; }
            }
            if (_f.x < 190 || _f.x > STAGE_W - 190 || _f.y < 150 || _f.y > STAGE_H - 150) { _tx = lerp(_tx, 640, 0.85); _ty = lerp(_ty, 360, 0.85); }
            var _turn = clamp(angle_difference(point_direction(_f.x, _f.y, _tx, _ty), _f.dir), -75, 75) * _go;
            _f.bend += (_turn / 75 - _f.bend) * (1 - exp(-_dt * 3));
            _f.dir += _f.bend * 75 * _dt;
            _f.speed += ((95 + 45 * sin(_f.seed + time * 0.8)) * _go - _f.speed) * (1 - exp(-_dt * 2.2));
            _f.wag += _dt * (3.2 + _f.speed * 0.045);
            _f.x += lengthdir_x(_f.speed, _f.dir) * _dt;
            _f.y += lengthdir_y(_f.speed, _f.dir) * _dt;
        }
    };

    static draw = function() {
        var _i, _f, _a = array_create(MOST * 4, 0), _b = array_create(MOST * 4, 0), _r = array_create(32, 0);
        for (_i = 0; _i < array_length(fish); _i++) {
            _f = fish[_i];
            _a[_i * 4] = _f.x; _a[_i * 4 + 1] = _f.y; _a[_i * 4 + 2] = degtorad(_f.dir); _a[_i * 4 + 3] = _f.size * stage_ease(0, 0.5, _f.age);
            _b[_i * 4] = _f.wag; _b[_i * 4 + 1] = _f.bend; _b[_i * 4 + 2] = _f.kind; _b[_i * 4 + 3] = _f.seed;
        }
        for (_i = 0; _i < array_length(rings); _i++) for (var _j = 0; _j < 4; _j++) _r[_i * 4 + _j] = rings[_i][_j];
        shader_set(shd_pond);
        shader_set_uniform_f(shader_get_uniform(shd_pond, "u_time"), time);
        shader_set_uniform_f_array(shader_get_uniform(shd_pond, "u_koi"), _a);
        shader_set_uniform_f_array(shader_get_uniform(shd_pond, "u_koi2"), _b);
        shader_set_uniform_f_array(shader_get_uniform(shd_pond, "u_ring"), _r);
        stage_quad();
        shader_reset();
        for (_i = 0; _i < array_length(taught); _i++) {
            _f = taught[_i];
            ink_draw(_f.points, merge_colour(#58d8ff, #fff0b0, glow), 0.62 + 0.14 * sin(time * 3 + _i) + 0.5 * glow, time);
        }
        for (_i = 0; _i < array_length(fish); _i++) {
            _f = fish[_i];
            if (_f.age < 0.6) ink_draw(_f.points, pen, 1 - _f.age / 0.6, time);
        }
    };
}
