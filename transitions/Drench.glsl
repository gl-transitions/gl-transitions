// Author: gre
// License: MIT
// Description: A bucket of water is thrown at the lens from the lower left: spray hits first, then a thick sheet floods the lens, bending, blurring and glinting the picture, and the incoming picture washes in under the water; the sheet drains from the top, leaving rivulets and beads that slide off the lens
// Tags: water, splash, lens, refraction, liquid, festival

// @range(0, 2) How strongly the water on the lens bends and blurs the picture behind it
uniform float refraction; // = 1.0
// @range(0.2, 0.5) How long the sheet of water takes to drain, as a share of the transition
uniform float cling; // = 0.4

float hash(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * 0.1031);
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.x + p3.y) * p3.z);
}

float noise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = p - i;
  f = f * f * (3.0 - 2.0 * f);
  return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
             mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

vec2 mirror(vec2 v) {
  return 1.0 - abs(1.0 - mod(v, 2.0));
}

// Dome profile, so each bead acts as a small lens.
float beads(vec2 q, float scale, float density, float seed) {
  vec2 cell = q * scale;
  vec2 id = floor(cell) + seed;
  vec2 c = 0.3 + 0.4 * vec2(hash(id), hash(id + 7.3));
  float r = mix(0.1, 0.28, hash(id + 3.7));
  float d = length(fract(cell) - c) / r;
  return step(hash(id + 1.9), density) * sqrt(max(0.0, 1.0 - d * d));
}

// 0 at the lower left corner, 1 at the upper right, whatever the ratio.
float across(vec2 q) {
  vec2 d = normalize(vec2(1.0, 0.45));
  return dot(q, d) / (ratio * d.x + d.y);
}

float water(vec2 q, float p) {
  float hitT = clamp(p / 0.24, 0.0, 1.0);
  float front = mix(-0.32, 1.3, 1.0 - (1.0 - hitT) * (1.0 - hitT));
  float ahead = front - across(q) + 0.1 * (noise(q * 5.0 + vec2(0.0, p * 2.0)) - 0.5);
  float sheet = smoothstep(0.0, 0.08, ahead);
  float spray = beads(q + vec2(0.0, 0.3 * p), 18.0, 0.55, 0.0) * smoothstep(-0.28, -0.03, ahead) * (1.0 - sheet);

  float drainT = smoothstep(0.38, min(0.38 + cling, 0.95), p);
  float level = mix(1.3, -0.4, drainT);
  float waves = noise(vec2(q.x * 4.0, q.y * 2.0 + p * 6.0)) + 0.3 * noise(vec2(q.x * 10.0, q.y * 5.0 + p * 12.0));
  float body = sheet * smoothstep(0.0, 0.2, level - q.y + 0.3 * (noise(q * 3.0 + 9.0) - 0.5)) * (0.5 + waves);

  float rx = q.x * 5.0 + 0.8 * (noise(vec2(q.x * 2.0, q.y * 2.2)) - 0.5);
  float lane = floor(rx);
  float w = mix(0.18, 0.32, hash(vec2(lane, 2.0)));
  float x = (fract(rx) - 0.5 - 0.2 * (hash(vec2(lane, 5.0)) - 0.5)) / w;
  float bump = max(0.0, 1.0 - x * x);
  float rivulet = step(0.65, hash(vec2(lane, 4.0))) * bump * bump
    * smoothstep(level - 0.6, level, q.y + 0.3 * noise(vec2(lane, p * 4.0)))
    * (1.0 - smoothstep(0.0, 0.05, q.y - 0.35 - 0.7 * hash(vec2(lane, 6.0))));

  float slide = smoothstep(0.5, 1.0, p);
  float tail = smoothstep(0.0, 0.2, q.y - mix(1.25, -0.6, slide) - 0.3 * hash(vec2(lane, 9.0)));
  float bead = beads(q + vec2(0.0, 1.3 * slide * slide), 11.0, 0.3, 5.0) * smoothstep(level - 0.1, level + 0.1, q.y);
  float left = sheet * max(0.12 * rivulet * (1.0 - tail), 0.9 * bead) * (1.0 - smoothstep(0.75, 1.0, p));
  return max(max(body, left), spray);
}

vec4 scene(vec2 uv, float swap) {
  uv = mirror(uv);
  return mix(getFromColor(uv), getToColor(uv), swap);
}

vec4 transition(vec2 uv) {
  float p = progress;
  vec2 q = vec2(uv.x * ratio, uv.y);
  float e = 0.003;
  float h = water(q, p);
  vec2 n = vec2(water(q + vec2(e, 0.0), p) - h, water(q + vec2(0.0, e), p) - h) / e;
  float g = length(n);
  // Soft clamp: bead rims are near vertical and would otherwise sample the far side of the frame.
  n /= sqrt(1.0 + g * g / 25.0);

  float flow = noise(q * vec2(4.0, 2.5) + vec2(0.0, p * 6.0));
  float swap = smoothstep(0.0, 1.0, (p - 0.16 - 0.12 * across(q) + 0.3 * (flow - 0.5)) / 0.1);

  vec2 st = uv - n * 0.012 * refraction;
  float b = 0.01 * refraction * min(h, 1.0);
  vec4 col = scene(st, swap) * 0.28
    + (scene(st + vec2(b, 0.3 * b), swap) + scene(st - vec2(b, 0.3 * b), swap)
    + scene(st + vec2(-0.3 * b, b), swap) + scene(st - vec2(-0.3 * b, b), swap)) * 0.18;

  vec3 nn = normalize(vec3(-n * 0.15, 1.0));
  float spec = pow(max(0.0, dot(nn, normalize(vec3(-0.3, 0.35, 1.0)))), 60.0) * smoothstep(0.0, 0.1, h);
  float rim = smoothstep(12.0, 30.0, g) * smoothstep(0.0, 0.05, h);
  vec3 c = col.rgb * (1.0 + 0.06 * min(h, 1.5) - 0.2 * rim) + vec3(0.9, 0.96, 1.0) * (0.05 * min(h, 1.0) + 0.6 * spec);
  return vec4(min(c, 1.0), col.a);
}
