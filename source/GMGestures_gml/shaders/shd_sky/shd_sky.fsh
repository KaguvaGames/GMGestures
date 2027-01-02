// A town by the water at night, lit by the fireworks. The texture holds the sparks
precision highp float;
varying vec2 v_uv;
uniform float u_time;
uniform vec4 u_flash[4];    // place, strength, size
uniform vec4 u_tint[4];

#define SHORE 512.0

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float value(vec2 p)
{
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float cloudy(vec2 p) { return value(p) * 0.5 + value(p * 2.1 + 3.1) * 0.27 + value(p * 4.3 + 7.7) * 0.15 + value(p * 8.7 + 1.3) * 0.08; }

// A row of houses: how high the roofs are at x, and lit windows
vec4 town(vec2 p, float wide, float low, float high, float seed, vec3 wall, float lit)
{
    float n = floor(p.x / wide);
    float f = fract(p.x / wide);
    float a = hash(vec2(n, seed));
    float b = hash(vec2(n, seed + 3.0));
    float h = low + (high - low) * a * a;
    float roof = b < 0.35 ? (0.5 - abs(f - 0.5)) * wide * 0.55 : (b < 0.5 && abs(f - 0.5) < 0.08 ? 16.0 : 0.0);
    float y = SHORE - p.y;
    float gap = step(0.04, f) * step(f, 0.97);
    if (y > (h + roof) * gap) return vec4(0.0);
    vec3 c = wall * (0.6 + 0.5 * hash(vec2(n, seed + 7.0))) * (0.75 + 0.35 * smoothstep(0.0, h, y));
    vec2 w = vec2(f * floor(wide / 9.0), y / 12.0);
    vec2 k = floor(w);
    w = fract(w);
    float on = step(1.0 - lit, hash(k + vec2(n * 13.0, seed))) * step(0.28, w.x) * step(w.x, 0.72) * step(0.25, w.y) * step(w.y, 0.75) * step(y, h - 7.0) * step(8.0, y);
    vec3 warm = mix(vec3(1.0, 0.62, 0.26), vec3(1.0, 0.86, 0.58), hash(k + n));
    c += warm * on * (0.75 + 0.35 * hash(k * 1.7 + n + floor(u_time * 0.15 + hash(k) * 9.0)));
    return vec4(c, 1.0);
}

vec3 flashes(vec2 p, float reach)
{
    vec3 c = vec3(0.0);
    for (int i = 0; i < 4; i++)
    {
        vec2 d = p - u_flash[i].xy;
        c += u_tint[i].rgb * u_flash[i].z * exp(-length(d) / reach);
    }
    return c;
}

vec3 sky(vec2 p)
{
    float up = clamp((SHORE - p.y) / SHORE, 0.0, 1.0);
    vec3 c = mix(vec3(0.17, 0.13, 0.30), vec3(0.016, 0.022, 0.075), pow(up, 0.62));
    c += vec3(0.28, 0.12, 0.14) * exp(-up * 9.0);
    vec2 g = p / 5.0;
    float s = hash(floor(g));
    c += vec3(0.8, 0.85, 1.0) * step(0.9925, s) * smoothstep(0.5, 0.1, length(fract(g) - 0.5)) * (0.35 + 0.4 * sin(u_time * (1.0 + 2.0 * fract(s * 91.0)) + s * 400.0)) * smoothstep(0.1, 0.5, up);
    float n = cloudy(p * vec2(0.0042, 0.0085) + vec2(u_time * 0.012, 0.0));
    float m = smoothstep(0.40, 0.80, n);
    c = mix(c, vec3(0.085, 0.075, 0.17), m * 0.55);
    // smoke and clouds take the colour of the light
    c += flashes(p, 230.0) * (0.14 + 0.75 * m);
    c += flashes(p, 560.0) * 0.12;
    // hills far away
    float h = 66.0 + 42.0 * sin(p.x * 0.0052 + 0.7) + 20.0 * sin(p.x * 0.0131 + 2.0) + 5.0 * value(vec2(p.x * 0.06, 1.0));
    c = mix(c, vec3(0.060, 0.055, 0.135) + flashes(p, 300.0) * 0.07, smoothstep(-1.0, 1.0, h - (SHORE - p.y)));
    return c;
}

vec3 world(vec2 p)
{
    vec3 c = sky(p);
    vec3 near = flashes(vec2(p.x, p.y - 60.0), 330.0);
    vec2 s = vec2(p.x, SHORE - (SHORE - p.y)) / 1.35 + vec2(0.0, SHORE - SHORE / 1.35);
    vec4 t = town(s + vec2(17.0, 0.0), 37.0, 34.0, 118.0, 1.0, vec3(0.075, 0.070, 0.150) + near * 0.16, 0.36);
    c = mix(c, t.rgb, t.a);
    t = town(s, 53.0, 20.0, 74.0, 5.0, vec3(0.042, 0.038, 0.088) + near * 0.12, 0.48);
    c = mix(c, t.rgb, t.a);
    // the bank with its lamps
    float y = SHORE - p.y;
    if (y < 9.0) c = vec3(0.030, 0.026, 0.055) + near * 0.05;
    vec2 l = vec2(mod(p.x, 80.0) - 40.0, y - 19.0);
    c += vec3(1.0, 0.66, 0.30) * (1.1 * smoothstep(2.6, 1.4, length(l)) + 0.9 / (5.0 + dot(l, l) * 0.16));
    if (abs(l.x) < 0.7 && y < 18.0 && y > 0.0) c = vec3(0.02);
    return c;
}

float capsule(vec2 p, vec2 a, vec2 b, float r)
{
    vec2 q = p - a;
    vec2 d = b - a;
    return length(q - d * clamp(dot(q, d) / dot(d, d), 0.0, 1.0)) - r;
}

// The boat in front with two people and a lantern: distance to the dark shape
float boat(vec2 p)
{
    float d = max(abs(p.x) - 104.0 + max(p.y, 0.0) * 0.9, max(-p.y - 9.0 * p.x * p.x / 10800.0 * 1.3, p.y - 27.0));
    d = min(d, capsule(p, vec2(-30.0, 0.0), vec2(-26.0, -34.0), 12.0));
    d = min(d, length(p - vec2(-25.0, -56.0)) - 10.5);
    d = min(d, capsule(p, vec2(-26.0, -36.0), vec2(-2.0, -56.0), 4.0));     // points at the sky
    d = min(d, capsule(p, vec2(-2.0, -56.0), vec2(14.0, -82.0), 3.4));
    d = min(d, capsule(p, vec2(28.0, 0.0), vec2(26.0, -20.0), 9.5));
    d = min(d, length(p - vec2(25.0, -38.0)) - 9.0);
    d = min(d, capsule(p, vec2(25.0, -46.0), vec2(30.0, -50.0), 3.0));
    d = min(d, capsule(p, vec2(82.0, 0.0), vec2(86.0, -44.0), 1.8));
    d = min(d, capsule(p, vec2(86.0, -44.0), vec2(98.0, -46.0), 1.6));
    return d;
}

void main()
{
    vec2 p = v_uv * vec2(1280.0, 720.0);
    vec3 c;
    if (p.y < SHORE)
    {
        c = world(p) + texture2D(gm_BaseTexture, v_uv).rgb;
    }
    else
    {
        float deep = p.y - SHORE;
        float far = 1.0 / (1.0 + deep * 0.028);
        vec2 w = vec2(p.x * 0.020 * (0.35 + far), deep * 0.34 * (0.25 + far) );
        float a = value(w + vec2(u_time * 0.5, -u_time * 0.9)) - 0.5;
        float b = value(w * 2.3 + vec2(-u_time * 0.7, -u_time * 1.3)) - 0.5;
        float wave = a + 0.5 * b;
        vec2 q = vec2(p.x + wave * (3.0 + deep * 0.15), SHORE - deep * 1.72 + wave * (5.0 + deep * 0.34));
        c = world(vec2(q.x, min(q.y, SHORE - 1.0))) * 0.62;
        vec3 s = vec3(0.0);
        for (int i = -4; i <= 4; i++)
        {
            float k = float(i);
            s += texture2D(gm_BaseTexture, vec2(q.x + k * wave * 5.0, q.y + k * (2.0 + deep * 0.050)) / vec2(1280.0, 720.0)).rgb * (1.0 - abs(k) * 0.16);
        }
        c += s * 0.40;
        c = c * vec3(0.70, 0.82, 1.0) + vec3(0.006, 0.014, 0.034);
        c += (flashes(vec2(p.x, 200.0), 380.0) * 0.10 + vec3(0.02, 0.02, 0.04)) * smoothstep(0.30, 0.62, wave);
    }
    // the boat and what it mirrors
    vec2 o = vec2(905.0, 634.0 + 2.2 * sin(u_time * 1.1));
    vec2 z = p - o;
    float r = -0.022 * sin(u_time * 0.9);
    z = vec2(z.x + r * z.y, z.y - r * z.x);
    vec3 lamp = vec3(1.0, 0.60, 0.22);
    vec2 l = z - vec2(98.0, -36.0);
    vec3 rim = flashes(p - vec2(0.0, 120.0), 420.0) + 0.03;
    vec2 m = vec2(z.x + 3.0 * sin(z.y * 0.5 - u_time * 3.0), 52.0 - z.y);
    if (z.y > 25.0) c *= 1.0 - 0.75 * smoothstep(2.0, -2.0, boat(m)) * smoothstep(90.0, 20.0, z.y);
    vec2 lm = vec2(l.x + 2.5 * sin(z.y * 0.6 - u_time * 4.0), 0.0);
    if (z.y > 24.0) c += lamp * 0.55 * exp(-abs(lm.x) * 0.22) * exp(-(z.y - 24.0) * 0.028) * (0.6 + 0.4 * sin(z.y * 0.8 - u_time * 5.0));
    float d = boat(z);
    float edge = smoothstep(-5.0, 0.0, d) * clamp(0.5 - 0.04 * z.y - (boat(z + vec2(0.0, -3.0)) - d) * 0.3, 0.0, 1.0);
    vec3 dark = vec3(0.016, 0.014, 0.030) + rim * edge * 0.42 + lamp * 0.50 * exp(-length(l) * 0.030) * (0.3 + 0.7 * smoothstep(-6.0, 0.0, d));
    if (z.y > 2.0) dark += lamp * 0.03 * step(0.6, fract(z.y * 0.11));
    c = mix(c, dark, smoothstep(0.7, -0.7, d));
    c += lamp * (1.5 * smoothstep(5.2, 3.0, length(l * vec2(1.0, 0.75))) + 2.6 / (9.0 + dot(l, l) * 0.09));

    c = c / (1.0 + max(max(c.r, max(c.g, c.b)) - 0.75, 0.0) * 0.5);
    vec2 v = v_uv - 0.5;
    c *= 1.0 - 0.55 * dot(v, v);
    c += (hash(v_uv * 917.0 + fract(u_time)) - 0.5) / 130.0;
    gl_FragColor = vec4(clamp(c, 0.0, 1.0), 1.0);
}
