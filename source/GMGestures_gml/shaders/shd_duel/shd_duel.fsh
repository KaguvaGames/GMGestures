// The duel: a wizard, a golem of stone, a ruin at night, and seven spells. All of it is distances: no models, no pictures
precision highp float;
varying vec2 v_uv;
uniform vec4 u_view;    // width / height, seconds, camera to the side, how hard the ground shakes
uniform vec4 u_foe;     // how near the golem has come, thrown back by a hit, arms up, fallen apart (each 0..1)
uniform vec4 u_spell;   // fire, lightning, shield, vortex: 0 off, else how far the spell is (0..1); the shield: how strong
uniform vec4 u_spell2;  // meteor, heal, wave, the golem's rock
uniform vec4 u_eye;     // the camera moved to the side, up and nearer, and how long its lens is
uniform vec4 u_staff;   // the colour at the tip of the staff, and how high it is held

float g_mat;
vec3 g_foe;             // where the golem stands
float g_part;           // how far its stones have flown

float hash1(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float value2(vec2 p)
{
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash1(i), hash1(i + vec2(1.0, 0.0)), f.x), mix(hash1(i + vec2(0.0, 1.0)), hash1(i + vec2(1.0, 1.0)), f.x), f.y);
}
float cloudy(vec2 p) { return value2(p) * 0.5 + value2(p * 2.1 + 3.1) * 0.27 + value2(p * 4.3 + 7.7) * 0.15 + value2(p * 8.7 + 1.3) * 0.08; }
mat2 turn(float a)
{
    float c = cos(a);
    float s = sin(a);
    return mat2(c, -s, s, c);
}
float smin(float a, float b, float k)
{
    float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
    return mix(b, a, h) - k * h * (1.0 - h);
}
float box(vec3 p, vec3 b, float r)
{
    vec3 q = abs(p) - b + r;
    return length(max(q, 0.0)) + min(max(q.x, max(q.y, q.z)), 0.0) - r;
}
float stick(vec3 p, vec3 a, vec3 b, float r1, float r2)
{
    vec3 pa = p - a;
    vec3 ba = b - a;
    float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
    return length(pa - ba * h) - mix(r1, r2, h);
}
void take(inout float d, float n, float m)
{
    if (n < d) { d = n; g_mat = m; }
}
vec3 staff_tip() { return vec3(-1.02, 2.42 + 0.42 * u_staff.w, 0.62 + 0.25 * u_staff.w); }

