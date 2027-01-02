// A tray of wood with walls, a steel ball and gems, on a table by candle light. All of it is distances. The texture holds the walls:
// one point for each room, red a wall on its right, green a wall below it, blue a gem
precision highp float;
varying vec2 v_uv;
uniform vec4 u_view;    // width / height, seconds, seconds since the ball arrived, a knock
uniform vec4 u_tilt;    // the tray's angles, the room of the goal
uniform vec4 u_ball;    // the ball's room, how far it has rolled

float g_mat;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float value(vec2 p)
{
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float cloudy(vec2 p) { return value(p) * 0.5 + value(p * 2.1 + 3.1) * 0.27 + value(p * 4.3 + 7.7) * 0.15 + value(p * 8.7 + 1.3) * 0.08; }
float box(vec3 p, vec3 b, float r)
{
    vec3 q = abs(p) - b + r;
    return length(max(q, 0.0)) + min(max(q.x, max(q.y, q.z)), 0.0) - r;
}
float can(vec3 p, float r, float h, float e)
{
    vec2 q = vec2(length(p.xz) - r + e, abs(p.y) - h + e);
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - e;
}
void take(inout float d, float n, float m)
{
    if (n < d) { d = n; g_mat = m; }
}
// The world's point in the tray's own space, and back
vec3 into(vec3 p)
{
    float c = cos(u_tilt.y);
    float s = sin(u_tilt.y);
    p.yz = vec2(c * p.y - s * p.z, s * p.y + c * p.z);
    c = cos(u_tilt.x);
    s = sin(u_tilt.x);
    p.xy = vec2(c * p.x - s * p.y, s * p.x + c * p.y);
    return p;
}
vec3 outof(vec3 p)
{
    float c = cos(u_tilt.x);
    float s = sin(u_tilt.x);
    p.xy = vec2(c * p.x + s * p.y, -s * p.x + c * p.y);
    c = cos(u_tilt.y);
    s = sin(u_tilt.y);
    p.yz = vec2(c * p.y + s * p.z, -s * p.y + c * p.z);
    return p;
}
vec4 room(vec2 c)
{
    if (c.x < 0.0 || c.y < 0.0 || c.x > 6.0 || c.y > 4.0) return vec4(0.0);
    return step(0.3, texture2D(gm_BaseTexture, (c + 0.5) / vec2(7.0, 5.0)));
}
// 1 wood of the frame, 2 floor, 3 walls, 4 pegs of brass, 5 steel, 6 gem, 7 goal, 8 table, 9 candle, 10 flame, 11 brass things
float tray(vec3 w)
{
    vec3 p = into(w);
    float d = box(p - vec3(0.0, -0.12, 0.0), vec3(3.86, 0.16, 2.86), 0.05);
    if (d > 1.2) { g_mat = 1.0; return d - 0.6; }
    d = 1e5;
    // the frame
    vec3 q = p - vec3(0.0, 0.10, 0.0);
    vec2 f = vec2(abs(q.x) - 3.70, abs(q.z) - 2.70);
    float frame = max(f.x, f.y);
    float ring = max(abs(frame) - 0.16, abs(q.y) - 0.42);
    take(d, ring - 0.03, 1.0);
    take(d, max(frame, abs(p.y + 0.10) - 0.10), 2.0);
    if (frame < 0.1)
    {
        vec2 g = vec2(p.x + 3.5, 2.5 - p.z);
        vec2 c = floor(g);
        vec2 e = g - c - 0.5;
        vec4 r = room(c);
        vec4 left = room(c - vec2(1.0, 0.0));
        vec4 up = room(c - vec2(0.0, 1.0));
        float h = abs(p.y - 0.17) - 0.17;
        float walls = 1e5;
        if (r.r > 0.5 && c.x < 5.5) walls = min(walls, max(abs(e.x - 0.5), abs(e.y) - 0.5));
        if (left.r > 0.5) walls = min(walls, max(abs(e.x + 0.5), abs(e.y) - 0.5));
        if (r.g > 0.5 && c.y < 3.5) walls = min(walls, max(abs(e.y - 0.5), abs(e.x) - 0.5));
        if (up.g > 0.5) walls = min(walls, max(abs(e.y + 0.5), abs(e.x) - 0.5));
        take(d, length(max(vec2(walls - 0.050, h), 0.0)) - 0.022, 3.0);
        vec2 corner = abs(abs(e) - 0.5);
        vec3 k = vec3(corner.x, p.y - 0.20, corner.y);
        take(d, can(k, 0.085, 0.215, 0.02), 4.0);
        take(d, length(k - vec3(0.0, 0.215, 0.0)) - 0.062, 4.0);
        if (r.b > 0.5)
        {
            float t = u_view.y * 1.4 + c.x;
            vec3 z = vec3(e.x, p.y - 0.34 - 0.05 * sin(t * 1.7), e.y);
            z.xz = mat2(cos(t), -sin(t), sin(t), cos(t)) * z.xz;
            z = abs(z);
            take(d, max(dot(z, vec3(0.62, 0.48, 0.62)) - 0.135, max(z.x, z.z) - 0.165), 6.0);
        }
        vec2 o = g - u_tilt.zw - 0.5;
        take(d, max(abs(length(o) - 0.36) - 0.055, abs(p.y) - 0.035), 7.0);
        // no step over the edge of a room: the next one may hold something
        d = min(d, max(0.06, 0.5 - max(abs(e.x), abs(e.y)) + 0.05));
    }
    vec3 b = p - vec3(u_ball.x - 3.0, 0.27, 2.0 - u_ball.y);
    take(d, length(b) - 0.27, 5.0);
    return d;
}
vec3 candle(float k) { return k < 0.5 ? vec3(-5.35, -0.62, 2.05) : vec3(5.55, -0.62, 1.25); }
float things(vec3 p)
{
    float d = p.y + 0.62;
    g_mat = 8.0;
    for (int i = 0; i < 2; i++)
    {
        vec3 q = p - candle(float(i));
        float tall = i == 0 ? 0.62 : 0.42;
        take(d, can(q - vec3(0.0, 0.05, 0.0), 0.56, 0.05, 0.03), 11.0);
        take(d, max(abs(length(q.xz) - 0.53) - 0.03, abs(q.y - 0.10) - 0.05), 11.0);
        float a = atan(q.x, q.z);
        take(d, can(q - vec3(0.0, tall, 0.0), 0.27 + 0.014 * sin(a * 5.0 + 3.0 * sin(q.y * 4.0)), tall, 0.05), 9.0);
        take(d, can(q - vec3(0.0, tall * 2.0 + 0.05, 0.0), 0.018, 0.07, 0.01), 1.0);
    }
    // coins on the table
    for (int i = 0; i < 5; i++)
    {
        float k = float(i);
        vec3 q = p - vec3(-4.9 + 0.52 * k - 0.35 * step(2.5, k), -0.585 + 0.07 * step(3.5, k), -2.85 - 0.33 * sin(k * 2.4));
        take(d, can(q, 0.27, 0.035, 0.015), 11.0);
    }
    vec3 q = p - vec3(5.05, -0.48, -2.35);          // a little compass
    take(d, can(q, 0.66, 0.14, 0.05), 11.0);
    return d;
}
float map(vec3 p)
{
    float d = things(p);
    float m = g_mat;
    float n = tray(p);
    if (n < d) { d = n; m = g_mat; }
    g_mat = m;
    return d;
}
vec3 normal(vec3 p)
{
    vec2 e = vec2(0.0016, -0.0016);
    return normalize(e.xyy * map(p + e.xyy) + e.yyx * map(p + e.yyx) + e.yxy * map(p + e.yxy) + e.xxx * map(p + e.xxx));
}
float shade(vec3 p, vec3 to, float far, float hard)
{
    float t = 0.03;
    float r = 1.0;
    for (int i = 0; i < 34; i++)
    {
        float h = map(p + to * t);
        r = min(r, hard * h / t + 0.02);
        t += clamp(h, 0.025, 0.45);
        if (r < 0.03 || t > far) break;
    }
    r = clamp(r, 0.0, 1.0);
    return r * r * (3.0 - 2.0 * r);
}
// What the steel sees round it
vec3 around(vec3 d)
{
    vec3 c = mix(vec3(0.20, 0.10, 0.05), vec3(0.030, 0.035, 0.06), smoothstep(-0.3, 0.6, d.y));
    c += vec3(1.0, 0.62, 0.26) * (4.0 * smoothstep(0.90, 0.985, dot(d, normalize(vec3(-0.80, 0.42, 0.42)))) + 2.4 * smoothstep(0.94, 0.99, dot(d, normalize(vec3(0.86, 0.38, 0.22)))));
    float win = step(abs(d.x - 0.05), 0.16) * step(abs(d.z - 0.50), 0.20) * step(0.0, d.y) * step(0.018, abs(d.x - 0.05)) * step(0.018, abs(d.z - 0.50));
    return c + vec3(0.55, 0.72, 1.1) * 1.5 * win;
}
vec3 wood(vec2 p, vec3 a, vec3 b, float planks)
{
    float n = planks > 0.0 ? floor(p.y * planks) : 0.0;
    float g = cloudy(vec2(p.x * 0.55 + n * 7.3, p.y * 5.5 + n * 3.1) + 0.6 * value(p * 1.1 + n));
    float lines = 0.5 + 0.5 * sin((g * 9.0 + p.y * 3.0) * 6.2831);
    vec3 c = mix(a, b, g * 0.75 + 0.25 * lines) * (0.90 + 0.20 * value(vec2(p.x * 3.0, p.y * 70.0)));
    if (planks > 0.0)
    {
        c *= 0.82 + 0.36 * hash(vec2(n, 4.0));
        float e = abs(fract(p.y * planks) - 0.5);
        c *= 1.0 - 0.75 * smoothstep(0.478, 0.497, e);
    }
    return c;
}

void main()
{
    float t = u_view.y;
    vec2 s = (v_uv * 2.0 - 1.0) * vec2(u_view.x, -1.0);
    vec3 o = vec3(0.0, 8.4, -5.2);
    vec3 look = normalize(vec3(0.0, -8.4, 5.05));
    vec3 up = vec3(0.0, look.z, -look.y);
    vec3 d = normalize(look * 3.3 + vec3(1.0, 0.0, 0.0) * s.x + up * s.y);
    float dist = 6.6;
    float h = 1.0;
    for (int i = 0; i < 110; i++)
    {
        h = map(o + d * dist);
        if (h < 0.0012 || dist > 22.0) break;
        dist += h * 0.9;
    }
    vec3 p = o + d * dist;
    map(p);
    float m = g_mat;
    vec3 n = normal(p);
    vec3 w = into(p);
    vec3 b = vec3(0.3);
    vec3 own = vec3(0.0);
    float shine = 0.15;
    float gloss = 40.0;
    vec3 steel = vec3(0.0);
    vec2 g = vec2(w.x + 3.5, 2.5 - w.z);
    if (m < 1.5) { b = wood(abs(w.x) > 3.52 ? w.zx + 9.0 : w.xz, vec3(0.20, 0.085, 0.040), vec3(0.42, 0.20, 0.090), 0.0); shine = 0.5; }
    else if (m < 2.5)
    {
        b = wood(w.xz * 0.9 + 3.0, vec3(0.58, 0.33, 0.14), vec3(0.86, 0.57, 0.27), 0.0);
        vec2 c = floor(g);
        vec2 e = abs(fract(g) - 0.5);
        b *= mod(c.x + c.y, 2.0) < 0.5 ? 1.0 : 0.66;
        b *= 1.0 - 0.45 * smoothstep(0.478, 0.49, max(e.x, e.y));
        float a = length(g - u_tilt.zw - 0.5);
        own = vec3(1.0, 0.66, 0.18) * smoothstep(0.36, 0.0, a) * (0.55 + 0.25 * sin(t * 3.0)) + vec3(1.0, 0.60, 0.16) * 0.20 * smoothstep(1.1, 0.3, a);
        own += vec3(1.0, 0.72, 0.28) * step(0.001, u_view.z) * exp(-u_view.z * 1.6) * smoothstep(0.5, 0.0, abs(a - u_view.z * 7.0)) * 1.3;
        shine = 0.35;
    }
    else if (m < 3.5) { b = wood(w.zx * 1.6 + w.y, vec3(0.30, 0.12, 0.055), vec3(0.52, 0.245, 0.105), 0.0); shine = 0.4; }
    else if (m < 4.5) { b = vec3(0.62, 0.42, 0.15); steel = vec3(0.95, 0.68, 0.30) * 0.55; shine = 1.2; }
    else if (m < 5.5)
    {
        b = vec3(0.10);
        steel = vec3(0.92, 0.94, 1.0) * 0.95;
        shine = 2.0;
        gloss = 160.0;
    }
    else if (m < 6.5) { b = vec3(0.05, 0.45, 0.60); own = vec3(0.10, 0.62, 0.85) * (0.45 + 0.9 * pow(1.0 - abs(dot(n, d)), 1.5)) + vec3(0.6, 0.95, 1.0) * pow(max(dot(n, normalize(vec3(-0.3, 0.8, -0.4))), 0.0), 12.0); shine = 2.0; }
    else if (m < 7.5) { b = vec3(0.75, 0.50, 0.14); steel = vec3(1.0, 0.75, 0.34) * 0.6; own = vec3(1.0, 0.62, 0.16) * 0.35; shine = 1.2; }
    else if (m < 8.5) { b = wood(p.xz * 0.55 + vec2(2.0, 0.37), vec3(0.085, 0.045, 0.030), vec3(0.20, 0.105, 0.060), 0.9); shine = 0.55; }
    else if (m < 9.5) { b = vec3(0.86, 0.76, 0.58); own = vec3(1.0, 0.48, 0.14) * 0.62 * smoothstep(-0.2, 0.75, p.y); shine = 0.2; }
    else
    {
        b = vec3(0.60, 0.40, 0.15);
        steel = vec3(0.95, 0.68, 0.30) * 0.5;
        shine = 1.0;
        vec2 q = p.xz - vec2(5.05, -2.35);
        if (length(q) < 0.54 && n.y > 0.9)
        {
            // the face of the compass: its needle follows the tray
            float a = 0.9 + 3.0 * u_tilt.x + 0.05 * sin(t * 2.3);
            q = mat2(cos(a), -sin(a), sin(a), cos(a)) * q;
            steel = vec3(0.05);
            b = vec3(0.80, 0.72, 0.55) * (0.8 + 0.3 * value(q * 9.0));
            float an = atan(q.x, q.y) / 6.2831 * 16.0;
            b = mix(b, vec3(0.12, 0.07, 0.05), step(0.42, length(q)) * step(abs(fract(an + 0.5) - 0.5), 0.07));
            float k = abs(q.x) + abs(q.y) * 0.16;
            b = mix(b, q.y > 0.0 ? vec3(0.72, 0.06, 0.04) : vec3(0.08, 0.10, 0.16), smoothstep(0.066, 0.056, k));
        }
    }
    b *= b;
    b *= 1.9;
    float ao = clamp(0.30 + 2.6 * map(p + n * 0.20) + 1.0 * map(p + n * 0.06) * 3.0, 0.0, 1.0);
    vec3 light = vec3(0.055, 0.060, 0.095) * (0.6 + 0.4 * n.y) * ao * 2.2;
    vec3 spec = vec3(0.0);
    for (int i = 0; i < 2; i++)
    {
        float k = float(i);
        float flick = 1.0 + 0.05 * sin(t * 11.0 + k * 2.0) + 0.04 * sin(t * 17.3 + k);
        vec3 at = candle(k) + vec3(0.02 * sin(t * 7.0 + k), (i == 0 ? 1.24 : 0.84) + 1.05, 0.0);
        vec3 l = at - p;
        float r = length(l);
        l /= r;
        float ms = max(dot(n, l), 0.0);
        if (ms > 0.0) ms *= shade(p + n * 0.012, l, r - 0.5, 9.0);
        vec3 c = vec3(1.0, 0.53, 0.20) * (i == 0 ? 30.0 : 20.0) * flick / (2.0 + r * r);
        light += c * ms;
        spec += c * ms * pow(max(dot(n, normalize(l - d)), 0.0), gloss);
    }
    // the moon through a window, cool, from above
    vec3 moon = normalize(vec3(0.20, 0.86, 0.46));
    float ms = max(dot(n, moon), 0.0);
    if (ms > 0.0) ms *= shade(p + n * 0.012, moon, 7.0, 14.0);
    vec2 z = (p - moon * (p.y / moon.y)).xz;
    vec2 pane = abs(vec2(z.x + 0.3 - z.y * 0.10, z.y - 0.1));
    float win = smoothstep(4.6, 3.7, pane.x) * smoothstep(3.3, 2.5, pane.y) * smoothstep(0.10, 0.34, pane.x) * (1.0 - 0.9 * smoothstep(0.28, 0.06, abs(pane.y - 0.0)));
    light += vec3(0.52, 0.64, 1.0) * 0.85 * ms * win;
    spec += vec3(0.42, 0.60, 1.0) * ms * win * pow(max(dot(n, normalize(moon - d)), 0.0), gloss);
    // the gems and the goal shine on the wood near them
    if (m < 5.5 && max(abs(w.x) - 3.7, abs(w.z) - 2.7) < 0.0)
    {
        for (int i = -1; i <= 1; i++) for (int j = -1; j <= 1; j++)
        {
            vec2 c = floor(g) + vec2(float(i), float(j));
            if (room(c).b > 0.5)
            {
                vec3 l = vec3(c.x - 3.0, 0.34, 2.0 - c.y) - w;
                own += vec3(0.02, 0.32, 0.46) * 0.13 * (0.4 + 0.6 * max(dot(n, normalize(l)), 0.0)) / (0.16 + dot(l, l) * 2.2);
            }
        }
        vec3 l = vec3(u_tilt.z - 3.0, 0.25, 2.0 - u_tilt.w) - w;
        light += vec3(1.0, 0.56, 0.14) * (0.38 + 2.5 * step(0.001, u_view.z) * exp(-u_view.z * 2.0)) / (0.2 + dot(l, l) * 1.6);
    }
    vec3 c = b * light + spec * shine * 0.9;
    if (steel.x > 0.0)
    {
        vec3 r = reflect(d, n);
        vec3 seen = around(r);
        if (m > 4.5 && m < 5.5)
        {
            // the ball mirrors the tray under it
            if (r.y < 0.15)
            {
                float k = (w.y + 0.02) / max(0.08, -r.y);
                vec2 f = g + vec2(r.x, -r.z) * min(k, 3.0);
                vec3 under = vec3(0.34, 0.20, 0.09) * (mod(floor(f.x) + floor(f.y), 2.0) < 0.5 ? 1.0 : 0.6);
                seen = mix(seen, under * 1.3, smoothstep(0.15, -0.12, r.y));
            }
            // fine scratches show that it rolls
            vec3 q = w - vec3(u_ball.x - 3.0, 0.27, 2.0 - u_ball.y);
            float a = -u_ball.z;
            q.xy = mat2(cos(a), -sin(a), sin(a), cos(a)) * q.xy;
            a = -u_ball.w;
            q.zy = mat2(cos(a), -sin(a), sin(a), cos(a)) * q.zy;
            seen *= 0.90 + 0.10 * value(q.xy * vec2(9.0, 60.0)) - 0.42 * smoothstep(0.012, 0.0, abs(q.y)) - 0.25 * smoothstep(0.008, 0.0, abs(q.x));
        }
        c += seen * steel * (0.55 + 0.45 * pow(1.0 - max(dot(n, -d), 0.0), 3.0)) * (0.5 + 0.5 * ao);
    }
    c = sqrt(max(c, 0.0)) + own * (m > 5.5 && m < 6.5 ? 0.9 : 0.75);
    // the flames, and their glow in the air
    for (int i = 0; i < 2; i++)
    {
        float k = float(i);
        vec3 at = candle(k) + vec3(0.0, (i == 0 ? 1.24 : 0.84) + 0.30, 0.0);
        float q = dot(at - o, d);
        vec3 f = o + d * q - at;
        vec2 e = vec2(f.x + 0.03 * sin(t * 9.0 + k * 3.0) * (0.3 + dot(f, up)), dot(f, up));
        e.y += 0.04;
        float fl = length(vec2(e.x * (1.0 + 1.2 * clamp(e.y * 2.0 + 0.3, 0.0, 1.6)), e.y * 0.50)) ;
        if (q < dist + 0.4) c += vec3(1.0, 0.72, 0.30) * smoothstep(0.105, 0.05, fl) * 1.4 + vec3(1.0, 0.5, 0.15) * 0.05 / (0.03 + dot(f, f));
        c += vec3(1.0, 0.45, 0.14) * 0.10 * exp(-length(f) * 0.9);
    }
    // dust in the light
    vec2 z2 = s * 6.0 + vec2(t * 0.06, t * 0.10);
    vec2 zi = floor(z2);
    vec2 zf = fract(z2) - 0.5 - 0.6 * (vec2(hash(zi), hash(zi + 9.0)) - 0.5);
    c += vec3(1.0, 0.75, 0.45) * step(0.80, hash(zi + 3.0)) * smoothstep(0.035, 0.0, length(zf)) * 0.30 * (0.5 + 0.5 * sin(t * 1.3 + 40.0 * hash(zi)));
    c = c / (1.0 + max(max(c.r, max(c.g, c.b)) - 0.75, 0.0) * 0.5);
    vec2 v = v_uv - 0.5;
    c *= 1.0 - 0.95 * dot(v, v);
    c += (hash(v_uv * 917.0 + fract(t)) - 0.5) / 130.0;
    gl_FragColor = vec4(clamp(c, 0.0, 1.0), 1.0);
}
