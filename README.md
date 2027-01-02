# GMGestures

Recognise shapes that players draw with the mouse or a finger: spell runes, letters, arrows, circles, zig-zags and symbols
of several strokes. Use the 24 built-in shapes, or teach your own from a few examples. Every function starts with
`gestures_`.

![The demo: a lightning bolt drawn with a finger, against a golem of stone](docs/picture.jpg)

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

## When to use it

**A good choice for:**

- Spells, runes and letters drawn with a finger or mouse, with 24 shapes ready and your own from about 3 examples.
- The same answers on every platform, with nothing to build, because it is all GML.

**Better with something else:**

- Taps, drags, flicks, pinches and rotations: GameMaker's own Gesture events already do that.
- Handwriting of whole words: it compares one drawing with a list of shapes, so a text field is better.
- Games where every drawing must count: 26 of 32 shapes drawn by one person were right, so offer buttons too.

## The demo

Open `source/GMGestures_gml/GMGestures.yyp` and run it. A wizard duels with a golem of stone. The spells are runes: draw a
triangle for fire, lightning for lightning, a circle for a shield, a heart to heal, a spiral for a vortex and a star for a
meteor. Draw anywhere, with the mouse or a finger. The top lines show the shape found, its similarity, its confidence and
how long it took.

The duel is worked out by one shader, `shd_duel`: no models and no pictures. In the film of it (`tools/mac/show_mac.sh`) the runes are the
drawings a person made with a finger on a Pixel 9, from `datafiles/gestures/people.json`, recognised as they are drawn. The duel was tried on
macOS and Windows (2026-12-28), not yet on the other platforms.

Press **Teach a rune**, draw a shape of your own three times, and it becomes an arcane wave. It is saved and comes back the
next time; **Forget** removes it.

The round buttons at the top right, or the keys 1 to 5, open four more pages. Draw with the mouse or a finger:

- **Fireworks:** the line you draw bursts into a firework of its shape over a town by the water.
- **Letters:** capital letters become tubes of neon on a wet wall. The 26 letters are shapes the page adds itself, in `letter_strokes`.
- **Arrows:** an arrow tilts a wooden tray, and a steel ball rolls to the gems and the goal.
- **Pond:** draw a shape of your own three times, for example a fish. Then the pond knows it, and each one you draw swims away as a koi.

The pages are in `scripts/scr_pages`, and what they share in `scripts/scr_stage`. They have no pictures either.
They need a good graphics card. In a browser with an Intel HD Graphics 630 they ran at 8 to 14 frames a second, and the tray at 1. Not tried on phones.
`GMGESTURES_CLIP=<name>` makes a clip of a page or of the duel unattended.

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

Thresholds: `gestures_set_threshold(rec, 0.7, 0.3)` are the defaults, chosen on drawings by a person (below). Raise the
similarity to refuse sloppy drawings; raise the confidence to refuse drawings that look like two shapes at once.

Some built-in shapes have more than one example, in the proportions people draw them: a taller triangle and star, and
two more lightning bolts. A game's own shapes work best with a few examples each, drawn by people.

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
  too far away to be accepted. These changes cost a few correct answers on our recordings compared with $P (233 against
  235 of 240), for less than a thirtieth of the time.

When direction counts, each point also carries the direction of its stroke, and opposite directions add to the distance.

Confidence compares the best template with the best template of another label: 1 when the best is clearly nearer, 0 when
they are the same distance away.

## Tested

The self-test checks every function, mistakes in the input (which must give a clear answer, not an error), saving and
loading, the capture, learning new shapes from 3 examples, the demo's spells, the three recognisers on 240 recorded
drawings (the 24 shapes 10 times each, 3 of every 10 with the strokes in another order or direction) and 40 scribbles,
and 32 runes drawn by a person. Fourteen checksums of the answers must be the same on every platform: all gave
`ebc0eb0b3706fcf6`.

| Platform | Passed | Failed |
|---|---|---|
| Windows 11, 2027-01-01 | 475 | 0 |
| macOS (Apple silicon), 2027-01-01 | 475 | 0 |
| Linux (Ubuntu, virtual machine), 2027-01-01 | 475 | 0 |
| HTML5 (Edge, headless), 2027-01-01 | 475 | 0 |
| iOS (simulator) | 473 | 0 |
| Android (emulator) | 473 | 0 |
| **Pixel 9 (Android phone)** | 473 | 0 |
| **iPhone 13** | 473 | 0 |

All are VM builds of GameMaker 2024.14.4.268. The duel (2026-12-28) brought two more checks: 475 where the test was run after it.

### Drawn by a person

