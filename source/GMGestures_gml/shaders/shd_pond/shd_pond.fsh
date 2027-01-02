// A garden pond from above: pebbles, light that moves on them, water lilies, and koi that were drawings a moment ago
precision highp float;
varying vec2 v_uv;
uniform float u_time;
uniform vec4 u_koi[7];      // place, direction, length
uniform vec4 u_koi2[7];     // the beat of the tail, how it bends, colours, a number
uniform vec4 u_ring[8];     // place, seconds, power

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float value(vec2 p)
{
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float cloudy(vec2 p) { return value(p) * 0.5 + value(p * 2.1 + 3.1) * 0.27 + value(p * 4.3 + 7.7) * 0.15 + value(p * 8.7 + 1.3) * 0.08; }
mat2 turn(float a)
{
    float c = cos(a);
    float s = sin(a);
    return mat2(c, -s, s, c);
}
// Light that the waves gather on the ground
float caustic(vec2 p)
{
    float t = u_time * 0.55;
    p -= 250.0;
    vec2 i = p;
    float c = 0.0;
    for (int n = 0; n < 4; n++)
    {
        float k = t * (1.0 - 2.7 / float(n + 1));
        i = p + vec2(cos(k - i.x) + sin(k + i.y), sin(k - i.y) + cos(k + i.x));
        c += 1.0 / length(vec2(p.x / (sin(i.x + k) / 0.005), p.y / (cos(i.y + k) / 0.005)));
    }
    c = 1.17 - pow(c / 4.0, 1.4);
    return pow(abs(c), 8.0);
}
// Pebbles: nearest of scattered stones. xyz: height, its number, how near its edge
vec3 pebbles(vec2 p)
{
    vec2 k = floor(p);
    vec2 f = fract(p);
    float a = 9.0;
    float b = 9.0;
    float id = 0.0;
    for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++)
    {
        vec2 g = vec2(float(i), float(j));
        vec2 h = vec2(hash(k + g), hash(k + g + 31.0));
        vec2 r = g + 0.15 + 0.7 * h - f;
        r = turn(h.x * 6.0) * r * vec2(1.0, 1.0 + 0.5 * h.y);
        float d = dot(r, r);
        if (d < a) { b = a; a = d; id = h.x + h.y * 7.0; }
        else if (d < b) b = d;
    }
    return vec3(sqrt(max(0.0, 1.0 - a * 1.7)), id, sqrt(b) - sqrt(a));
}

// A koi: q is the place in its own space, nose at x = 0.5, tail at -0.5. Gives body, fins
vec2 koi(vec2 q, vec4 more, out vec2 skin)
{
    float u = clamp(0.5 - q.x, 0.0, 1.05);               // 0 nose, 1 tail
    float sway = sin(u * 4.6 - more.x) * 0.050 * (0.16 + u * u * 1.5) + more.y * 0.16 * (u - 0.35) * (u - 0.35);
    q.y -= sway;
    float half1 = 0.108 * pow(max(sin(3.1416 * pow(clamp(u / 0.86, 0.0, 1.0), 0.56)), 0.0), 0.72) + 0.016 * step(u, 0.9) * smoothstep(0.0, 0.1, u);
    skin = vec2(u, q.y / max(half1, 0.01));
    float body = abs(q.y) - half1;
    body = max(body, max(-q.x - 0.36, q.x - 0.5));
    // the tail opens like a fan, in two lobes
    float w = (u - 0.78) / 0.27;
    float fan = 0.016 + 0.110 * smoothstep(0.0, 1.0, w) * (1.0 + 0.16 * sin(more.x * 1.0));
    float end = 1.035 - 0.085 * (1.0 - smoothstep(0.0, 0.085, abs(q.y)));
    float fins = max(abs(q.y) - fan, max(0.78 - u, u - end));
    // two pairs of fins at the sides
    vec2 s = vec2(q.x - 0.185, abs(q.y) - 0.075);
    s = turn(0.72 + 0.22 * sin(more.x * 0.9 + (q.y > 0.0 ? 1.4 : 0.0))) * s;
    s -= vec2(-0.085, 0.0);
    fins = min(fins, (length(s * vec2(1.0, 2.1 - 5.0 * s.x)) - 0.088) * 0.6);
    s = vec2(q.x + 0.12, abs(q.y) - 0.055);
    s = turn(0.55 + 0.15 * sin(more.x * 0.9)) * s;
    s -= vec2(-0.050, 0.0);
    fins = min(fins, (length(s * vec2(1.0, 2.6)) - 0.052) * 0.6);
    return vec2(body, fins);
}

