"""Writes the script GMGestures_builtin (the built-in shapes) from tools/shapes.py:

    python tools/make_builtin.py
"""
import os

from shapes import EXTRA, SHAPES

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "source", "GMGestures_gml", "scripts", "GMGestures_builtin", "GMGestures_builtin.gml")

lines = [
    "// The built-in shapes of GMGestures. Written by tools/make_builtin.py from tools/shapes.py; change those, not this file.",
    "// Each is [label, drawn either way round, strokes]; a stroke is [x0, y0, x1, y1, ...] in a box 1000 wide, y down.",
    "",
    "function __gestures_builtin_shapes() {",
    "    return [",
]
for name, strokes, either in [(k, v[0], v[1]) for k, v in SHAPES.items()] + EXTRA:
    st = []
    for s in strokes:
        st.append("[" + ", ".join("%d, %d" % (round(x * 10), round(y * 10)) for x, y in s) + "]")
    lines.append('        ["%s", %s, [%s]],' % (name, "true" if either else "false", ", ".join(st)))
lines += ["    ];", "}", ""]
os.makedirs(os.path.dirname(OUT), exist_ok=True)
with open(OUT, "w", newline="\n", encoding="utf-8") as f:
    f.write("\n".join(lines))
print("%s: %d shapes, %d examples" % (OUT, len(SHAPES), len(SHAPES) + len(EXTRA)))
