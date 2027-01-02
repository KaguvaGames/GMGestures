// A wall of bricks in a wet street. The texture holds the distance to the tubes, u_light the light they throw
precision highp float;
varying vec2 v_uv;
uniform sampler2D u_light;
uniform float u_time;
uniform vec4 u_slot[6];     // the letters: middle, half width, how bright, how far it is made
uniform vec4 u_tint[6];

#define STREET 556.0

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float value(vec2 p)
{
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float cloudy(vec2 p) { return value(p) * 0.5 + value(p * 2.1 + 3.1) * 0.27 + value(p * 4.3 + 7.7) * 0.15 + value(p * 8.7 + 1.3) * 0.08; }

float g_brick;
// How far the wall stands out at p
float relief(vec2 p)
{
    p.y += 1.6 * value(p * 0.02);
    float row = floor(p.y / 29.0);
    vec2 q = vec2(p.x / 74.0 + 0.5 * mod(row, 2.0) + 0.05 * hash(vec2(row, 2.0)), p.y / 29.0);
    vec2 k = floor(q);
    g_brick = hash(k);
    vec2 f = (abs(fract(q) - 0.5)) * vec2(74.0, 29.0);
    float e = length(max(f - vec2(32.5, 10.5), 0.0));
    float h = smoothstep(3.6, 0.4, e + 1.5 * (value(p * 0.13) - 0.5));
    return h * (3.2 + 1.6 * g_brick) + 1.3 * value(p * 0.30) + 0.9 * value(p * 0.75);
}

vec3 wall(vec2 p, float fine)
{
    vec2 uv = p / vec2(1280.0, 720.0);
    float h = relief(p);
    float id = g_brick;
    vec2 n = vec2(h - relief(p + vec2(1.3, 0.0)), h - relief(p + vec2(0.0, 1.3)));
    float hx = h;
    vec3 clay = mix(vec3(0.34, 0.135, 0.100), vec3(0.52, 0.25, 0.165), id);
    clay = mix(clay, vec3(0.20, 0.13, 0.14), step(0.84, fract(id * 17.0)));
    vec3 b = mix(vec3(0.24, 0.225, 0.22), clay, smoothstep(1.4, 3.2, hx)) * (0.55 + 0.75 * cloudy(p * 0.045));
    b *= 0.72 + 0.4 * smoothstep(0.30, 0.60, cloudy(p * 0.006 + 2.0));
    vec3 l = texture2D(u_light, uv).rgb;
    vec2 e = vec2(6.0, 6.0) / vec2(1280.0, 720.0);
    float gx = dot(texture2D(u_light, uv + vec2(e.x, 0.0)).rgb - texture2D(u_light, uv - vec2(e.x, 0.0)).rgb, vec3(1.0));
    float gy = dot(texture2D(u_light, uv + vec2(0.0, e.y)).rgb - texture2D(u_light, uv - vec2(0.0, e.y)).rgb, vec3(1.0));
    vec2 to = vec2(gx, gy);
    to /= 0.020 + length(to);
    float side = clamp(1.0 - dot(n, to) * 0.42, 0.15, 2.4);
    // a lamp far up on the left, cold
    float cold = exp(-length((p - vec2(-60.0, -80.0)) / vec2(620.0, 420.0)));
    vec3 c = b * (vec3(0.060, 0.070, 0.125) + vec3(0.22, 0.27, 0.42) * cold * clamp(1.0 + (n.x + n.y) * 0.35, 0.2, 2.2));
    c += b * l * side * 2.5 + l * 0.05;
    // wet streaks
    c += l * 0.10 * smoothstep(0.62, 0.85, value(vec2(p.x * 0.10, p.y * 0.006))) * smoothstep(0.0, 300.0, p.y);

    // the tubes
    float v = texture2D(gm_BaseTexture, uv).r;
    float s = texture2D(gm_BaseTexture, (p - vec2(7.0, 10.0)) / vec2(1280.0, 720.0)).r;
    for (int i = 0; i < 6; i++)
    {
        if (abs(p.x - u_slot[i].x) > u_slot[i].y + 16.0 || u_slot[i].w <= 0.0) continue;
        float on = u_slot[i].z;
        vec3 t = u_tint[i].rgb;
        float made = u_slot[i].w;
        float d = (1.0 - v) * 40.0;
        c *= 1.0 - 0.55 * made * smoothstep(0.72, 0.95, s) * (1.0 - min(on, 1.0) * 0.75);
        float r = d / 7.2;
        float glass = smoothstep(1.08, 0.96, r) * made;
        vec3 off = vec3(0.16, 0.17, 0.20) * (0.5 + 0.7 * (1.0 - r)) + 0.35 * smoothstep(0.22, 0.0, abs(r - 0.45)) + b * 0.25;
        vec3 hot = mix(t * 1.35, vec3(1.0), smoothstep(0.95, 0.30, r));
        c = mix(c, mix(off, hot, min(on, 1.0)), glass);
        c += t * on * (pow(v, 5.0) * 1.0 + pow(v, 2.0) * 0.20) * (1.0 - glass) * made;
    }
    return c;
}

void main()
{
    vec2 p = v_uv * vec2(1280.0, 720.0);
    vec3 c;
    if (p.y < STREET - 16.0) c = wall(p, 1.0);
    else
    {
        // the edge of the pavement, then the wet street that mirrors the wall
        float deep = max(p.y - STREET, 0.0);
        float z = 1.0 / (0.30 + deep * 0.0125);
        vec2 g = vec2((p.x - 640.0) * z * 0.012, z * 5.0);
        float rough = cloudy(g * vec2(2.6, 5.0));
        float pool = smoothstep(0.43, 0.56, cloudy(g * vec2(0.42, 0.9) + 5.0));
        // drops that fall in the pools
        float drop = 0.0;
        for (int i = 0; i < 3; i++)
        {
            float k = float(i);
            vec2 cell = vec2(g.x * 1.1 + k * 3.7, g.y * 0.8 + k * 1.9);
            vec2 id = floor(cell);
            float w = fract(u_time * (0.55 + 0.2 * hash(id + k)) + hash(id));
            vec2 f = fract(cell) - 0.5 - 0.4 * (vec2(hash(id + 3.0), hash(id + 5.0)) - 0.5);
            drop += sin(clamp((length(f) - w * 0.45) * 46.0, -3.1416, 3.1416)) * (1.0 - w) * smoothstep(0.5, 0.2, length(f));
        }
        vec2 q = vec2(p.x, STREET - 16.0 - deep * 2.35);
        float bump = (rough - 0.5) * mix(40.0, 4.0, pool) + drop * 5.0 * pool;
        vec3 m = vec3(0.0);
        for (int i = -3; i <= 3; i++)
        {
            float k = float(i);
            vec2 a = q + vec2(bump * 0.5 + k * mix(5.0, 0.6, pool), bump + k * mix(20.0, 3.0, pool) + k * bump * 0.25);
            vec2 uv = a / vec2(1280.0, 720.0);
            vec3 l = texture2D(u_light, uv).rgb;
            float v = texture2D(gm_BaseTexture, uv).r;
            vec3 t = vec3(0.0);
            for (int j = 0; j < 6; j++) if (abs(a.x - u_slot[j].x) < u_slot[j].y + 16.0) t = u_tint[j].rgb * min(u_slot[j].z, 1.2) * u_slot[j].w;
            m += l * 0.42 + t * (pow(v, 5.0) * 0.5 + smoothstep(0.80, 0.90, v) * 1.0) + vec3(smoothstep(0.90, 0.97, v)) * 0.5 * dot(t, vec3(0.33));
        }
        m /= 7.0;
        vec3 stone = vec3(0.075, 0.080, 0.100) * (0.5 + rough);
        vec3 l = texture2D(u_light, vec2(v_uv.x, 0.72)).rgb;
        c = stone * (0.55 + l * 2.6) + m * mix(0.95, 1.5, pool);
        c *= 1.0 - 0.25 * smoothstep(40.0, 170.0, deep);
        if (p.y < STREET)
        {
            // the foot of the wall
            float h = (p.y - STREET + 16.0) / 16.0;
            c = vec3(0.10, 0.10, 0.115) * (0.7 + 0.5 * value(p * vec2(0.05, 0.4))) * (0.5 + l * 3.0) * (h < 0.25 ? 1.7 : 0.8 - 0.4 * h);
        }
        c *= 1.0 - 0.6 * smoothstep(7.0, 0.0, abs(p.y - STREET - 1.0));
    }
    // fine rain that the light catches
    for (int i = 0; i < 2; i++)
    {
        float k = float(i) + 1.0;
        vec2 r = vec2(p.x + p.y * 0.10, p.y) * vec2(0.085, 0.0042) * (0.7 + 0.35 * k);
        r.y -= u_time * (3.0 + k);
        float id = hash(vec2(floor(r.x), k));
        r.y += id * 7.0;
        float line = smoothstep(0.10, 0.0, abs(fract(r.x) - 0.5)) * smoothstep(0.86, 1.0, fract(r.y)) * step(0.45, hash(vec2(floor(r.x), floor(r.y) + k)));
        c += line * (texture2D(u_light, v_uv).rgb * 0.55 + vec3(0.030, 0.036, 0.055));
    }
    c = c / (1.0 + max(max(c.r, max(c.g, c.b)) - 0.80, 0.0) * 0.45);
    vec2 w = v_uv - 0.5;
    c *= 1.0 - 0.75 * dot(w, w);
    c += (hash(v_uv * 917.0 + fract(u_time)) - 0.5) / 130.0;
    gl_FragColor = vec4(clamp(c, 0.0, 1.0), 1.0);
}
