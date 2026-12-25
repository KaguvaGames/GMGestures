# GMGestures

Recognise shapes that players draw with the mouse or a finger: spell runes, letters, arrows, circles, zig-zags and symbols
of several strokes. Use the 24 built-in shapes, or teach your own from a few examples. Every function starts with
`gestures_`.

![The demo: a star drawn with the mouse casts a meteor](docs/picture.png)

- **Three proven recognisers:** $Q (the default), $P and $1, from the University of Washington's ACE Lab. Each compares a
  drawing with templates, so it needs no training: one example of a shape is enough to start, and three are better.
- **24 built-in shapes:** circle, triangle, square, star, x, plus, check, caret, v, zigzag, lightning, spiral, heart, wave,
  infinity, pigtail, the four arrows, two lines, hourglass and m.
- **Your own shapes from a few drawings.** Let players teach a rune in the game, or draw your templates once and save
  them. Template sets are saved and loaded as JSON.
- **Stroke order doesn't matter** with $Q and $P: a plus drawn across then down, or down then across, is the same plus.
  **Direction can matter** if you want it to: a line left to right can be a different spell from right to left.
- **A score and a confidence, and "no match".** Every answer gives the similarity to the best shape (0 to 1) and how far
  it is ahead of the next shape. Below your thresholds the answer is "no match", so a scribble casts nothing.
- **Capture included:** collects strokes from the mouse or fingers, and decides when a drawing of several strokes is
  finished.
- **The same answers on every platform:** a checksum of all the test answers is the same on Windows, macOS, Linux, HTML5,
  iOS and Android.

It is all GML: nothing to build for each platform.

```gml
// Create
rec = gestures_create();                  // $Q, with the built-in shapes
cap = gestures_capture_create();

// Step
if (gestures_capture_step(cap)) {         // a drawing was just finished
    var res = gestures_recognize(rec, gestures_capture_strokes(cap));
    if (res.matched) {
        switch (res.gesture) {
            case "triangle": cast_fire(); break;
            case "circle":   cast_shield(); break;
        }
    }
    gestures_capture_clear(cap);
}

// Draw GUI: show the strokes being drawn
gestures_capture_draw(cap);
```

Teach a shape of your own and keep it:

```gml
gestures_add(rec, "rune", strokes);       // call once for each example; 3 are plenty
gestures_save(rec, "runes.json");
// later
gestures_load(rec, "runes.json");
```

All 29 functions: [docs/API.md](docs/API.md).

## The demo

Open `source/GMGestures_gml/GMGestures.yyp` and run it. A wizard holds off slimes with the spells in the book: draw a
triangle for fire, lightning for lightning, a circle for a shield, a heart to heal, a spiral for a vortex and a star for a
meteor. Draw anywhere, with the mouse or a finger. The top line shows the shape found, its similarity, its confidence and
how long it took.

Press **Teach a rune**, draw a shape of your own three times, and it becomes an arcane wave. It is saved and comes back the
next time; **Forget** removes it.

The demo writes every drawing, with its strokes, the answer and the time, to `gmgestures_drawings.txt` in its save
folder, so drawings made by people can be read back and used as tests.

## Choosing a recogniser

| | Strokes in any order | Direction | Turned drawings | Speed |
|---|---|---|---|---|
| `GESTURES_DOLLAR_Q` (default) | yes | either way, or must match (`gestures_set_directional`) | no | fast |
| `GESTURES_DOLLAR_P` | yes | either way, or must match | no | about 40 times slower than $Q |
| `GESTURES_DOLLAR_1` | no: strokes in the order and direction drawn | must match | up to the angle you set | the fastest |

Use $Q. Use $1 when the order of the strokes is part of the shape, or when a drawing may be turned. $P gives about the same
answers as $Q and is there to check $Q's, or for a few templates.

Shapes added with `either` = true (most built-in ones) match drawn either way round in every mode; shapes added without it
(the arrows, check, spiral, pigtail, m) match only as drawn when direction counts.

Thresholds: `gestures_set_threshold(rec, 0.75, 0.2)` are the defaults. Raise the similarity to refuse sloppy drawings;
raise the confidence to refuse drawings that look like two shapes at once.

## How it works

A drawing is resampled to 24 points spread evenly along its strokes, moved to its centre and scaled to one size, so
where and how big it is drawn doesn't matter. Then:

- **$1** compares the points in order with each template's and turns the drawing a little to find its best angle.
- **$P** pairs each point with the nearest unpaired template point, the way the $P paper describes, from several starting
  points both ways round.
