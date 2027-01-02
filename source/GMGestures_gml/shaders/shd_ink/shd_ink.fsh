// A line of light. The texture holds how near the line is: 1 on it, 0 where its light ends
precision highp float;
varying vec2 v_uv;
uniform vec4 u_ink;     // colour, power
uniform float u_time;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float value(vec2 p)
{
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void main()
{
    float v = texture2D(gm_BaseTexture, v_uv).r;
    if (v < 0.004) discard;
    vec2 p = v_uv * vec2(1280.0, 720.0);
    // the light is uneven and runs along, like fire in a glass
    float n = value(p * 0.035 + vec2(u_time * 1.9, -u_time * 1.3)) * 0.6 + value(p * 0.09 - vec2(u_time * 2.7, u_time * 1.1)) * 0.4;
    float core = smoothstep(0.945, 0.975, v + 0.012 * (n - 0.5));
    float body = smoothstep(0.84, 0.965, v);
    float halo = pow(v, 6.0) * (0.25 + 1.5 * n * n) * 0.95 + pow(v, 2.4) * 0.20;
    vec3 c = u_ink.rgb * (halo + body * 0.9) + vec3(1.0, 0.98, 0.94) * core * 0.9;
    c += (hash(p + fract(u_time)) - 0.5) / 200.0;
    gl_FragColor = vec4(max(c * min(u_ink.w, 1.6), 0.0), 1.0);
}
