// GMGestures: catching what the player draws, stroke by stroke, with a mouse or a finger.

// ---- capturing ------------------------------------------------------------------------------------------------------

/// @func gestures_capture_create([wait])
/// @desc Makes a capture: it collects the strokes the player draws. A drawing is finished when no new stroke starts
/// @desc within `wait` seconds of the last one ending (0.4 by default), so shapes of several strokes (x, plus, arrows)
/// @desc work. With `wait` = 0 every stroke is a drawing of its own, finished as the button or finger is let go.
/// @returns {struct} the capture
function gestures_capture_create(wait = 0.4) {
    return { strokes: [], down: false, finished: false, up_time: 0, wait_us: max(0, wait) * 1000000, min_step: 2, count: 0 };
}

/// @func gestures_capture_step(capture, [device], [gui])
/// @desc Call it every step: it reads mouse button 1 or finger `device` (0 by default) and its place, in GUI
/// @desc coordinates (`gui` true, the default) or room coordinates (false).
/// @returns {bool} true in the step a drawing is finished: read it then with gestures_capture_strokes
function gestures_capture_step(capture, device = 0, gui = true) {
    var px = gui ? device_mouse_x_to_gui(device) : device_mouse_x(device);
    var py = gui ? device_mouse_y_to_gui(device) : device_mouse_y(device);
    return gestures_capture_add(capture, px, py, device_mouse_check_button(device, mb_left));
}

/// @func gestures_capture_add(capture, x, y, pressed, [time])
/// @desc Feeds one reading yourself, for input of your own (a stylus, a gamepad cursor, a replay): the place and
/// @desc whether the pen is down. `time` is in microseconds (get_timer() by default). A press after a finished drawing
/// @desc starts a new one.
/// @returns {bool} true when this reading finishes a drawing
function gestures_capture_add(capture, x, y, pressed, time = get_timer()) {
    if (pressed) {
        if (!capture.down) {
            if (capture.finished) {
                // a new drawing: a new array, so strokes read from the finished one stay as they were
                capture.strokes = [];
                capture.finished = false;
                capture.count = 0;
            }
            array_push(capture.strokes, [x, y]);
            capture.down = true;
            capture.count++;
            return false;
        }
        var st = capture.strokes[array_length(capture.strokes) - 1], m = array_length(st);
        if (point_distance(st[m - 2], st[m - 1], x, y) >= capture.min_step) {
            array_push(st, x, y);
            capture.count++;
        }
        return false;
    }
    if (capture.down) {
        capture.down = false;
        capture.up_time = time;
        if (capture.wait_us <= 0) {
            capture.finished = true;
            return true;
        }
        return false;
    }
    if (!capture.finished && array_length(capture.strokes) > 0 && time - capture.up_time >= capture.wait_us) {
        capture.finished = true;
        return true;
    }
    return false;
}

/// @func gestures_capture_strokes(capture)
/// @desc The strokes drawn so far (or the finished drawing): an array of strokes, each [x0, y0, x1, y1, ...]. Pass it
/// @desc to gestures_recognize or gestures_add. Don't change it; it stays valid after the capture moves on.
/// @returns {array} strokes
function gestures_capture_strokes(capture) {
    return capture.strokes;
}

/// @func gestures_capture_clear(capture)
/// @desc Forgets what was drawn (also a drawing in progress).
function gestures_capture_clear(capture) {
    capture.strokes = [];
    capture.down = false;
    capture.finished = false;
    capture.count = 0;
}

/// @func gestures_capture_is_drawing(capture)
/// @desc True while a drawing is in progress: a stroke is being drawn, or the capture waits for the next stroke.
/// @returns {bool} drawing
function gestures_capture_is_drawing(capture) {
    return !capture.finished && array_length(capture.strokes) > 0;
}

/// @func gestures_capture_point_count(capture)
/// @desc How many points the strokes hold.
/// @returns {real} count
function gestures_capture_point_count(capture) {
    return capture.count;
}

/// @func gestures_capture_draw(capture, [line_width])
/// @desc Draws the strokes where they were drawn, in the current draw colour.
function gestures_capture_draw(capture, line_width = 4) {
    var s = capture.strokes, i, j, a;
    for (i = 0; i < array_length(s); i++) {
        a = s[i];
        for (j = 0; j + 3 < array_length(a); j += 2) {
            draw_line_width(a[j], a[j + 1], a[j + 2], a[j + 3], line_width);
            draw_circle(a[j + 2], a[j + 3], line_width / 2, false);
        }
        draw_circle(a[0], a[1], line_width / 2, false);
    }
}
