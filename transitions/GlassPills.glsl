// Author: gre
// License: MIT
// Description: Clear glass bars with rounded ends slide in from both sides over the outgoing image, casting a soft shadow and bending the incoming image at their bright rims; they lengthen, thicken and melt into each other like drops until they form one flat sheet
// Tags: glass, refraction, liquid, stripes, reveal
// Preview: 0.62

// @range(3, 8) Number of glass bars across the frame height (1.6 times as many in portrait)
uniform float bars; // = 5.0
// @range(0, 0.3) How far the rounded rims bend the incoming image
uniform float strength; // = 0.16

// wide enough to stay smooth on a thumbnail about 220 px high
const float AA = 0.0025;
const float STAGGER = 0.2;
// toward the light, from the top left (unit vector)
const vec2 LIGHT = vec2(-0.507, 0.862);

vec2 mirrored(vec2 v) {
  return 1.0 - abs(1.0 - mod(v, 2.0));
}

float hash(float n) {
  n = fract(n * 0.1031);
  n *= n + 33.33;
  return fract(n * (n + n));
}

// Signed distance to the melted bars, then its gradient.
vec3 sheet(vec2 q, float n) {
  float h = 1.0 / n;
  float lane = floor((q.y + 0.5) * n);
  float thick = h * mix(0.32, 0.85, progress * progress * progress);
  float m = h * (0.1 + 0.35 * progress);
  vec3 d = vec3(10.0, 0.0, 0.0);
  // farther bars are always out of reach of the melting
  for (int i = -1; i <= 1; i++) {
    float k = lane + float(i);
    if (k < 0.0 || k >= n) continue;
    float side = mod(k, 2.0) * 2.0 - 1.0;
    float t = clamp(progress * (1.0 + STAGGER) - STAGGER * hash(k + 135.0), 0.0, 1.0);
    float go = mix(t, t * t * (3.0 - 2.0 * t), 0.2);
    float len = 0.5 * ratio * mix(0.35, 1.02, t * t);
    float x = side * (0.5 * ratio + len + thick + 2.0 * AA) * (1.0 - go);
    vec2 p = q - vec2(x, (k + 0.5) * h - 0.5);
    p.x -= clamp(p.x, -len, len);
    float r = length(p);
    vec3 c = vec3(r - thick, p / max(r, 1e-5));
    float u = clamp(0.5 + 0.5 * (d.x - c.x) / m, 0.0, 1.0);
    d = mix(d, c, u);
    d.x -= m * u * (1.0 - u);
  }
  return d;
}

vec4 transition(vec2 uv) {
  vec2 aspect = vec2(ratio, 1.0);
  vec2 q = (uv - 0.5) * aspect;
  float n = clamp(floor(bars * (ratio > 1.0 ? 1.0 : 1.6) + 0.5), 3.0, 12.0);

  vec3 glass = sheet(q, n);
  float d = glass.x;
  vec2 normal = glass.yz;
  float rim = clamp(1.0 + d * n / 0.32, 0.0, 1.0);
  float curve = rim * rim * rim;

  vec4 a = getFromColor(uv);
  float drop = sheet(q + vec2(-0.012, 0.022), n).x;
  a.rgb *= 1.0 - 0.4 * (1.0 - smoothstep(-0.02, 0.05, drop)) * smoothstep(0.0, 0.05, progress);

  vec2 off = -normal * curve * strength / aspect;
  vec4 cr = getToColor(mirrored(uv + off * 0.88));
  vec4 cg = getToColor(mirrored(uv + off));
  vec4 cb = getToColor(mirrored(uv + off * 1.12));
  // each channel keeps the alpha of the tap it comes from
  float alpha = (cr.a + cg.a + cb.a) / 3.0;
  vec4 b = vec4(vec3(cr.r * cr.a, cg.g * cg.a, cb.b * cb.a) / max(alpha, 1e-5), alpha);

  float lit = dot(normal, LIGHT);
  float line = smoothstep(-0.011, -0.004, d);
  b.rgb += b.a * (line * (0.15 + 0.65 * lit * lit) + curve * 0.22 * max(lit, 0.0));
  b.rgb = min(b.rgb * (1.0 - 0.25 * curve * max(-lit, 0.0)), 1.0);
  return mix(b, a, smoothstep(-AA, AA, d));
}
