# GMGestures API

Written by `tools/make_api_docs.py` from the comments in the scripts; edit those, not this file.

Parameters in [brackets] can be left out. A `recogniser` is made by `gestures_create`, a `capture` by
`gestures_capture_create`. `strokes` is an array of strokes, each an array of numbers `[x0, y0, x1, y1, ...]`.

Algorithms: `GESTURES_DOLLAR_Q` (0, the default), `GESTURES_DOLLAR_P` (1), `GESTURES_DOLLAR_1` (2). `GESTURES_VERSION` is
the version as text.

## Recognisers

### gestures_create

`gestures_create([algorithm], [builtin])`

Makes a recogniser: a set of templates (example drawings, each with a label) and the settings to compare drawings with them. `algorithm` is GESTURES_DOLLAR_Q (the default), GESTURES_DOLLAR_P or GESTURES_DOLLAR_1. `builtin` (true by default) adds the built-in shapes; pass false to start empty and add your own.

Returns `struct` the recogniser

### gestures_set_algorithm

`gestures_set_algorithm(recogniser, algorithm)`

GESTURES_DOLLAR_Q: compares the drawing's points as a cloud, so the strokes may come in any order and either direction. GESTURES_DOLLAR_P: the same idea without $Q's shortcuts: about 40 times slower, about as accurate; for checking $Q's answers or for small template sets. GESTURES_DOLLAR_1: compares the points in the order they were drawn, so the order and direction of the strokes count, and can allow for a turned drawing (gestures_set_rotation). The fastest: about half $Q's time.

### gestures_set_directional

`gestures_set_directional(recogniser, directional)`

For $Q and $P: true makes the direction of each stroke count (a line drawn left to right is not one drawn right to left), while the order of the strokes stays free. $1 always takes the direction into account. Shapes added with `either` = true are still taken both ways round.

### gestures_set_rotation

`gestures_set_rotation(recogniser, degrees)`

For $1: how far a drawing may be turned, either way, and still match (0, the default, = not at all; up to 180). A game usually wants 0 or a little, so an arrow up is not an arrow right.

### gestures_set_threshold

`gestures_set_threshold(recogniser, similarity, [confidence])`

Below these a drawing is "no match": `similarity` from 0 to 1 (0.7 by default), `confidence` from 0 to 1 (0.3 by default). Raise them to turn down sloppy drawings, lower them to accept more.

### gestures_set_points

`gestures_set_points(recogniser, points)`

How many points each drawing is turned into before it is compared (8 to 64, 24 by default). More is a little more accurate and slower ($Q and $P get slower with the square of it).

## Templates

### gestures_add

`gestures_add(recogniser, label, strokes, [either])`

Adds an example drawing with its label. Add a few (3 to 5) examples of each label, drawn as your players will draw them. `strokes` is an array of strokes, each an array of numbers x0, y0, x1, y1, ... (the shape of gestures_capture_strokes). Size and place don't matter. `either` (false by default) says the shape may be drawn either way round: a directional recogniser then also takes it reversed.

Returns `real` the number of templates now, or -1 if the strokes hold no points

### gestures_add_builtin

`gestures_add_builtin(recogniser, [labels])`

Adds the built-in shapes: circle, triangle, square, star, x, plus, check, caret, v, zigzag, lightning, spiral, heart, wave, infinity, pigtail, arrow_right, arrow_left, arrow_up, arrow_down, line, line_vertical, hourglass, m. `labels`, an array, adds only those. Each is one example drawn the usual way; arrows are two strokes, the line first; x and plus are two strokes.

Returns `real` the number of templates now

### gestures_builtin_labels

`gestures_builtin_labels()`

The labels of the built-in shapes, each once, in the order gestures_add_builtin adds them. Some shapes have more than one example (the ways people draw them), so there are more templates than labels.

Returns `array` labels

### gestures_remove

`gestures_remove(recogniser, label)`

Removes every example with this label.

Returns `real` how many were removed

### gestures_clear

`gestures_clear(recogniser)`

Removes all templates.

### gestures_count

`gestures_count(recogniser, [label])`

How many examples the recogniser holds, of one label or of all.

Returns `real` count

### gestures_labels

`gestures_labels(recogniser)`

The different labels the recogniser knows, in the order they were first added.

Returns `array` labels