// 1 robe, 2 hat, 3 gold, 4 wood, 5 crystal, 6 hand, 7 beard
float wizard(vec3 p)
{
    p -= vec3(-1.75, 0.0, 0.15);
    float d = length(p - vec3(0.2, 1.3, 0.2)) - 1.9;
    if (d > 0.4) { g_mat = 1.0; return d; }
    d = 1e5;
    float t = u_view.y;
    // the robe: a cone with folds that the wind moves
    float a = atan(p.x, p.z);
    float low = clamp((1.55 - p.y) / 1.55, 0.0, 1.0);
    float fold = 0.045 * low * sin(a * 9.0 + 2.0 * sin(t * 1.3)) + 0.05 * low * low * sin(p.x * 3.0 + t * 2.1);
    float robe = max(length(p.xz) - 0.23 - 0.40 * low - fold, max(p.y - 1.62, -p.y)) * 0.75;
    robe = smin(robe, length((p - vec3(0.0, 1.48, 0.0)) / vec3(1.35, 0.8, 1.0)) - 0.27, 0.12);
    // the right arm holds the staff, the left one draws in the air
    vec3 tip = staff_tip() + vec3(1.75, 0.0, -0.15);
    vec3 grip = vec3(0.62, 1.42 + 0.32 * u_staff.w, 0.42 + 0.10 * u_staff.w);
    robe = smin(robe, stick(p, vec3(0.24, 1.50, 0.02), grip - vec3(0.10, 0.02, 0.06), 0.13, 0.17), 0.08);
    robe = smin(robe, stick(p, vec3(-0.24, 1.50, 0.02), vec3(-0.46, 1.10, 0.20), 0.13, 0.17), 0.08);
    take(d, robe, p.y < 0.13 || abs(p.y - 1.02) < 0.045 ? 3.0 : 1.0);
    take(d, length(p - grip) - 0.075, 6.0);
    vec3 dir = normalize(tip - grip);
    take(d, stick(p, grip - dir * 1.35, tip - dir * 0.16, 0.032, 0.040), 4.0);
    vec3 c = p - tip;
    take(d, (abs(c.x) + abs(c.y) * 0.62 + abs(c.z) - 0.115) * 0.55, 5.0);
    float ring = length(vec2(length(c.xy) - 0.17, c.z)) - 0.022;
    take(d, max(ring, c.y - 0.09), 4.0);
    // head, beard, hat with a bent point
    take(d, length(p - vec3(0.02, 1.80, 0.05)) - 0.175, 6.0);
    take(d, stick(p, vec3(0.06, 1.74, 0.17), vec3(0.09, 1.38, 0.27), 0.12, 0.03), 7.0);
    vec3 h = p - vec3(0.02, 1.88, 0.03);
    h.yz = turn(-0.10) * h.yz;
    float brim = max(abs(h.y - 0.05 * sin(atan(h.x, h.z) * 3.0)) - 0.018, length(h.xz) - 0.42) * 0.8;
    float up = clamp(h.y / 0.82, 0.0, 1.0);
    h.x += 0.30 * up * up;
    float cone = max(length(h.xz) - 0.235 * (1.0 - up) - 0.01, max(-h.y, h.y - 0.84)) * 0.72;
    take(d, smin(brim, cone, 0.05), h.y > 0.03 && h.y < 0.11 && length(h.xz) < 0.27 ? 3.0 : 2.0);
    return d;
}
// Where a stone of the golem is when it falls apart: it flies, then lies on the ground
vec3 fly(vec3 p, float k)
{
    float f = g_part;
    vec3 go = vec3(hash1(vec2(k, 1.0)) - 0.5, 0.0, hash1(vec2(k, 3.0)) - 0.35) * 4.2 * f;
    go.y = 2.4 * f * hash1(vec2(k, 2.0)) - 5.2 * f * f;
    p -= go;
    p.xy = turn(f * 3.0 * (hash1(vec2(k, 5.0)) - 0.5)) * p.xy;
    return p;
}
// 10 stone, 11 stone that glows in the cracks, 12 eyes
float golem(vec3 p)
{
    p -= g_foe;
    float d = length(p - vec3(0.0, 1.9, 0.0)) - 2.9 - 3.0 * g_part;
    if (d > 0.5) { g_mat = 10.0; return d; }
    d = 1e5;
    float t = u_view.y;
    float back = u_foe.y;
    float ground = -p.y;
    p.yz = turn(-0.30 * back) * (p.yz - vec2(0.0, 0.25 * back));
    float step1 = sin(t * 2.2);
    float breath = 0.03 * sin(t * 1.6);
    vec3 q = fly(p, 1.0);
    take(d, box(q - vec3(0.0, 2.35 + breath, 0.0), vec3(0.92, 0.72, 0.58), 0.22), 11.0);
    q = fly(p, 2.0);
    take(d, box(q - vec3(0.0, 1.45, 0.0), vec3(0.58, 0.40, 0.42), 0.16), 11.0);
    q = fly(p, 3.0);
    q -= vec3(0.0, 3.22 + breath, -0.22);
    take(d, box(q, vec3(0.36, 0.32, 0.34), 0.12), 10.0);
    take(d, box(q - vec3(0.0, 0.14, -0.28), vec3(0.36, 0.08, 0.12), 0.05), 10.0);
    take(d, length(vec3(abs(q.x) - 0.15, q.y - 0.02, q.z + 0.33)) - 0.065, 12.0);
    float arms = u_foe.z;
    for (int i = 0; i < 2; i++)
    {
        float s = i == 0 ? -1.0 : 1.0;
        float k = float(i) * 5.0;
        vec3 sh = vec3(s * 1.12, 2.68 + breath, 0.0);
        vec3 el = mix(vec3(s * 1.50, 1.72, -0.18 + 0.12 * s * step1), vec3(s * 1.52, 3.30, -0.20), arms);
        vec3 ha = mix(vec3(s * 1.42, 0.78, -0.42 + 0.22 * s * step1), vec3(s * 0.78, 4.32, -0.45), arms);
        q = fly(p, 4.0 + k);
        take(d, length((q - sh) / vec3(1.0, 0.9, 0.95)) - 0.48, 10.0);
        q = fly(p, 5.0 + k);
        take(d, stick(q, sh, el, 0.27, 0.24), 11.0);
        q = fly(p, 6.0 + k);
        take(d, stick(q, el, ha, 0.30, 0.38), 10.0);
        q = fly(p, 7.0 + k);
        take(d, box(q - ha, vec3(0.36, 0.34, 0.34), 0.13), 10.0);
        q = fly(p, 8.0 + k);
        take(d, box(q - vec3(s * 0.45, 0.55, 0.12 * s * step1), vec3(0.30, 0.62, 0.34), 0.13), 10.0);
    }
    return d * 0.92;
}
// 14 ground, 15 pillars, 16 grass
float ruin(vec3 p)
{
    float d = p.y + 0.02 * value2(p.xz * 3.0);
    g_mat = 14.0;
    // a ring of standing stones
    vec2 c = p.xz - vec2(0.6, 5.2);
    float a = atan(c.x, c.y);
    float n = floor(a / 0.5711987 + 0.5);
    float r = hash1(vec2(n, 7.0));
    vec2 q = turn(-n * 0.5711987) * c;
    vec3 s = vec3(q.x, p.y, q.y - 7.4);
    float tall = 1.3 + 2.6 * r;
    s.xy = turn(0.12 * (r - 0.5)) * s.xy;
    float stone = box(s - vec3(0.0, tall * 0.5, 0.0), vec3(0.62 - 0.05 * s.y, tall, 0.42), 0.10) + 0.10 * value2(s.xy * 1.6 + n * 3.0) - 0.05;
    take(d, max(stone * 0.75, 1.6 - c.y), 15.0);       // only the far half: the near one would hide the duel
    return d;
}
vec3 rock_at()
{
    float f = u_spell2.w;
    return mix(g_foe + vec3(0.0, 4.6, -0.5), vec3(-1.5, 1.2, 0.8), f) + vec3(0.0, 1.8 * f * (1.0 - f) * 2.0, 0.0);
}
float map(vec3 p)
{
    float d = ruin(p);
    float m = g_mat;
    float n = wizard(p);
    if (n < d) { d = n; m = g_mat; }
    if (g_part < 0.99)
    {
        n = golem(p);
        if (n < d) { d = n; m = g_mat; }
    }
    if (u_spell2.w > 0.0)
    {
        n = (length(p - rock_at()) - 0.42 + 0.10 * value2(p.xy * 4.0 + p.z)) * 0.8;
        if (n < d) { d = n; m = 10.0; }
    }
    g_mat = m;
    return d;
}
vec3 normal(vec3 p, float s)
{
    vec2 e = vec2(s, -s);
    return normalize(e.xyy * map(p + e.xyy) + e.yyx * map(p + e.yyx) + e.yxy * map(p + e.yxy) + e.xxx * map(p + e.xxx));
}
float shadow(vec3 p, vec3 to, float far)
{
    float t = 0.08;
    float r = 1.0;
    for (int i = 0; i < 16; i++)
    {
        float h = map(p + to * t);
        r = min(r, 7.0 * h / t);
        t += clamp(h, 0.06, 0.8);
        if (r < 0.02 || t > far) break;
    }
    return clamp(r, 0.0, 1.0);
}
float near_line(vec3 o, vec3 d, vec3 a, vec3 b, out float along)
{
    // how close the ray comes to the piece from a to b
    vec3 u = b - a;
    vec3 w = o - a;
    float uu = dot(u, u);
    float du = dot(d, u);
    float s = clamp((dot(w, u) - dot(w, d) * du) / max(uu - du * du, 0.0001), 0.0, 1.0);
    along = s;
    vec3 q = a + u * s;
    float t = max(dot(q - o, d), 0.0);
    return length(o + d * t - q);
}

