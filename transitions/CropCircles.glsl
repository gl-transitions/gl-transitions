// Author: gre
// License: MIT
// Description: The outgoing image turns into a golden cereal field seen from above; discs, then wide rings around them, are flattened one after another by fronts sweeping in alternating directions, their combed stalks carrying the incoming image, until the standing ridges close and the straw color drains away
// Tags: circle, ring, field, wheat, nature, radial, reveal
// Preview: 0.45

// @range(0, 1) Strength of the straw color and grain
uniform float straw; // = 0.7
// @range(3, 9, 1) Number of small discs around the middle, in each of the two circles of discs
uniform int satellites; // = 6
// @param Middle of the formation: (0, 0) is the bottom left, (1, 1) the top right
uniform vec2 center; // = vec2(0.5, 0.5)
// @color Color of the straw (its alpha is its strength)
uniform vec4 wheat; // = vec4(0.93, 0.76, 0.36, 1.0)

const float TAU = 6.2831853;
const vec3 LUMA = vec3(0.299, 0.587, 0.114);
// wide enough to smooth the edges of a 400 px thumbnail
const float AA = 0.0045;

float hash(vec2 p) {
  vec3 q = fract(vec3(p.xyx) * 0.1031);
  q += dot(q, q.yzx + 33.33);
  return fract((q.x + q.y) * q.z);
}

// repeats every `period` cells in y, so polar grain has no seam where the angle wraps
float noise(vec2 p, float period) {
  vec2 i = floor(p), f = fract(p);
  f = f * f * (3.0 - 2.0 * f);
  float y0 = floor(mod(i.y + 0.5, period)), y1 = floor(mod(i.y + 1.5, period));
  return mix(
    mix(hash(vec2(i.x, y0)), hash(vec2(i.x + 1.0, y0)), f.x),
    mix(hash(vec2(i.x, y1)), hash(vec2(i.x + 1.0, y1)), f.x),
    f.y
  );
}

vec2 mirror(vec2 v) {
  return 1.0 - abs(1.0 - mod(v, 2.0));
}

float angle(vec2 q) {
  // atan is undefined at the very center
  return dot(q, q) > 0.0 ? atan(q.y, q.x) : 0.0;
}

// how flattened the ring is at q (x), and the distance inside its edges (y)
vec2 flatten(vec2 q, float a, float r0, float r1, float start, float spin, float t) {
  float r = length(q);
  float turn = fract((a * spin - start) / TAU);
  float front = t * 1.18 - 0.06 + (noise(vec2(r * 90.0, a * 19.0 / TAU), 19.0) - 0.5) * 0.05;
  float swept = smoothstep(0.0, 0.05, front - turn);
  // the angle jumps from a full turn to 0 where the sweep starts
  swept = max(swept, smoothstep(0.0, 0.05, front) * (1.0 - smoothstep(0.0, 2.0 * AA, (1.0 - turn) * TAU * r)));
  float edge = min(r - r0, r1 - r) + (noise(q * 120.0, 1024.0) - 0.5) * 0.008;
  return vec2(swept * smoothstep(-AA, AA, edge), edge);
}

vec2 wideRing(vec2 p, float a, float k, float wide) {
  float spin = mod(k, 2.0) * 2.0 - 1.0;
  // the last ring starts on a diagonal, where it is outside the frame in both landscape and portrait
  float start = k * 2.4 + 0.6 + 0.75 * step(4.5, k);
  // the standing ridges between rings close at the end, past the ragged edge
  float inset = wide * mix(0.09, -0.15, smoothstep(0.55, 0.9, progress));
  float t = clamp((progress - 0.1 - 0.1 * k) / 0.4, 0.0, 1.0);
  return flatten(p, a, k > 0.5 ? k * wide + inset : -1.0, (k + 1.0) * wide - inset, start, spin, t);
}