### gestures_template_strokes

`gestures_template_strokes(recogniser, label, [example])`

The strokes of an example of a label (the first by default), in a box 1000 wide, to draw it as a hint.

Returns `array` strokes, or undefined if there is no such example

## Recognising

### gestures_recognize

`gestures_recognize(recogniser, strokes)`

Compares a drawing with the templates. The result is a struct: `gesture`: the label it matched, or "" for no match (below the thresholds of gestures_set_threshold); `best`: the nearest label even when it didn't match ("" when nothing comes within a similarity of 0.5, or of the threshold if that is lower); `similarity`: its score from 0 (nothing alike) to 1 (the same shape); `confidence`: from 0 (the runner-up is as near) to 1 (the runner-up is at least half as far again); `second`: the runner-up's label ("" if none); `matched`: true when `gesture` isn't "".

Returns `struct` the result

### gestures_ranking

`gestures_ranking(recogniser, strokes)`

Every label with its similarity to the drawing, nearest first: an array of structs { label, similarity }. Slower than gestures_recognize (it takes no shortcuts); for showing how near each shape was, or for tuning.

Returns `array` the ranking

## Saving and loading

### gestures_to_json

`gestures_to_json(recogniser)`

All the templates as JSON text, to save or send. The points are whole numbers in a box 1000 wide, so the text is the same on every platform.

Returns `string` JSON

### gestures_from_json

`gestures_from_json(recogniser, json, [replace])`

Reads templates written by gestures_to_json. `replace` (true by default) removes the recogniser's templates first; false adds to them. A text that isn't a template set changes nothing.

Returns `real` how many examples were read, or -1 if the text isn't a template set

### gestures_save

`gestures_save(recogniser, filename)`

Writes the templates to a file (in the game's save area; in a browser, its local storage).

Returns `bool` true when written

### gestures_load

`gestures_load(recogniser, filename, [replace])`

Reads templates from a file written by gestures_save, or an included file. `replace` as in gestures_from_json.

Returns `real` how many examples were read, or -1 if there is no such file or it isn't a template set

## Drawing

### gestures_draw_strokes

`gestures_draw_strokes(strokes, x, y, width, height, [line_width], [start_dots])`

Draws strokes fitted into a box (keeping their shape), in the current draw colour: a template as a hint, or what the player drew. `start_dots` (false by default) marks where each stroke starts, for direction-aware runes.

## Capturing

### gestures_capture_create

`gestures_capture_create([wait])`

Makes a capture: it collects the strokes the player draws. A drawing is finished when no new stroke starts within `wait` seconds of the last one ending (0.4 by default), so shapes of several strokes (x, plus, arrows) work. With `wait` = 0 every stroke is a drawing of its own, finished as the button or finger is let go.

Returns `struct` the capture

### gestures_capture_step

`gestures_capture_step(capture, [device], [gui])`

Call it every step: it reads mouse button 1 or finger `device` (0 by default) and its place, in GUI coordinates (`gui` true, the default) or room coordinates (false).

Returns `bool` true in the step a drawing is finished: read it then with gestures_capture_strokes

### gestures_capture_add

`gestures_capture_add(capture, x, y, pressed, [time])`

Feeds one reading yourself, for input of your own (a stylus, a gamepad cursor, a replay): the place and whether the pen is down. `time` is in microseconds (get_timer() by default). A press after a finished drawing starts a new one.

Returns `bool` true when this reading finishes a drawing

### gestures_capture_strokes

`gestures_capture_strokes(capture)`

The strokes drawn so far (or the finished drawing): an array of strokes, each [x0, y0, x1, y1, ...]. Pass it to gestures_recognize or gestures_add. Don't change it; it stays valid after the capture moves on.

Returns `array` strokes

### gestures_capture_clear

`gestures_capture_clear(capture)`

Forgets what was drawn (also a drawing in progress).

### gestures_capture_is_drawing

`gestures_capture_is_drawing(capture)`

True while a drawing is in progress: a stroke is being drawn, or the capture waits for the next stroke.

Returns `bool` drawing

### gestures_capture_point_count

`gestures_capture_point_count(capture)`

How many points the strokes hold.

Returns `real` count

### gestures_capture_draw

`gestures_capture_draw(capture, [line_width])`

Draws the strokes where they were drawn, in the current draw colour.
