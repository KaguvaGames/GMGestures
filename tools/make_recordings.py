"""Writes datafiles/gestures/recorded.json: the strokes the self-test recognises. Run it again only to change them (the
self-test's checksums change with them):

    python tools/make_recordings.py

They are drawn from the built-in shapes (tools/shapes.py) the way a hand draws them: a different size, slant, shake and
speed every time, corners cut or overshot, ends that stop short or run on, and points spaced as a mouse or a finger
sends them, rounded to whole pixels. Some are drawn in another stroke order or direction ("free"), and some are
scribbles that should match nothing. The random numbers come from a fixed seed, so the file is the same every run.
"""
import json, math, os, random

from shapes import SHAPES

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "source", "GMGestures_gml", "datafiles", "gestures", "recorded.json")
R = random.Random(20261225)


def dense(stroke, step=1.5):
    """The stroke with a point every `step` units, so the bends below act on its whole length."""
    out = [stroke[0]]
    for (x0, y0), (x1, y1) in zip(stroke, stroke[1:]):
        d = math.hypot(x1 - x0, y1 - y0)
        k = max(1, int(d / step))
        out += [(x0 + (x1 - x0) * i / k, y0 + (y1 - y0) * i / k) for i in range(1, k + 1)]
    return out


def smooth(stroke, passes):
    """Rounds corners a little, as a quick hand does."""
    for _ in range(passes):
        stroke = [stroke[0]] + [((a[0] + 2 * b[0] + c[0]) / 4, (a[1] + 2 * b[1] + c[1]) / 4) for a, b, c in zip(stroke, stroke[1:], stroke[2:])] + [stroke[-1]]
    return stroke


def ends(stroke):
    """Stops a little short or runs on a little at each end."""
    n = len(stroke)
    cut0 = int(n * R.uniform(0, 0.04))
    cut1 = int(n * R.uniform(0, 0.04))
    s = stroke[cut0:n - cut1] if n - cut1 - cut0 > 4 else stroke
    if R.random() < 0.4 and len(s) > 2:
        (x0, y0), (x1, y1) = s[-2], s[-1]
        d = math.hypot(x1 - x0, y1 - y0) or 1
        run = R.uniform(1, 6)
        s = s + [(x1 + (x1 - x0) / d * run, y1 + (y1 - y0) / d * run)]
    return s


def hand(strokes, size):
    """One drawing of a shape: the strokes in screen pixels, as a mouse or finger would send them."""
    ang = math.radians(R.uniform(-10, 10))
    sx = size * R.uniform(0.88, 1.12) / 100
    sy = size * R.uniform(0.88, 1.12) / 100
    shear = R.uniform(-0.12, 0.12)
    ox, oy = R.uniform(100, 900), R.uniform(100, 500)
    wob = [(R.uniform(0.01, 0.035) * size, R.uniform(0.004, 0.012), R.uniform(0, 6.3)) for _ in range(2)]
    out = []
    for st in strokes:
        st = smooth(dense(st), R.choice([0, 1, 3, 6]))
        st = ends(st)
        pts, run = [], 0.0
        for i, (x, y) in enumerate(st):
            if i:
                run += math.hypot(x - st[i - 1][0], y - st[i - 1][1])
            x, y = (x - 50) * sx, (y - 50) * sy
            x += shear * y
            x, y = x * math.cos(ang) - y * math.sin(ang), x * math.sin(ang) + y * math.cos(ang)
            for a, f, p in wob:
                x += a * math.sin(run * size / 100 * f + p)
                y += a * math.cos(run * size / 100 * f * 1.3 + p)
            pts.append((x + ox, y + oy))
        out.append(sample(pts))
    return out


def sample(pts):
    """Keeps the points a mouse or finger would send: a speed that changes along the stroke, read 60 times a second."""
    keep, since, speed = [pts[0]], 0.0, R.uniform(3, 14)
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        since += math.hypot(x1 - x0, y1 - y0)
        if since >= speed:
            keep.append((x1, y1))
            since = 0.0
            speed = min(30, max(2, speed * R.uniform(0.8, 1.25)))
    if keep[-1] != pts[-1]:
        keep.append(pts[-1])
    flat = []
    for x, y in keep:
        flat += [round(x + R.uniform(-0.6, 0.6)), round(y + R.uniform(-0.6, 0.6))]
    return flat


def scribble():
    """Something that is none of the shapes: a wandering line, a knot or a few loose dashes."""
    kind = R.choice(["walk", "knot", "dashes"])
    cx, cy, size = R.uniform(200, 800), R.uniform(150, 450), R.uniform(80, 260)
    if kind == "walk":
        x, y, a, pts = cx, cy, R.uniform(0, 6.3), []
        for _ in range(R.randint(30, 70)):
            a += R.uniform(-1.1, 1.1)
            x += math.cos(a) * size / 18
            y += math.sin(a) * size / 18
            pts.append((x, y))
        return [sample(pts)]
    if kind == "knot":
        f1, f2, p = R.choice([2, 3, 5]), R.choice([3, 4, 7]), R.uniform(0, 3)
        pts = [(cx + size / 2 * math.sin(f1 * t / 80 * 6.283 + p), cy + size / 2 * math.sin(f2 * t / 80 * 6.283)) for t in range(81)]
        return [sample(pts)]
    out = []
    for _ in range(R.randint(3, 5)):
        x, y, a, l = cx + R.uniform(-size, size) / 2, cy + R.uniform(-size, size) / 2, R.uniform(0, 6.3), R.uniform(0.15, 0.4) * size
        out.append(sample(dense([(x, y), (x + math.cos(a) * l, y + math.sin(a) * l)], 2)))
    return out


def main():
    rec = []
    for name, (strokes, either) in SHAPES.items():
        for k in range(10):
            size = R.choice([70, 110, 160, 240, 380])
            free = k >= 7
            st = [list(s) for s in strokes]
            if free:
                # another stroke order, and each stroke either way round
                R.shuffle(st)
                st = [s[::-1] if R.random() < 0.5 else s for s in st]
            elif either and R.random() < 0.5:
                st = [s[::-1] for s in st[::-1]]
            rec.append({"label": name, "free": free, "strokes": hand(st, size)})
    for k in range(40):
        rec.append({"label": "", "free": True, "strokes": scribble()})
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "w", newline="\n", encoding="utf-8") as f:
        f.write('{"gmgestures_recorded": 1, "drawings": [\n')
        f.write(",\n".join(json.dumps(r, separators=(",", ":")) for r in rec))
        f.write("\n]}\n")
    print("%s: %d drawings, %d bytes" % (OUT, len(rec), os.path.getsize(OUT)))


if __name__ == "__main__":
    main()