// offset of the image along the combed stalks (xy) and their light (z)
vec3 comb(float r, float a, float edge, float field) {
  float turn = a / TAU;
  float lines = noise(vec2(r * 260.0, turn * 31.0), 31.0) * 0.6 + noise(vec2(r * 90.0 + 50.0, turn * 19.0), 19.0) * 0.4 - 0.5;
  float light = 1.0 + field * (lines * 0.9 + 0.22 * cos(2.0 * a - 1.2) + 0.08);
  light *= 1.0 - 0.5 * field * (1.0 - smoothstep(0.0, 0.02, edge));
  return vec3(vec2(-sin(a), cos(a)) * lines * 0.02 * field, light);
}

// bright images turn to pale straw instead of dull gold
vec3 tint(vec3 color, vec3 stalk, float amount) {
  float l = dot(color, LUMA);
  float glare = l * l;
  vec3 gold = mix(stalk * (0.42 + 0.78 * l), mix(wheat.rgb, vec3(1.0), 0.55), 0.6 * glare);
  return mix(color, gold, amount * wheat.a * (1.0 - 0.35 * glare));
}

vec4 transition(vec2 uv) {
  vec2 size = vec2(ratio, 1.0) / min(ratio, 1.0);
  vec2 p = (uv - center) * size;
  float wide = length((abs(center - 0.5) + 0.5) * size) / 6.0;
  float field = straw * smoothstep(0.0, 0.18, progress) * (1.0 - smoothstep(0.76, 1.0, progress));

  float r = length(p);
  float a = angle(p);
  float k = min(floor(r / wide), 5.0);
  vec2 ring = wideRing(p, a, k, wide);
  // once the ridges close, a laid ring overlaps its neighbor, which may still be standing
  float next = r / wide - k > 0.5 ? k + 1.0 : k - 1.0;
  if (next >= 0.0 && abs(r - max(k, next) * wide) < 0.15 * wide + 0.01) {
    vec2 beside = wideRing(p, a, next, wide);
    ring = vec2(max(ring.x, beside.x), mix(ring.y, beside.y, beside.x / max(ring.x + beside.x, 0.0001)));
  }
  vec3 laid = comb(r, a, ring.y, field);
  float cover = ring.x;

  // the two circles of discs never touch: only the nearest disc matters
  float n = max(float(satellites), 1.0);
  float far = step(3.0 * wide, r);
  float id = floor((a - 0.35) * n / TAU + 0.5);
  float b = id * TAU / n + 0.35;
  float when = floor(mod(id + n + 0.5, n)) / n;
  vec2 q = p - vec2(cos(b), sin(b)) * wide * (2.0 + 2.05 * far);
  float radius = wide * (0.62 + 0.18 * far);
  if (length(q) < radius + 0.02) {
    float qa = angle(q);
    vec2 disc = flatten(q, qa, -1.0, radius, b * 2.0, 1.0 - 2.0 * far, clamp((progress - 0.01 - 0.16 * when - 0.10 * far) / 0.3, 0.0, 1.0));
    cover = disc.x + cover * (1.0 - disc.x);
    laid = mix(laid, comb(length(q), qa, disc.y, field), disc.x / max(cover, 0.0001));
  }

  vec2 g = uv * size;
  float ears = noise(g * vec2(230.0, 120.0), 1024.0) * 0.6 + noise(g * 60.0, 1024.0) * 0.4 - 0.5;
  vec4 A = getFromColor(mirror(uv + ears * 0.008 * field / size));
  vec4 B = getToColor(mirror(uv + laid.xy / size));
  A.rgb = clamp(tint(A.rgb, wheat.rgb * vec3(0.80, 0.92, 0.7), field * 0.65) * (1.0 + field * ears * 0.9), 0.0, 1.0);
  B.rgb = clamp(tint(B.rgb, wheat.rgb, field * 0.45) * laid.z, 0.0, 1.0);

  // mixed premultiplied, so transparent images do not bleed their color
  vec4 c = mix(vec4(A.rgb * A.a, A.a), vec4(B.rgb * B.a, B.a), cover);
  return c.a > 0.0 ? vec4(c.rgb / c.a, c.a) : vec4(0.0);
}
