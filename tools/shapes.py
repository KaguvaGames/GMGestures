"""The built-in shapes of GMGestures, in one place. make_builtin.py writes them into the GML script GMGestures_builtin, and
make_recordings.py draws the test strokes from them.

Each shape is a list of strokes; a stroke is a list of (x, y) points in a box about 100 wide, y going down as on the
screen. `either` marks shapes that people draw in both directions: their reversed strokes become a second example, so a
direction-aware recogniser takes both.
"""
import math


def arc(cx, cy, rx, ry, a0, a1, n=24):
    """Points on an ellipse from angle a0 to a1 (degrees, 0 = right, 90 = down as on the screen)."""
    return [(cx + rx * math.cos(math.radians(a0 + (a1 - a0) * i / n)), cy + ry * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]


def star(tall=1.0):
    pts = []
    for k in range(6):
        a = math.radians(-90 + k * 144)
        pts.append((50 + 50 / tall * math.cos(a), 52 + 50 * tall * math.sin(a)))
    return [pts]


def spiral():
    pts = []
    for i in range(61):
        t = i / 60
        a = math.radians(-90 + 720 * t)
        r = 6 + 44 * t
        pts.append((50 + r * math.cos(a), 50 + r * math.sin(a)))
    return [pts]


def heart():
    pts = []
    for i in range(49):
        t = math.pi * 2 * i / 48 + math.pi  # starts and ends at the dip at the top
        x = 16 * math.sin(t) ** 3
        y = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)
        pts.append((50 + x * 3, 45 - y * 3))
    return [pts]


def wave():
    return [[(i * 100 / 40, 50 - 25 * math.sin(math.pi * 2 * i / 20)) for i in range(41)]]


def infinity():
    pts = []
    for i in range(49):
        t = math.pi * 2 * i / 48
        pts.append((50 + 50 * math.sin(t), 50 + 22 * math.sin(2 * t)))
    return [pts]


# name: (strokes, either)
SHAPES = {
    "circle": ([arc(50, 50, 50, 50, -90, 270, 32)], True),
    "triangle": ([[(50, 0), (0, 87), (100, 87), (50, 0)]], True),
    "square": ([[(0, 0), (0, 100), (100, 100), (100, 0), (0, 0)]], True),
    "star": (star(), True),
    "x": ([[(0, 0), (100, 100)], [(100, 0), (0, 100)]], True),
    "plus": ([[(50, 0), (50, 100)], [(0, 50), (100, 50)]], True),
    "check": ([[(0, 55), (35, 100), (100, 0)]], False),
    "caret": ([[(0, 100), (50, 0), (100, 100)]], True),
    "v": ([[(0, 0), (50, 100), (100, 0)]], True),
    "zigzag": ([[(0, 20), (33, 80), (67, 20), (100, 80)]], True),
    "lightning": ([[(65, 0), (20, 55), (75, 45), (30, 100)]], True),
    "spiral": (spiral(), False),
    "heart": (heart(), True),
    "wave": (wave(), True),
    "infinity": (infinity(), True),
    "pigtail": ([[(0, 80), (40, 60), (70, 25), (72, 5), (55, 0), (45, 15), (55, 45), (100, 70)]], False),
    "arrow_right": ([[(0, 50), (100, 50)], [(70, 20), (100, 50), (70, 80)]], False),
    "arrow_left": ([[(100, 50), (0, 50)], [(30, 20), (0, 50), (30, 80)]], False),
    "arrow_up": ([[(50, 100), (50, 0)], [(20, 30), (50, 0), (80, 30)]], False),
    "arrow_down": ([[(50, 0), (50, 100)], [(20, 70), (50, 100), (80, 70)]], False),
    "line": ([[(0, 50), (100, 50)]], True),
    "line_vertical": ([[(50, 0), (50, 100)]], True),
    "hourglass": ([[(0, 0), (100, 0), (0, 100), (100, 100), (0, 0)]], True),
    "m": ([[(0, 100), (0, 0), (50, 60), (100, 0), (100, 100)]], False),
}


# More examples of some shapes, in the proportions people drew them (a person's drawings on a phone, 2026-12-25): one
# example per shape missed most of them. (label, strokes, either); make_builtin.py adds them after SHAPES.
EXTRA = [
    ("triangle", [[(50, 0), (5, 100), (95, 100), (50, 0)]], True),            # taller
    ("star", star(1.1), True),                                                # taller
    ("lightning", [[(65, 0), (25, 45), (65, 50), (25, 100)]], True),          # a short middle stroke
    ("lightning", [[(70, 0), (20, 45), (80, 55), (30, 100)]], True),          # the middle stroke going down
]