A person drew 32 runes with a finger on a Pixel 9, in the demo: 8 triangles, 14 lightning bolts, a circle, 3 hearts, 2
spirals and 4 stars (`datafiles/gestures/people.json`). They score lower than the recorded drawings: with one example of
each shape and the old threshold (similarity 0.75, confidence 0.2), only 7 of the 32 cast a spell. With the extra examples
and the new defaults:

| | right | no match | wrong |
|---|---|---|---|
| among the demo's six runes | 26 of 32 | 6 | 0 |
| among all 24 built-in shapes | 27 of 32 | 5 | 0 |

The extra examples and the threshold were chosen on these same drawings, by one person, so other people's drawings will
score lower than this. A game whose players fail a shape often can lower the threshold or add examples.

### Recorded drawings

Answers on the recordings, defaults:

| | right | no match | wrong | scribbles taken for a shape |
|---|---|---|---|---|
| $Q | 233 of 240 | 6 | 1 | 4 of 40 |
| $P | 235 of 240 | 4 | 1 | 8 of 40 |
| $1 (the 168 drawn in template order) | 165 of 168 | 3 | 0 | 3 of 40 |
| $Q, direction counts | 164 of 168 | 4 | 0 | 0 of 40 |
| $1, turned up to 30° | 168 of 168 | 0 | 0 | 4 of 40 |
| $Q with 16 points | 224 of 240 | 10 | 6 | 3 of 40 |

**The recordings are made by a program, not by people:** shapes with the wobble, uneven speed, overshoot and size changes
of hand drawing, with a fixed seed so every platform gets the same ones (`tools/make_recordings.py`). They turned out
cleaner than a person's drawings. **Never tried:** tablets, YYC builds, Firefox and Safari, consoles.

### Speed

Microseconds to recognise one drawing, VM builds. "Recorded": the recordings against the 24 built-in shapes (48
templates). "Person": the 32 drawings by a person, against the demo's six runes and against all 24 shapes.

| | $Q recorded, median / mean | $Q person, 6 runes, median | $Q person, 24 shapes, median | $1 recorded | $P recorded |
|---|---|---|---|---|---|
| **iPhone 13** | 768 / 1195 | 1042 | 1337 | 360 | 41 800 |
| **Pixel 9 (Android phone)** | 808 / 1253 | 1064 | 1400 | 382 | 39 900 |
| macOS (Mac mini, Apple silicon) | 740 / 1175 | 939 | 1223 | 335 | 37 400 |
| Android (emulator on the Mac mini) | 792 / 1240 | 1087 | 1374 | 374 | 40 800 |
| iOS (simulator on the Mac mini) | 1837 / 2379 | 1036 | 1941 | 503 | 56 300 |
| Windows 11 (laptop, busy with other builds) | 1377 / 2144 | 1589 | 2093 | 613 | 67 100 |
| HTML5 (Edge on the same laptop) | 800 / 1531 | 2100 | 2600 | 874 | 84 500 |
| Linux (virtual machine in a virtual machine) | 4158 / 6419 | 5581 | 7447 | 1955 | 225 700 |

The aim was under 1 ms on a phone. On the Pixel 9 and the iPhone 13 a recorded drawing takes 0.8 ms (median) with $Q
and a person's drawing among the demo's six runes about 1.05 ms; $1 takes under 0.4 ms. So it is about 1 ms, not clearly under it.
Drawings by people take longer than the recordings: they are further from every template, so $Q can skip fewer. To
spend less: fewer templates (only the shapes your game uses), $1, or fewer points (`gestures_set_points(rec, 16)`: about
two thirds of the time, a few more mistakes). YYC builds, which run GML faster, were not measured. A drawing is
recognised once, when it is finished, not every step.

## How it compares

Checked on 25 December 2026.

- **GameMaker itself** recognises taps, drags, flicks, pinches and rotations (its Gesture events), not drawn shapes, and
  YoYo Games publishes no shape recogniser.
- **A $1 script for GameMaker** was shared on the forums in 2016; it hasn't been updated since.
- **$1, $P and $Q** have ports for JavaScript, C#, C++, Java, Python, Godot and Unity; none for GML that we found.

## Support

GMGestures is free, also in games that you sell (see the licence). If it helps your game, you can support Kaguva on
Ko-fi: https://ko-fi.com/kaguva. Tips pay for new extensions and test devices. They are never required.

## Licence

Free for any purpose, also in games you sell, with one line in the credits: "Uses GMGestures by Kaguva". See
[LICENSE](LICENSE).

$1, $P and $Q were made by Jacob O. Wobbrock, Andrew D. Wilson, Yang Li, Radu-Daniel Vatavu, Lisa Anthony and Nathan
Magrofuoco, and published under the New BSD licence; their notices are in
[LICENSE-THIRD-PARTY.txt](LICENSE-THIRD-PARTY.txt). GMGestures isn't made or endorsed by them, their universities, or YoYo
Games.