// Lily leaves: round with a notch. xyz: distance, its number, angle
vec3 leaf(vec2 p, vec2 at, float r, float a)
{
    vec2 q = turn(a) * (p - at);
    float an = atan(q.y, q.x);
    float d = length(q) - r * (1.0 + 0.020 * sin(an * 9.0) + 0.02 * sin(an * 5.0 + a));
    float notch = abs(q.y) - max(q.x, 0.0) * 0.16;
    return vec3(q.x > 0.0 ? max(d, -notch) : d, a, an);
}
vec4 pad(float k)
{
    if (k < 0.5) return vec4(96.0, 110.0, 104.0, 0.6);
    if (k < 1.5) return vec4(232.0, 44.0, 62.0, 2.4);
    if (k < 2.5) return vec4(1188.0, 606.0, 118.0, 3.9);
    if (k < 3.5) return vec4(1052.0, 690.0, 70.0, 1.2);
    if (k < 4.5) return vec4(1216.0, 448.0, 52.0, 5.1);
    if (k < 5.5) return vec4(40.0, 268.0, 56.0, 4.4);
    return vec4(1176.0, 52.0, 74.0, 2.9);
}

void main()
{
    vec2 p = v_uv * vec2(1280.0, 720.0);
    // the waves: slow ones, and rings from the finger
    vec2 tilt = vec2(value(p * 0.010 + u_time * 0.22) - value(p * 0.010 + vec2(0.35, 0.0) + u_time * 0.22), value(p * 0.010 + 7.0 - u_time * 0.18) - value(p * 0.010 + vec2(7.0, 7.35) - u_time * 0.18)) * 1.2;
    float crest = 0.0;
    for (int i = 0; i < 8; i++)
    {
        vec4 r = u_ring[i];
        if (r.w <= 0.0) continue;
        vec2 d = p - r.xy;
        float l = length(d) + 0.01;
        float front = l - r.z * 150.0;
        float w = exp(-front * front / 900.0) * exp(-r.z * 1.5) * r.w;
        tilt += d / l * cos(front * 0.17) * w * 1.1;
        crest += sin(front * 0.17) * w;
    }
    vec2 q = p + tilt * 9.0;

    // the ground
    vec3 a = pebbles(q / 46.0);
    vec3 b = pebbles(q / 21.0 + 40.0);
    float n = cloudy(q * 0.012);
    vec3 stone = mix(vec3(0.20, 0.27, 0.27), vec3(0.50, 0.49, 0.42), fract(a.y * 5.3));
    stone = mix(stone, vec3(0.44, 0.28, 0.22), step(0.86, fract(a.y * 9.1)));
    stone *= (0.35 + 0.75 * a.x) * (0.8 + 0.4 * value(q * 0.25)) * smoothstep(0.0, 0.16, a.z);
    vec3 small = mix(vec3(0.16, 0.22, 0.22), vec3(0.36, 0.37, 0.33), fract(b.y * 3.7)) * (0.3 + 0.7 * b.x) * smoothstep(0.0, 0.2, b.z);
    vec3 c = mix(small, stone, smoothstep(0.42, 0.56, n + 0.1 * a.x));
    c = mix(c, vec3(0.06, 0.13, 0.09), 0.55 * smoothstep(0.52, 0.75, cloudy(q * 0.007 + 9.0)));
    float light = caustic(q * 0.0125 + 20.0) * 0.75 + caustic(q * 0.0205 + 3.0) * 0.35;
    vec2 mid = (p - vec2(600.0, 330.0)) / vec2(760.0, 470.0);
    float depth = smoothstep(0.25, 1.25, length(mid));
    c *= mix(vec3(0.44, 0.80, 0.80), vec3(0.10, 0.30, 0.38), depth * 0.85) * 1.25;

    // shadows of the koi and of the leaves on the ground
    float dark = 1.0;
    vec2 skin;
    for (int i = 0; i < 7; i++)
    {
        vec4 k = u_koi[i];
        if (k.w < 4.0) continue;
        vec2 z = p + tilt * 6.0 - k.xy - vec2(26.0, 38.0);
        if (dot(z, z) > k.w * k.w * 0.5) continue;
        z = turn(-k.z) * vec2(z.x, -z.y) / k.w;
        vec2 d = koi(z, u_koi2[i], skin);
        dark *= 1.0 - 0.62 * smoothstep(0.035, -0.030, min(d.x, d.y + 0.015));
    }
    for (int i = 0; i < 7; i++)
    {
        vec4 k = pad(float(i));
        float d = leaf(p + tilt * 5.0 - vec2(34.0, 48.0), k.xy + 3.0 * vec2(sin(u_time * 0.5 + k.w), cos(u_time * 0.4 + k.w)), k.z, k.w + 0.05 * sin(u_time * 0.3 + k.w)).x;
        dark *= 1.0 - 0.66 * smoothstep(14.0, -12.0, d);
    }
    c *= 0.28 + 0.72 * dark;
    c += vec3(0.50, 0.92, 0.80) * min(light, 1.6) * 0.34 * dark * (1.0 - 0.6 * depth);

    // the koi
    for (int i = 0; i < 7; i++)
    {
        vec4 k = u_koi[i];
        if (k.w < 4.0) continue;
        vec2 z = p + tilt * 3.0 - k.xy;
        if (dot(z, z) > k.w * k.w * 0.5) continue;
        z = turn(-k.z) * vec2(z.x, -z.y) / k.w;
        vec2 d = koi(z, u_koi2[i], skin);
        float e = 1.2 / k.w;
        float kind = u_koi2[i].z;
        float seed = u_koi2[i].w;
        vec3 main1 = vec3(0.97, 0.94, 0.88);
        vec3 spot = vec3(0.93, 0.20, 0.06);
        vec3 ink = spot;
        float much = 0.50;
        if (kind > 0.5 && kind < 1.5) { main1 = vec3(1.0, 0.60, 0.13); spot = vec3(1.0, 0.78, 0.34); ink = vec3(0.92, 0.36, 0.05); much = 0.52; }
        else if (kind > 1.5 && kind < 2.5) { ink = vec3(0.07, 0.07, 0.10); much = 0.47; }
        else if (kind > 2.5 && kind < 3.5) { main1 = vec3(0.13, 0.14, 0.19); spot = vec3(0.95, 0.30, 0.07); ink = vec3(0.90, 0.86, 0.80); much = 0.50; }
        else if (kind > 3.5) { main1 = vec3(0.98, 0.84, 0.44); spot = vec3(1.0, 0.95, 0.80); ink = spot; much = 0.58; }
        vec2 s = skin;
        vec3 col = main1;
        float m = cloudy(vec2(s.x * 5.5 + seed, s.y * 0.85 + seed * 3.0));
        col = mix(col, spot, smoothstep(much - 0.02, much + 0.02, m));
        m = cloudy(vec2(s.x * 8.0 + seed * 5.0, s.y * 1.4 - seed));
        col = mix(col, ink, smoothstep(0.60, 0.63, m));
        // scales, the line of the back, the head
        vec2 g = vec2(s.x * 44.0, s.y * 5.0);
        g.y += 0.5 * mod(floor(g.x), 2.0);
        vec2 f = fract(g) - vec2(0.0, 0.5);
        float scale = smoothstep(0.62, 0.40, length(f * vec2(0.8, 1.0)));
        col *= mix(1.0, 0.84 + 0.22 * scale, smoothstep(0.20, 0.30, s.x) * smoothstep(0.90, 0.75, s.x));
        float round1 = sqrt(max(0.0, 1.0 - s.y * s.y));
        vec3 no = normalize(vec3(0.0, s.y * 0.95, round1 + 0.15));
        vec2 sd = turn(k.z) * vec2(0.0, no.y);
        float lit = 0.50 + 0.62 * round1 + 0.38 * dot(vec2(sd.x, -sd.y), vec2(-0.55, -0.75));
        col *= lit;
        col *= 1.0 - 0.30 * smoothstep(0.10, 0.0, abs(s.y)) * smoothstep(0.24, 0.34, s.x) * smoothstep(0.74, 0.60, s.x);
        col += vec3(0.9, 1.0, 1.0) * 0.38 * pow(max(0.0, lit - 0.70), 3.0) * 2.0;
        col += vec3(0.5, 0.9, 0.8) * light * 0.16;
        vec2 eye = vec2(s.x - 0.085, abs(s.y) - 0.80);
        col = mix(col, vec3(0.02), smoothstep(0.021, 0.014, length(eye * vec2(1.0, 0.055 / 0.5))) * step(0.0, 1.0));
        // fins let the light through
        float rays = 0.72 + 0.28 * sin(atan(z.y, z.x + 0.30) * 90.0);
        vec3 fin = mix(main1, spot, 0.35) * 0.92;
        if (kind > 2.5 && kind < 3.5) fin = vec3(0.34, 0.34, 0.42);
        c = mix(c, fin * (0.60 + 0.45 * rays), smoothstep(e, -e, d.y) * (0.58 + 0.20 * rays));
        c *= 1.0 - 0.30 * smoothstep(0.018, 0.0, d.x) * smoothstep(-e, e, d.x);
        c = mix(c, col, smoothstep(e, -e, d.x));
    }
    // water over them
    c = mix(c, vec3(0.03, 0.17, 0.20), 0.10 + 0.20 * depth);

    // leaves and flowers on the water
    for (int i = 0; i < 7; i++)
    {
        vec4 k = pad(float(i));
        vec2 at = k.xy + 3.0 * vec2(sin(u_time * 0.5 + k.w), cos(u_time * 0.4 + k.w)) + tilt * 2.0;
        vec3 d = leaf(p, at, k.z, k.w + 0.05 * sin(u_time * 0.3 + k.w));
        if (d.x > 4.0) continue;
        float r = length(p - at) / k.z;
        float vein = smoothstep(0.10, 0.02, abs(fract(d.z * 2.4) - 0.5) * r);
        vec3 g = mix(vec3(0.10, 0.33, 0.12), vec3(0.28, 0.54, 0.18), cloudy(p * 0.02 + k.w)) * (0.72 + 0.40 * r);
        g = mix(g, vec3(0.42, 0.64, 0.28), vein * 0.40 * smoothstep(0.05, 0.3, r));
        g = mix(g, vec3(0.46, 0.20, 0.16), smoothstep(-5.0, -1.0, d.x) * 0.55);
        g *= 0.95 + 0.28 * dot(normalize(p - at + 0.01), vec2(-0.5, -0.75)) * smoothstep(0.7, 1.0, r);
        g += vec3(0.8, 1.0, 0.9) * 0.10 * smoothstep(0.55, 0.8, value(p * 0.02 + 30.0));
        c *= 1.0 - 0.4 * smoothstep(4.0, 0.0, d.x);
        c = mix(c, g, smoothstep(0.8, -0.8, d.x));
    }
    for (int i = 0; i < 2; i++)
    {
        vec2 at = i == 0 ? vec2(150.0, 150.0) : vec2(1122.0, 560.0);
        at += 3.0 * vec2(sin(u_time * 0.5 + 0.6), cos(u_time * 0.4 + 0.6));
        vec3 tone = i == 0 ? vec3(1.0, 0.60, 0.74) : vec3(1.0, 0.93, 0.90);
        vec2 z = p - at;
        float r0 = length(z);
        if (r0 > 62.0) continue;
        c *= 1.0 - 0.35 * smoothstep(50.0, 20.0, length(z - vec2(8.0, 12.0)));
        for (int j = 0; j < 3; j++)
        {
            float w = float(j);
            float an = atan(z.y, z.x) + w * 0.38 + 0.3;
            float cell = 6.2831 / 9.0;
            float aa = mod(an, cell) - cell * 0.5;
            float big = 48.0 - 13.0 * w;
            vec2 u = vec2(cos(aa), sin(aa)) * r0 / big;
            float petal = abs(u.y) - 0.24 * sqrt(max(0.0, 1.0 - (2.0 * u.x - 1.05) * (2.0 * u.x - 1.05)));
            vec3 pc = tone * (0.62 + 0.42 * u.x + 0.12 * w) * (1.0 - 0.25 * smoothstep(0.02, 0.0, abs(u.y)));
            pc = mix(pc, vec3(1.0), 0.25 * smoothstep(0.6, 1.0, u.x));
            c = mix(c * (1.0 - 0.28 * smoothstep(0.05, 0.0, petal)), pc, smoothstep(0.02, -0.02, petal));
        }
        c = mix(c, vec3(1.0, 0.78, 0.20) * (0.8 + 0.3 * value(z * 0.9)), smoothstep(9.5, 7.5, r0));
    }
    // the sky and the evening sun on the waves
    vec3 no = normalize(vec3(tilt * 1.1, 1.0));
    float gl = pow(max(dot(no, normalize(vec3(-0.34, -0.42, 1.0))), 0.0), 60.0);
    c += vec3(1.0, 0.86, 0.62) * gl * 0.20 + vec3(0.7, 0.95, 1.0) * max(crest, 0.0) * 0.26 - max(-crest, 0.0) * 0.10;
    c += vec3(1.0, 0.80, 0.50) * 0.12 * smoothstep(900.0, 0.0, length(p - vec2(-60.0, -80.0)));
    vec2 v = v_uv - 0.5;
    c *= 1.06 - 0.85 * dot(v, v);
    c = c / (1.0 + max(max(c.r, max(c.g, c.b)) - 0.85, 0.0) * 0.5);
    c += (hash(v_uv * 917.0 + fract(u_time)) - 0.5) / 130.0;
    gl_FragColor = vec4(clamp(c, 0.0, 1.0), 1.0);
}