- **$Q** does what $P does, faster. Like the $Q paper, it skips templates whose lower bound (worked out from a grid of
  each template's nearest points) is already worse than the best so far, and gives up on a template as soon as its sum
  passes the best. GMGestures changes $Q in a few places to make it faster in GML: lower bounds from the template's grid
  only, templates tried in the order of their bounds, two starting points each way instead of √n, and no search for shapes
  too far away to be accepted. These changes cost a few correct answers on our recordings compared with $P (231 against
  233 of 240), for less than a fiftieth of the time.

When direction counts, each point also carries the direction of its stroke, and opposite directions add to the distance.

Confidence compares the best template with the best template of another label: 1 when the best is clearly nearer, 0 when
they are the same distance away.

## Tested

The self-test checks every function, mistakes in the input (which must give a clear answer, not an error), saving and
loading, the capture, learning new shapes from 3 examples, the demo's spells, and the three recognisers on 240 recorded
drawings (the 24 shapes 10 times each, 3 of every 10 with the strokes in another order or direction) and 40 scribbles.
Twelve checksums of the answers must be the same on every platform: all gave `9ffe5d05374dd916`.

| Platform | Passed | Failed |
|---|---|---|
| Windows 11 | 465 | 0 |
| macOS (Apple silicon) | 465 | 0 |
| Linux (Ubuntu, virtual machine) | 465 | 0 |
| HTML5 (Edge, headless) | 465 | 0 |
| iOS (simulator) | 465 | 0 |
| Android (emulator) | 465 | 0 |
| **Pixel 9 (Android phone)** | 465 | 0 |
| **iPhone 13** | 465 | 0 |

All are VM builds of GameMaker 2024.14.4.268.

Answers on the recordings, defaults (similarity 0.75, confidence 0.2):

| | right | no match | wrong | scribbles taken for a shape |
|---|---|---|---|---|
| $Q | 231 of 240 | 8 | 1 | 1 of 40 |
| $P | 233 of 240 | 5 | 2 | 2 of 40 |
| $1 (the 168 drawn in template order) | 163 of 168 | 5 | 0 | 1 of 40 |
| $Q, direction counts | 156 of 168 | 12 | 0 | |
| $1, turned up to 30° | 165 of 168 | 3 | 0 | 3 of 40 |
| $Q with 16 points | 215 of 240 | 19 | 6 | 1 of 40 |
| Learned from 3 examples, $Q | 166 of 168 | | | |

**The recordings are made by a program, not by people:** shapes with the wobble, uneven speed, overshoot and size changes
of hand drawing, with a fixed seed so every platform gets the same ones (`tools/make_recordings.py`). Drawings by real
people will be messier. **Never tried:** tablets, YYC builds, Firefox and Safari,
consoles.

### Speed

Microseconds to recognise one drawing against the 24 built-in shapes (40 templates), VM builds:

| | $Q mean | $Q median | $Q, direction counts | $1 | $P | adding an example |
|---|---|---|---|---|---|---|
| **iPhone 13** | 1076 | 695 | 2377 | 328 | 36 800 | 673 |
| **Pixel 9 (Android phone)** | 1108 | 722 | 2374 | 359 | 35 400 | 680 |
| HTML5 (Edge on a desktop PC) | 691 | 500 | 1986 | 220 | 26 000 | 438 |
| macOS (Mac mini, Apple silicon) | 1212 | 706 | 5878 | 333 | 40 100 | |
| Windows 11 (laptop, busy with other builds) | 4020 | 2725 | 5963 | 950 | 76 600 | 2084 |
| iOS (simulator on the Mac mini) | 2126 | 1481 | 4460 | 404 | 47 200 | 825 |
| Android (emulator on the Mac mini, during an iOS build) | 9905 | | | 1421 | | |
| Linux (virtual machine in a virtual machine) | 6005 | | | 2192 | | |

The laptop and the Mac mini were busy with other builds during these runs, so their numbers (and the simulators') are
high. The aim was under 1 ms on a phone. On a Pixel 9, half of the drawings take under 0.72 ms with $Q, but the mean is
1.1 ms and the slowest tenth take over 2 ms; an iPhone 13 is the same. $1 is under 0.4 ms on both, and $Q with 16 points
has a mean of 0.7 ms. Drawings by a person on the Pixel took longer: 2.3 ms median with $Q (0.45 to 4.7 ms), as sloppier
drawings let it skip fewer templates. YYC builds, which run GML faster, have not been measured. To spend less: use $1, fewer points (`gestures_set_points(rec, 16)`: about two thirds
of the time, a few more mistakes), or fewer templates. A drawing is
recognised once, when it is finished, not every step.

## How it compares

Checked on 25 December 2026.

- **GameMaker itself** recognises taps, drags, flicks, pinches and rotations (its Gesture events), not drawn shapes, and
  YoYo Games publishes no shape recogniser.
- **A $1 script for GameMaker** was shared on the forums in 2016; it hasn't been updated since.
- **$1, $P and $Q** have ports for JavaScript, C#, C++, Java, Python, Godot and Unity; none for GML that we found.

## Support

GMGestures is free, also in games that you sell (see the licence). If it helps your game, you can support Kaguva Games on
Ko-fi: https://ko-fi.com/kaguva. Tips pay for new extensions and test devices. They are never required.

## Licence

Free for any purpose, also in games you sell, with one line in the credits: "Uses GMGestures by Kaguva Games". See
[LICENSE](LICENSE).

$1, $P and $Q were made by Jacob O. Wobbrock, Andrew D. Wilson, Yang Li, Radu-Daniel Vatavu, Lisa Anthony and Nathan
Magrofuoco, and published under the New BSD licence; their notices are in
[LICENSE-THIRD-PARTY.txt](LICENSE-THIRD-PARTY.txt). GMGestures isn't made or endorsed by them, their universities, or YoYo
Games.