void main()
{
    float t = u_view.y;
    g_part = u_foe.w;
    g_foe = vec3(2.35 - 0.75 * u_foe.x, 0.0, 6.6 - 2.6 * u_foe.x + 0.7 * u_foe.y);
    vec2 s = (v_uv * 2.0 - 1.0) * vec2(u_view.x, -1.0);
    float sh = u_view.w * 0.06;
    vec3 o = vec3(-1.55 + u_view.z + sh * sin(t * 71.0), 2.35 + sh * sin(t * 83.0), -4.5) + u_eye.xyz;
    vec3 look = normalize(vec3(0.45 + u_view.z * 0.4, 1.78, 3.2) - o);
    vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), look));
    vec3 d = normalize(look * u_eye.w + right * s.x + cross(look, right) * s.y);

    float dist = 1.5;
    float h = 1.0;
    for (int i = 0; i < 90; i++)
    {
        h = map(o + d * dist);
        if (h < 0.0009 * dist || dist > 34.0) break;
        dist += h * 0.92;
    }
    // the lights of the spells
    vec3 tip = staff_tip();
    vec3 chest = g_foe + vec3(0.0, 2.3, -0.4);
    vec3 at = tip;
    vec3 glow = u_staff.rgb * (0.55 + 0.25 * sin(t * 5.0));
    float power = 1.0;
    float f = u_spell.x;
    vec3 ball = mix(tip, chest, smoothstep(0.0, 0.42, f)) + vec3(0.0, 0.9 * sin(3.1416 * clamp(f / 0.42, 0.0, 1.0)), 0.0);
    if (f > 0.0) { at = ball; glow = vec3(1.0, 0.42, 0.10); power = f < 0.42 ? 5.0 : 22.0 * (1.0 - f); }
    f = u_spell.y;
    float strike = f > 0.0 ? (1.0 - f) * (0.65 + 0.35 * sin(f * 24.0)) : 0.0;
    if (f > 0.0) { at = chest + vec3(0.0, 1.2, -1.0); glow = vec3(0.62, 0.75, 1.0); power = 26.0 * strike; }
    f = u_spell.w;
    vec3 eye = g_foe + vec3(-0.3, 2.2, -1.3);
    if (f > 0.0) { at = eye; glow = vec3(0.62, 0.25, 1.0); power = 15.0 * sin(3.1416 * f); }
    f = u_spell2.x;
    vec3 met = mix(g_foe + vec3(-7.5, 12.0, 6.0), g_foe + vec3(0.0, 1.6, 0.0), clamp(f / 0.45, 0.0, 1.0));
    if (f > 0.0) { at = f < 0.45 ? met : chest + vec3(0.0, 0.5, -0.8); glow = vec3(1.0, 0.55, 0.18); power = f < 0.45 ? 16.0 : 48.0 * (1.0 - f) * (1.0 - f) * 2.0; }
    f = u_spell2.y;
    if (f > 0.0) { at = vec3(-1.75, 1.0, -0.6); glow = vec3(1.0, 0.32, 0.52); power = 5.0 * sin(3.1416 * f); }
    f = u_spell2.z;
    if (f > 0.0) { at = vec3(-1.2 + 3.0 * f, 0.6, 1.0 + 6.0 * f); glow = vec3(0.30, 1.0, 0.60); power = 9.0 * (1.0 - f); }

    vec3 moon = normalize(vec3(0.66, 0.60, 0.50));
    // the sky
    float y = max(d.y, 0.0);
    vec3 sky = mix(vec3(0.20, 0.26, 0.46), vec3(0.030, 0.045, 0.13), pow(y, 0.55));
    vec3 mo = normalize(vec3(0.40, 0.255, 1.0));
    vec3 mr = normalize(cross(vec3(0.0, 1.0, 0.0), mo));
    vec2 md = vec2(dot(d, mr), dot(d, cross(mo, mr))) / max(dot(d, mo), 0.05);
    float disc = smoothstep(0.108, 0.102, length(md));
    sky += vec3(0.42, 0.50, 0.72) * exp(-length(md) * 4.2) * 0.62;
    vec2 sg = fract(d.xy / d.z * 130.0) - 0.5;
    float star = step(0.9960, hash1(floor(d.xy / d.z * 130.0))) * smoothstep(0.32, 0.05, length(sg)) * 1.6;
    sky += star * (0.55 + 0.45 * sin(t * 2.0 + 30.0 * hash1(floor(d.xy / d.z * 130.0) + 3.0))) * 0.8 * smoothstep(0.05, 0.3, d.y);
    sky = mix(sky, vec3(0.95, 0.94, 0.86) * (0.66 + 0.24 * cloudy(md * 15.0 + 3.0) + 0.16 * value2(md * 60.0)), disc);
    float cl = cloudy(d.xz / (d.y + 0.22) * 1.2 + vec2(t * 0.02, 0.0));
    sky = mix(sky, vec3(0.20, 0.24, 0.40) + vec3(0.30, 0.34, 0.45) * exp(-length(md) * 3.0), smoothstep(0.48, 0.78, cl) * 0.72 * smoothstep(0.0, 0.12, d.y));
    // hills
    float a = d.x / d.z;
    float hill = 0.045 + 0.05 * sin(a * 3.1 + 0.6) + 0.030 * sin(a * 7.0) + 0.010 * value2(vec2(a * 40.0, 1.0));
    sky = mix(sky, mix(vec3(0.075, 0.10, 0.20), vec3(0.19, 0.24, 0.40), smoothstep(0.14, -0.02, d.y)), smoothstep(0.004, -0.004, d.y - hill));
    vec3 c = sky;
    if (dist < 34.0)
    {
        vec3 p = o + d * dist;
        map(p);
        float m = g_mat;
        vec3 n = normal(p, 0.0015 + 0.0004 * dist);
        vec3 b = vec3(0.3);
        float shine = 0.05;
        vec3 own = vec3(0.0);
        if (m < 1.5) b = mix(vec3(0.17, 0.10, 0.42), vec3(0.26, 0.14, 0.56), value2(p.xy * 9.0));
        else if (m < 2.5) b = vec3(0.15, 0.09, 0.38);
        else if (m < 3.5) { b = vec3(0.85, 0.62, 0.22); shine = 0.6; }
        else if (m < 4.5) b = vec3(0.36, 0.20, 0.10);
        else if (m < 5.5) { b = u_staff.rgb; own = u_staff.rgb * 1.5 + 0.35; }
        else if (m < 6.5) b = vec3(0.78, 0.52, 0.38);
        else if (m < 7.5) b = vec3(0.80, 0.80, 0.84);
        else if (m < 11.5)
        {
            vec3 q = p - g_foe;
            float g = cloudy(q.xy * 1.9 + q.z * 1.3) * 0.72 + 0.28 * cloudy(q.xy * 9.0 + q.z * 5.0);
            b = mix(vec3(0.24, 0.24, 0.27), vec3(0.50, 0.49, 0.50), g);
            b = mix(b, vec3(0.16, 0.30, 0.14), smoothstep(0.35, 0.9, n.y) * smoothstep(0.42, 0.62, g) * 0.9);
            if (m > 10.5)
            {
                float k = abs(value2(q.xy * 3.2 + 8.0) - 0.5);
                own = vec3(1.0, 0.33, 0.06) * (smoothstep(0.040, 0.0, k) + 0.30 * smoothstep(0.13, 0.0, k)) * smoothstep(0.25, -0.35, n.z) * (1.1 + 0.5 * sin(t * 2.5)) * (1.0 - g_part);
            }
        }
        else if (m < 12.5) { own = vec3(1.6, 0.62, 0.12) * (1.0 - g_part); }
        else if (m < 14.5)
        {
            // old paving, grass between the slabs, a ring of runes
            vec2 q = p.xz - vec2(0.6, 5.2);
            vec2 g = p.xz * vec2(0.85, 0.85) + 0.18 * value2(p.xz * 1.1);
            g.x += 0.5 * mod(floor(g.y), 2.0);
            vec2 e = abs(fract(g) - 0.5);
            float near = smoothstep(16.0, 5.0, dist);
            float side = max(e.x, e.y) + 0.10 * (value2(p.xz * 6.0) - 0.5) + 0.05 * near * (value2(p.xz * 23.0) - 0.5);
            float gap = smoothstep(0.445, 0.470, side);
            float slab = hash1(floor(g));
            b = mix(vec3(0.24, 0.25, 0.30), vec3(0.40, 0.40, 0.44), slab) * (0.60 + 0.5 * cloudy(p.xz * 2.7) + 0.34 * near * cloudy(p.xz * 17.0));
            b *= 1.0 - 0.60 * near * smoothstep(0.030, 0.006, abs(value2(p.xz * 2.1 + slab * 31.0) - 0.5)) * step(0.45, slab);
            float blade = value2(vec2(p.x * 46.0, p.z * 11.0)) * 0.6 + value2(vec2(p.x * 19.0 + 7.0, p.z * 30.0)) * 0.4;
            float green = max(gap, smoothstep(0.54, 0.62, cloudy(p.xz * 0.55 + 4.0) + 0.10 * (blade - 0.5)));
            b = mix(b, mix(vec3(0.05, 0.13, 0.05), vec3(0.17, 0.30, 0.10), mix(0.5, smoothstep(0.25, 0.85, blade), near)), green);
            // each slab lies a little askew, with worn edges
            vec2 lean = vec2(hash1(floor(g) + 5.0), hash1(floor(g) + 9.0)) - 0.5;
            vec2 worn = (e.x > e.y ? vec2(sign(fract(g.x) - 0.5), 0.0) : vec2(0.0, sign(fract(g.y) - 0.5))) * smoothstep(0.36, 0.45, side) * 0.55;
            vec2 rough = vec2(value2(p.xz * 9.0), value2(p.xz * 9.0 + 5.0)) - 0.5;
            n = normalize(n + vec3(lean.x * 0.16, 0.0, lean.y * 0.16) * (1.0 - green) + vec3(worn.x, 0.0, worn.y) * (1.0 - gap) + vec3(rough.x, 0.0, rough.y) * mix(0.25, 0.9, green) * near);
            float r = length(q);
            float line = smoothstep(0.05, 0.02, abs(r - 5.6)) + smoothstep(0.05, 0.02, abs(r - 5.0));
            float ang = atan(q.x, q.y) * 9.0;
            line += smoothstep(0.10, 0.04, abs(abs(r - 5.3) - 0.14 * abs(sin(ang * 1.5)))) * step(0.35, fract(ang * 0.5)) * step(abs(r - 5.3), 0.2);
            own = u_staff.rgb * min(line, 1.0) * (1.0 - green * 0.7) * (0.10 + 0.55 * u_staff.w);
            shine = 0.35 * (1.0 - green);
            // the ground burns where the fire and the meteor struck
            float hot = max(u_spell.x > 0.42 ? 1.0 - u_spell.x : 0.0, u_spell2.x > 0.45 ? 1.4 * (1.0 - u_spell2.x) : 0.0);
            own += vec3(1.0, 0.30, 0.05) * hot * smoothstep(3.2, 0.3, length(p.xz - g_foe.xz)) * smoothstep(0.35, 0.65, value2(p.xz * 3.0 + t)) * 1.5;
        }
        else b = mix(vec3(0.22, 0.23, 0.28), vec3(0.42, 0.42, 0.46), cloudy(p.xy * 1.6 + p.z));
        b *= b;
        float ao = clamp(0.25 + 3.0 * map(p + n * 0.22), 0.0, 1.0);
        float ms = max(dot(n, moon), 0.0);
        if (ms > 0.0) ms *= shadow(p + n * 0.02, moon, 9.0);
        vec3 l = at - p;
        float r = length(l);
        l /= r;
        float ps = max(dot(n, l) * 0.85 + 0.15, 0.0) * power / (0.6 + r * r);
        vec3 light = vec3(0.62, 0.78, 1.15) * ms * 2.6 + vec3(0.16, 0.20, 0.36) * (0.75 + 0.35 * n.y) * ao * 1.3 + glow * ps * 2.6;
        light += vec3(1.0, 0.36, 0.10) * 0.55 * (1.0 - g_part) * max(dot(n, normalize(chest - p)), 0.0) / (0.8 + dot(chest - p, chest - p)) * step(m, 9.5);
        c = b * light;
        c += (vec3(0.6, 0.75, 1.0) * ms * pow(max(dot(n, normalize(moon - d)), 0.0), 30.0) + glow * ps * pow(max(dot(n, normalize(l - d)), 0.0), 24.0)) * shine * 2.0;
        // the moon draws an edge round the wizard and the golem
        if (m < 13.0) c += vec3(0.30, 0.42, 0.75) * pow(clamp(1.0 + dot(n, d), 0.0, 1.0), 3.0) * (0.30 + 0.7 * max(dot(n, vec3(0.6, 0.6, 0.5)), 0.0)) * 0.85;
        c = sqrt(max(c, 0.0)) + own;
        // mist over the ground
        float mist = (1.0 - exp(-max(dist - 5.0, 0.0) * 0.050)) + 0.42 * smoothstep(0.7, 0.0, p.y) * smoothstep(0.35, 0.75, cloudy(p.xz * 0.45 + vec2(t * 0.10, t * 0.04))) * smoothstep(3.0, 9.0, dist);
        c = mix(c, vec3(0.17, 0.215, 0.37) + glow * power * 0.010, clamp(mist, 0.0, 0.92));
    }

    // what shines in the air, drawn over the picture
    float along;
    vec3 add = vec3(0.0);
    vec3 v = tip - o;
    float tt = dot(v, d);
    float q = length(o + d * tt - tip);
    if (tt < dist + 0.35) add += u_staff.rgb * (0.014 / (0.016 + q * q * 3.0)) * (0.42 + 0.7 * u_staff.w);
    f = u_spell.x;
    if (f > 0.0)
    {
        if (f < 0.42)
        {
            tt = dot(ball - o, d);
            vec3 w = o + d * tt - ball;
            float n1 = value2(w.xy * 6.0 + vec2(t * 7.0, 0.0));
            float g = length(w) * (0.85 + 0.45 * n1);
            if (tt < dist + 0.5) add += vec3(1.0, 0.38, 0.07) * 0.10 / (0.02 + g * g * 1.6) * 0.62 + vec3(1.0, 0.85, 0.4) * smoothstep(0.24, 0.10, g);
            float tail = near_line(o, d, mix(tip, ball, 0.45), ball, along);
            add += vec3(1.0, 0.35, 0.06) * smoothstep(0.30 * along + 0.02, 0.0, tail + 0.10 * n1) * along * 0.7;
        }
        else
        {
            float e = (f - 0.42) / 0.58;
            tt = dot(chest - o, d);
            vec3 w = o + d * tt - chest;
            float big = 2.7 * sqrt(e);
            float n1 = cloudy(w.xy * 1.5 + vec2(0.0, -t * 1.2)) * 1.3;
            float g = length(w) / big + 0.75 * (n1 - 0.55);
            add += mix(vec3(1.0, 0.25, 0.04), vec3(1.0, 0.85, 0.45), smoothstep(0.75, 0.1, g + e * 0.5)) * smoothstep(1.0, 0.35, g) * (1.0 - e) * 1.5;
        }
    }
    if (u_spell.y > 0.0)
    {
        // bolts from the clouds, each in seven pieces
        for (int b = 0; b < 3; b++)
        {
            float k = float(b);
            vec3 from = chest + vec3(-2.2 + 2.6 * k, 8.5, 2.0);
            vec3 last = from;
            float seed = floor(u_spell.y * 7.0) + k * 11.0;
            for (int i = 1; i <= 7; i++)
            {
                float e = float(i) / 7.0;
                vec3 next = mix(from, chest + vec3(0.5 * (k - 1.0), 0.2, 0.0), e) + vec3(hash1(vec2(seed, e)) - 0.5, 0.0, 0.0) * 1.5 * (1.0 - e);
                float w = near_line(o, d, last, next, along);
                add += (vec3(0.45, 0.60, 1.0) * 0.030 / (0.006 + w * w * 1.6) * 0.34 + vec3(0.95, 0.97, 1.0) * 1.6 * smoothstep(0.13, 0.04, w)) * strike * (b == 1 ? 1.0 : 0.6);
                last = next;
            }
        }
    }
    if (u_spell.z > 0.0)
    {
        // the shield: a ball of light round the wizard, six-sided cells
        vec3 e = vec3(-1.70, 1.25, 0.25);
        vec3 w = o - e;
        float bb = dot(w, d);
        float cc = dot(w, w) - 1.72 * 1.72;
        float disc2 = bb * bb - cc;
        if (disc2 > 0.0)
        {
            float t1 = -bb + sqrt(disc2);
            vec3 n = (o + d * t1 - e) / 1.72;
            float edge = 1.0 - abs(dot(n, d));
            vec2 g = vec2(atan(n.x, n.z) * 4.2, n.y * 4.6);
            vec2 r2 = vec2(1.0, 1.7320508);
            vec2 g1 = mod(g, r2) - r2 * 0.5;
            vec2 g2 = mod(g - r2 * 0.5, r2) - r2 * 0.5;
            vec2 gv = dot(g1, g1) < dot(g2, g2) ? g1 : g2;
            gv = abs(gv);
            float cell = 0.5 - max(dot(gv, vec2(0.5, 0.8660254)), gv.x);
            float lines = smoothstep(0.05, 0.0, cell);
            float hit = u_spell2.w > 0.75 ? smoothstep(0.75, 1.0, u_spell2.w) : 0.0;
            float seen = t1 < dist + 0.6 ? 1.0 : 0.25;
            add += vec3(0.25, 0.68, 1.0) * (pow(edge, 3.0) * 1.1 + lines * (0.16 + 0.5 * hit + 0.18 * sin(t * 3.0 + n.y * 6.0)) + 0.05) * u_spell.z * seen;
        }
    }
    add += vec3(0.16, 0.20, 0.34) * strike * step(0.001, u_spell.y) * (dist > 34.0 ? 1.0 : 0.35);
    f = u_spell.w;
    if (f > 0.0)
    {
        // the vortex: a turning spiral of light that swallows what is near
        tt = dot(eye - o, d);
        vec3 w = o + d * tt - eye;
        float g = length(w.xy * vec2(1.0, 1.25));
        float an = atan(w.y * 1.25, w.x);
        float open = sin(3.1416 * clamp(f, 0.0, 1.0));
        float arm = 0.5 + 0.5 * sin(an * 3.0 + log(g + 0.05) * 6.0 + t * 9.0);
        float body = smoothstep(2.6 * open, 0.2, g);
        c *= 1.0 - 0.95 * smoothstep(0.75 * open, 0.45 * open, g) * step(0.02, open);
        add += (vec3(0.58, 0.20, 1.0) * arm * arm + vec3(0.95, 0.65, 1.0) * pow(arm, 9.0)) * body * smoothstep(0.42 * open, 0.75 * open, g) * open * 1.15;
        add += vec3(0.8, 0.5, 1.0) * smoothstep(0.10, 0.0, abs(g - 0.62 * open)) * open;
    }
    f = u_spell2.x;
    if (f > 0.0)
    {
        if (f < 0.45)
        {
            float w = near_line(o, d, met + normalize(vec3(-7.5, 10.4, 6.0)) * 6.0, met, along);
            float n1 = value2(v_uv * vec2(30.0, 17.0) + t * 6.0);
            add += vec3(1.0, 0.42, 0.10) * smoothstep(0.75 * along, 0.0, w + 0.22 * n1) * along * 1.1;
            tt = dot(met - o, d);
            float g = length(o + d * tt - met);
            add += vec3(1.0, 0.55, 0.18) * 0.30 / (0.10 + g * g) * 0.8 + vec3(1.0, 0.9, 0.6) * smoothstep(0.62, 0.40, g);
        }
        else
        {
            float e = (f - 0.45) / 0.55;
            tt = dot(chest - o, d);
            vec3 w = o + d * tt - chest + vec3(0.0, 0.7, 0.0);
            float big = 6.0 * pow(e, 0.38);
            float n1 = cloudy(w.xy * 0.85 + vec2(0.0, -t * 0.8)) * 1.3;
            float g = length(w * vec3(1.0, 1.15, 1.0)) / big + 0.8 * (n1 - 0.55);
            add += mix(vec3(1.0, 0.22, 0.03), vec3(1.0, 0.86, 0.5), smoothstep(0.9, 0.2, g + e * 0.6)) * smoothstep(1.0, 0.42, g) * pow(1.0 - e, 1.2) * 2.6;
            add += vec3(1.0, 0.90, 0.72) * exp(-e * 16.0) * (0.35 + 2.0 * exp(-dot(w, w) * 0.10));
            // a ring of dust on the ground
            float gt = -o.y / min(d.y, -0.001);
            if (d.y < 0.0 && gt < dist + 0.4) add += vec3(1.0, 0.55, 0.22) * smoothstep(0.5, 0.0, abs(length((o + d * gt).xz - g_foe.xz) - 7.0 * sqrt(e))) * (1.0 - e) * 0.7;
        }
    }
    f = u_spell2.y;
    if (f > 0.0)
    {
        // hearts of light that rise round the wizard
        for (int i = 0; i < 9; i++)
        {
            float k = float(i);
            float e = fract(f * 1.3 + k * 0.111);
            vec3 at2 = vec3(-1.72 + 0.95 * sin(k * 2.4 + t * 1.2), 0.2 + 2.6 * e, 0.1 - 0.5 * cos(k * 2.4 + t * 1.2));
            float t2 = dot(at2 - o, d);
            vec3 w = (o + d * t2 - at2) * (4.6 + k * 0.25);
            vec2 z = vec2(dot(w, right), dot(w, cross(look, right)));
            z.y -= 0.62 * sqrt(abs(z.x)) - 0.25;
            float g = length(z);
            add += (vec3(1.0, 0.30, 0.50) * smoothstep(0.62, 0.42, g) + vec3(1.0, 0.25, 0.45) * 0.05 / (0.10 + g * g)) * sin(3.1416 * e) * smoothstep(1.0, 0.8, f);
        }
    }
    f = u_spell2.z;
    if (f > 0.0 && d.y < 0.35)
    {
        // the wave of the player's own rune: a wall of light that runs over the ground
        for (int i = 0; i < 3; i++)
        {
            float r = 9.0 * f - 0.45 * float(i);
            vec3 e = vec3(-1.4, 0.0, 0.4);
            vec2 w = (o - e).xz;
            float aa = dot(d.xz, d.xz);
            float bb = dot(w, d.xz);
            float ds = bb * bb - aa * (dot(w, w) - r * r);
            if (r > 0.0 && ds > 0.0)
            {
                float t1 = (-bb + sqrt(ds)) / aa;
                vec3 p = o + d * t1;
                float top = 1.5 + 0.7 * value2(vec2(atan(p.x - e.x, p.z - e.z) * 6.0, t * 3.0));
                if (t1 > 0.0 && t1 < dist + 0.5 && p.y > 0.0) add += vec3(0.25, 1.0, 0.55) * smoothstep(top, 0.0, p.y) * (1.0 - f) * (0.65 - 0.18 * float(i));
            }
        }
    }
    // embers and dust
    vec2 z = s * 7.0 + vec2(sin(t * 0.3) * 0.5, t * 0.28);
    vec2 zi = floor(z);
    vec2 zf = fract(z) - 0.5 - 0.35 * vec2(hash1(zi) - 0.5, hash1(zi + 9.0) - 0.5);
    add += mix(vec3(1.0, 0.5, 0.2), u_staff.rgb, 0.4) * step(0.82, hash1(zi + 3.0)) * smoothstep(0.045, 0.0, length(zf)) * (0.35 + 0.35 * sin(t * 1.7 + 40.0 * hash1(zi)));

    c += add;
    c = c / (1.0 + max(max(c.r, max(c.g, c.b)) - 0.72, 0.0) * 0.55);
    c *= 1.0 - 0.32 * dot(s / vec2(u_view.x, 1.0), s / vec2(u_view.x, 1.0)) * 0.7;
    c += (hash1(v_uv * 917.0 + fract(t)) - 0.5) / 140.0;
    gl_FragColor = vec4(clamp(c, 0.0, 1.0), 1.0);
}
