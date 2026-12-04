// Author: gre
// License: MIT
// Description: A gust of wind blows a storm of cherry blossom petals across the outgoing picture from the left: hundreds of pink petals tumble, flip and flutter past at three depths, the nearest ones big and soft, and the picture changes to the incoming one under the thick of the storm, and the last stragglers thin out as the gust dies down on the right
// Tags: weather, wind, gust, petals, spring, flowers, particles
// Preview: 0.48

// @range(0, 1) How many petals the gust carries
uniform float density; // = 0.7
// @range(0, 1) How much the petals tumble and flutter
uniform float flutter; // = 0.6
// @color Color of the petals
uniform vec4 petalColor; // = vec4(1.0, 0.76, 0.84, 1.0)

float pgHash(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * 0.1031);
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.x + p3.y) * p3.z);
}

float pgNoise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = p - i;
  f = f * f * (3.0 - 2.0 * f);
  return mix(mix(pgHash(i), pgHash(i + vec2(1.0, 0.0)), f.x),
             mix(pgHash(i + vec2(0.0, 1.0)), pgHash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// the swap line, in frame widths; it starts and ends far enough out that the ragged edge never shows at either end
float pgFront(float t) {
  return -0.42 + 1.74 * mix(t, t * t * (3.0 - 2.0 * t), 0.25);
}

float pgGust(float x, float y, float t) {
  float d = x - pgFront(t) - 0.04 - 0.06 * sin(y * 4.0 + t * 5.0);
  float env = smoothstep(0.0, 0.1, t) * (1.0 - smoothstep(0.9, 1.0, t));
  // a longer lead than tail, so petals blow in early and the picture settles soon after the swap
  return env * (1.0 - smoothstep(0.1, mix(0.28, 0.4, step(0.0, d)), abs(d)));
}

float pgPetal(vec2 d, float flip, float soft) {
  d.y /= max(abs(flip), 0.3);
  float e = length(d * vec2(1.0, 1.75)) - 1.0;
  float notch = length(d - vec2(1.12, 0.0)) - 0.3;
  return 1.0 - smoothstep(-soft, soft, max(e, -notch));
}

// One petal per cell of a lattice blown along with the wind; x: coverage, y: shade, z: shadow cast on the picture.
// Petals never reach beyond half a cell from their cell's center, so the 2x2 nearest cells are enough.
vec3 pgLayer(vec2 q, float t, float cell, float speed, float soft, float tilt, float seed) {
  vec2 drift = vec2(t * speed * ratio, -0.1 * t * speed);
  // each layer's lattice is tilted its own way so no grid lines up across the frame
  mat2 lat = mat2(cos(tilt), sin(tilt), -sin(tilt), cos(tilt));
  mat2 inv = mat2(cos(tilt), -sin(tilt), sin(tilt), cos(tilt));
  vec2 g = lat * (q - drift) / cell;
  g.y += 0.35 * sin(g.x * 0.3 + t * 6.0 + seed);
  vec2 id0 = floor(g - 0.5);
  vec3 best = vec3(0.0);
  for (int j = 0; j <= 1; j++) {
    for (int i = 0; i <= 1; i++) {
      vec2 id = id0 + vec2(float(i), float(j));
      // wrapped so the hash keeps its precision at mediump far from the origin
      vec2 hid = mod(id, 289.0) + seed;
      float h = pgHash(hid);
      float h2 = pgHash(hid + 4.7);
      float h3 = pgHash(hid + 9.1);
      vec2 k = id + 0.5;
      vec2 cp = inv * vec2(k.x, k.y - 0.35 * sin(k.x * 0.3 + t * 6.0 + seed)) * cell + drift;
      // petals grow in and shrink away at the rim of the gust instead of popping
      float s = smoothstep(0.8 * h3, 0.8 * h3 + 0.25, density * 1.25 * pgGust(cp.x / ratio, cp.y, t));
      if (s <= 0.0) continue;
      float ph = h * 6.283 + t * (10.0 + 14.0 * h2) * (0.4 + flutter);
      vec2 c = k + vec2(h2 - 0.5, h - 0.5) * 0.14
             + flutter * vec2(0.03 * sin(ph * 0.7), 0.05 * sin(ph));
      float a = h2 * 6.283 + ph * 0.5 * flutter;
      mat2 rot = mat2(cos(a), sin(a), -sin(a), cos(a));
      float flip = mix(1.0, cos(ph * 0.8 + h * 3.0), flutter);
      float r = 0.4 * s;
      vec2 l = rot * (g - c) / r;
      // fades out before the edge of the 2x2 neighbourhood so soft rims and shadows leave no seams
      vec2 dk = abs(g - k);
      float win = 1.0 - smoothstep(0.4, 0.5, max(dk.x, dk.y));
      float cov = win * pgPetal(l, flip, soft);
      float sh = win * pgPetal(rot * (g - c - vec2(0.1, -0.15)) / r, flip, 0.5);
      float shade = 0.9 + 0.1 * (h3 - 0.5) + 0.08 * flip - 0.2 * clamp(-l.x - 0.1, 0.0, 1.0) + 0.06 * clamp(l.x, 0.0, 1.0);
      if (cov > best.x) best.xy = vec2(cov, shade);
      best.z = max(best.z, sh);
    }
  }
  return best;
}

// shaded parts also deepen toward the petal color's own hue, so pink petals get a deeper pink base and white ones stay white
vec3 pgTint(float shade) {
  vec3 pc = petalColor.rgb;
  return clamp(pc * shade * mix(vec3(1.0), pc, clamp(2.0 * (1.0 - shade), 0.0, 1.0)), 0.0, 1.0);
}

vec4 transition(vec2 uv) {
  vec2 q = vec2(uv.x * ratio, uv.y);
  float t = progress;
  float sc = sqrt(min(ratio, 1.0));

  float edge = uv.x + 0.16 * (pgNoise(q * vec2(1.2, 4.0) + 3.0) - 0.5) + 0.05 * (pgNoise(q * vec2(5.0, 14.0)) - 0.5) + 0.06 * sin(uv.y * 4.0 + t * 5.0);
  float m = 1.0 - smoothstep(-0.01, 0.01, edge - pgFront(t));

  vec4 base = mix(getFromColor(uv), getToColor(uv), m);

  vec3 far = pgLayer(q, t, 0.035 * sc, 1.7, 0.18, 0.5, 1.0);
  vec3 mid = pgLayer(q, t, 0.065 * sc, 2.3, 0.1, -0.35, 21.0);
  vec3 near = pgLayer(q, t, 0.12 * sc, 3.1, 0.22, 0.2, 47.0);

  base.rgb *= 1.0 - 0.12 * density * pgGust(uv.x, uv.y, t) - 0.18 * max(mid.z, near.z);

  // composited premultiplied so petals over a transparent picture keep their own alpha
  vec3 pm = base.rgb * base.a;
  float a = base.a;
  float fa = far.x * 0.85 * petalColor.a;
  pm = mix(pm, pgTint(far.y * 0.9), fa);
  a = fa + a * (1.0 - fa);
  float ma = mid.x * petalColor.a;
  pm = mix(pm, pgTint(mid.y), ma);
  a = ma + a * (1.0 - ma);
  float na = near.x * petalColor.a;
  pm = mix(pm, pgTint(near.y * 1.03), na);
  a = na + a * (1.0 - na);
  return vec4(pm / max(a, 1e-4), a);
}
