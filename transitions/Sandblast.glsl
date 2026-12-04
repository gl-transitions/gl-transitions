// Author: gre
// License: MIT
// Description: A jet of sand blasts across the outgoing picture in gusty streams: where the grains hit, the paint frosts to a pale scratched matte, then pits open and widen until they join, baring the incoming picture, which the jet leaves clean as it dies down
// Tags: sand, abrasion, texture, craft, reveal
// Preview: 0.45

// @range(0.0, 1.0) Amount of flying sand drawn over the picture
uniform float sand; // = 0.7
// @range(0.0, 1.0) How pale and matte the paint turns before it wears through
uniform float frost; // = 0.7
// @range(6.0, 30.0) Number of pits across the frame height
uniform float pits; // = 14.0
// @color Color of the blown sand
uniform vec4 sandColor; // = vec4(0.9, 0.76, 0.54, 1.0)

float sbHash(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * 0.1031);
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.x + p3.y) * p3.z);
}

float sbNoise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = p - i;
  f = f * f * (3.0 - 2.0 * f);
  return mix(mix(sbHash(i), sbHash(i + vec2(1.0, 0.0)), f.x),
             mix(sbHash(i + vec2(0.0, 1.0)), sbHash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// one motion-blurred grain per cell; each row has its own speed so no lattice shows
float sbGrains(vec2 q, float t, vec2 cells, float speed, float seed) {
  float row = floor(q.y * cells.y);
  float rh = sbHash(vec2(row, seed));
  vec2 c = vec2((q.x - t * speed * (0.7 + 0.6 * rh)) * cells.x + rh * 13.0, q.y * cells.y);
  vec2 id = floor(c);
  vec2 f = c - id;
  float h = sbHash(id + seed);
  float y0 = 0.3 + 0.4 * sbHash(id + seed + 3.1);
  float len = 0.35 + 0.5 * sbHash(id + seed + 7.7);
  float x0 = (1.0 - len) * h;
  float u = clamp((f.x - x0) / len, 0.0, 1.0);
  float along = smoothstep(0.0, 0.08, u) * (1.0 - smoothstep(0.85, 1.0, u));
  float across = 1.0 - smoothstep(0.12, 0.3, abs(f.y - y0));
  return step(0.45, sbHash(id + seed + 1.3)) * along * across * mix(0.3, 1.0, u);
}

vec4 transition(vec2 uv) {
  float p = progress;
  vec2 q = vec2(uv.x * ratio, uv.y);

  // gusts hit the frame in horizontal streams at different times, so the wear spreads band by band
  float band = sbNoise(vec2(q.x * 0.8 - p * 1.5, uv.y * 4.5)) * 0.7 + sbNoise(vec2(q.x * 2.2 - p * 3.0, uv.y * 12.0)) * 0.3;
  float f = clamp(0.25 * uv.x + 1.5 * (0.5 - band) + 0.38, 0.0, 1.0);
  float s = smoothstep(f * 0.45, f * 0.45 + 0.55, p);

  vec4 from = getFromColor(uv);
  vec4 to = getToColor(uv);

  float scratch = sbNoise(vec2(q.x * 6.0, uv.y * 140.0)) * 0.6 + sbHash(floor(q * vec2(90.0, 260.0))) * 0.4;
  float matte = frost * smoothstep(0.02, 0.4, s) * (0.75 + 0.25 * scratch);
  float l = dot(from.rgb, vec3(0.3, 0.59, 0.11));
  vec3 frosted = mix(vec3(0.5 + 0.45 * l), sandColor.rgb, 0.18 * sandColor.a) + (scratch - 0.5) * 0.12;
  vec3 old = mix(from.rgb, frosted, matte);

  vec2 c = q * pits;
  vec2 ci = floor(c);
  float rag = 0.8 + 0.4 * sbNoise(c * 3.0 + 7.0);
  float d = 9.0;
  for (int j = -1; j <= 1; j++) {
    for (int i = -1; i <= 1; i++) {
      vec2 id = ci + vec2(float(i), float(j));
      vec2 o = id + 0.2 + 0.6 * vec2(sbHash(id + 0.5), sbHash(id + 9.1));
      float onset = 0.25 + 0.55 * sbHash(id + 4.7);
      float r = 1.1 * pow(smoothstep(onset, 1.0, s), 0.7) + 0.5 * smoothstep(0.85, 1.0, s);
      d = min(d, length(c - o) * rag - r);
    }
  }
  float through = 1.0 - smoothstep(-0.06, 0.0, d);
  // the paint's thickness shades the bared picture just inside the pit and chips pale just outside it
  float shade = smoothstep(-0.22, 0.0, d) * through * (1.0 - smoothstep(0.8, 1.0, s));
  float chip = (1.0 - smoothstep(0.0, 0.12, d)) * (1.0 - through) * smoothstep(0.2, 0.3, s);
  vec3 bare = to.rgb * (1.0 - 0.45 * shade);
  old = mix(old, vec3(1.0), 0.3 * chip);

  float act = smoothstep(0.0, 0.12, s) * (1.0 - smoothstep(0.6, 1.0, s));
  bare = mix(bare, sandColor.rgb, 0.12 * act * sandColor.a);
  vec3 col = mix(old, bare, through);
  float a = mix(from.a, to.a, through);

  float g1 = sbGrains(q, p, vec2(4.0, 60.0), 9.0, 1.0);
  float g2 = sbGrains(q, p, vec2(2.5, 32.0), 6.0, 17.0);
  float grains = max(g1, g2);
  float stream = sbNoise(vec2(q.x * 2.5 - p * 30.0, uv.y * 50.0));
  float sa = clamp(act * sand * (0.4 * stream + grains), 0.0, 1.0) * sandColor.a;
  vec3 sc = sandColor.rgb * (0.8 + 0.3 * grains);

  float outA = sa + a * (1.0 - sa);
  vec3 outC = (sc * sa + col * a * (1.0 - sa)) / max(outA, 1e-4);
  return vec4(outC, outA);
}
