// Author: gre
// License: MIT
// Description: A flickering line of laser light sweeps across the outgoing picture in long overlapping strokes, blasting it off in a spray of sparks and leaving the incoming picture bare and glowing hot for a moment behind the beam
// Tags: laser, cleaning, light, sparks, workshop, reveal

// @range(2.0, 5.0) Number of strokes across the frame
uniform float strokes; // = 3.0
// @range(0.0, 1.0) Amount of sparks thrown off by the beam
uniform float sputter; // = 0.6
// @color Color of the laser light
uniform vec4 beamColor; // = vec4(0.86, 0.84, 1.0, 1.0)
// @color Glow of the freshly cleaned surface
uniform vec4 heatColor; // = vec4(1.0, 0.62, 0.3, 1.0)

const float SPAN = 0.93;
const float MARGIN = 0.15;

float lcHash(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * 0.1031);
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.x + p3.y) * p3.z);
}

float lcNoise(float x) {
  float i = floor(x);
  float f = x - i;
  f = f * f * (3.0 - 2.0 * f);
  return mix(lcHash(vec2(i, 3.7)), lcHash(vec2(i + 1.0, 3.7)), f);
}

// the operator's hand drifts, so each stroke wavers along its length
float lcCenter(float k, float s, float n) {
  return (k + 0.5) / n + 0.05 / n * sin(s * 4.0 + k * 2.3) + 0.04 / n * (lcNoise(s * 9.0 + k * 17.0) - 0.5);
}

// time at which stroke k reaches position s along the long axis
float lcPass(float k, float s, float len, float n) {
  float f = (s + MARGIN) / (len + 2.0 * MARGIN);
  if (mod(k, 2.0) > 0.5) f = 1.0 - f;
  return (k + f) * SPAN / n;
}

float lcSparks(vec2 rel, float hw, float slot, float amount) {
  vec2 g = rel / 0.06;
  float shift = lcHash(vec2(floor(g.y), slot + 5.1));
  g.x += shift;
  vec2 id = floor(g);
  vec2 seed = id + slot * vec2(7.31, 3.17);
  vec2 c = 0.32 + 0.36 * vec2(lcHash(seed + 11.3), lcHash(seed + 23.9));
  vec2 pc = g - id - c;
  // sparks fly away from the nearest point of the beam line
  vec2 pos = (id + c - vec2(shift, 0.0)) * 0.06;
  vec2 d = normalize(vec2(pos.x, sign(pos.y) * max(abs(pos.y) - hw, 0.0)) + 1e-4);
  float r = 0.9 * (lcHash(seed + 41.7) - 0.5);
  d = vec2(d.x * cos(r) - d.y * sin(r), d.x * sin(r) + d.y * cos(r));
  float l = 0.06 + 0.19 * lcHash(seed + 57.1);
  float t = clamp(dot(pc, d), -l, l);
  float dist = length(pc - d * t);
  float on = step(1.0 - amount, lcHash(seed));
  return on * min(1.0, 1.8 * (1.0 - smoothstep(0.02, 0.07, dist))) * (0.5 + 0.5 * (t + l) / (2.0 * l));
}

vec4 transition(vec2 uv) {
  float n = floor(strokes + 0.5);
  bool tall = ratio < 1.0;
  float len = tall ? 1.0 / ratio : ratio;
  vec2 a = tall ? vec2((1.0 - uv.y) / ratio, uv.x) : vec2(uv.x * ratio, 1.0 - uv.y);
  float s = a.x;
  float q = a.y;
  float k0 = floor(q * n);
  float hw = 0.62 / n;

  float tc = 9.0;
  for (int j = -1; j <= 1; j++) {
    float k = k0 + float(j);
    if (k < 0.0 || k > n - 1.0) continue;
    float w = hw + 0.012 * (lcNoise(s * 60.0 + k * 5.0) - 0.5);
    if (abs(q - lcCenter(k, s, n)) < w) tc = min(tc, lcPass(k, s, len, n));
  }
  tc += 0.0025 * (lcNoise(q * 90.0) - 0.5);

  float age = progress - tc;
  float clean = smoothstep(0.0, 0.004, age);
  vec4 col = mix(getFromColor(uv), getToColor(uv), clean);

  float fade = smoothstep(0.0, 0.03, progress) * (1.0 - smoothstep(SPAN - 0.02, 1.0, progress));
  float slot = floor(progress * 240.0);
  float flick = 0.8 + 0.2 * lcHash(vec2(slot, 1.9));

  // charring ahead of the beam keeps the cleaning edge readable at small sizes
  float ahead = smoothstep(-0.01, 0.0, age) * (1.0 - clean) * fade;
  col.rgb *= 1.0 - 0.7 * ahead;

  float since = max(age, 0.0);
  float heat = clean * exp(-since * 28.0) * fade;
  vec3 hot = mix(heatColor.rgb, vec3(1.0), exp(-since * 400.0));
  col.rgb = mix(col.rgb, col.rgb * 0.35 + hot, 0.85 * heat * heatColor.a * col.a);

  float kc = clamp(floor(progress * n / SPAN), 0.0, n - 1.0);
  float lt = clamp(progress * n / SPAN - kc, 0.0, 1.0);
  if (mod(kc, 2.0) > 0.5) lt = 1.0 - lt;
  float sb = -MARGIN + lt * (len + 2.0 * MARGIN);
  // the beam dies out at the turnarounds so it never jumps between strokes in view
  float lit = fade * smoothstep(-MARGIN, -0.02, sb) * (1.0 - smoothstep(len + 0.02, len + MARGIN, sb));
  vec2 rel = vec2(s - sb, q - lcCenter(kc, sb, n));
  float du = abs(rel.x);
  float dv = max(abs(rel.y) - hw, 0.0);
  float band = 1.0 - smoothstep(0.0, 0.01, dv);
  float dseg = length(vec2(du, dv));

  float bloom = exp(-dseg / 0.16) * flick * lit;
  col.rgb *= 1.0 + bloom * beamColor.rgb * beamColor.a;

  float rowFlick = 0.7 + 0.3 * lcHash(vec2(floor(q * 120.0), slot));
  float glow = band * (exp(-du / 0.004) * rowFlick + 0.45 * exp(-du / 0.02)) + 0.35 * exp(-dseg / 0.05) * flick;

  float spray = exp(-dseg / 0.08);
  float spark = lcSparks(rel, hw, slot, 0.7 * sputter) * spray * lit;
  float grit = step(1.0 - 0.15 * sputter, lcHash(floor(vec2(s, q) * 220.0) + slot * 7.31)) * exp(-du / 0.03) * band;

  float light = min((glow + grit) * lit, 1.0);
  vec4 sparkColor = mix(beamColor, heatColor, 0.75);
  col.rgb += light * beamColor.rgb * beamColor.a + spark * mix(sparkColor.rgb, vec3(1.0), 0.3) * sparkColor.a;
  col.a = max(col.a, min(light * beamColor.a + spark * sparkColor.a, 1.0));
  return col;
}
