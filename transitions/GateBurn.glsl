// Author: gre
// License: MIT
// Description: The outgoing frame sticks in the projector gate and the lamp melts it: the film browns, glossy blisters swell and bend the picture, then pop into holes with a charred, glowing lip that run together in a lacy, bubbling front, the lamp glaring white along their edges as the incoming picture shows through
// Tags: film, projector, heat, melt, burn, retro
// Preview: 0.45

// @range(0.5, 1.5) Size of the blisters
uniform float bubbleSize; // = 1.0
// @color Glow of the melting edge
uniform vec4 glowColor; // = vec4(1.0, 0.55, 0.15, 1.0)

vec2 gbHash2(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.103, 0.0973));
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.xx + p3.yz) * p3.zy);
}

float gbHash(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * 0.1031);
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.x + p3.y) * p3.z);
}

float gbNoise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = p - i;
  f = f * f * (3.0 - 2.0 * f);
  return mix(mix(gbHash(i), gbHash(i + vec2(1.0, 0.0)), f.x),
             mix(gbHash(i + vec2(0.0, 1.0)), gbHash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// the lamp heats the film unevenly, so the melt runs out in lobes instead of a circle
float gbReach(vec2 p, vec2 C, float dmax) {
  float l = length(p - C);
  float w = gbNoise(p * 2.2 + 4.0) + 0.5 * gbNoise(p * 5.0 - 2.0) - 0.75;
  return clamp((l + 0.4 * w * min(1.0, l * 4.0)) / dmax, 0.0, 1.0);
}

vec4 transition(vec2 uv) {
  vec2 q = (uv - 0.5) * vec2(ratio, 1.0);
  vec2 C = vec2(0.06 * ratio, 0.05);
  float dmax = length(vec2(0.5 * ratio + abs(C.x), 0.5 + abs(C.y)));
  float s = 0.075 * bubbleSize;
  vec2 g = q / s;
  vec2 gi = floor(g);

  float reach = gbReach(q, C, dmax);
  float tt = 0.1 + 0.68 * reach;
  float hole = 10.0;
  float dome = 0.0;
  vec2 domeN = vec2(0.0);
  for (int j = -1; j <= 1; j++) {
    for (int i = -1; i <= 1; i++) {
      vec2 cid = gi + vec2(float(i), float(j));
      vec2 c = cid + 0.5 + (gbHash2(cid) - 0.5) * 0.6;
      // part of the pop order is random so holes also open ahead of the front and the edge turns lacy
      float t0 = 0.1 + 0.68 * gbReach(c * s, C, dmax) + 0.12 * gbHash(cid + 7.3);
      float a = (progress - t0) / 0.12;
      float d = length(g - c);
      float hb = gbHash(cid + 2.1);
      float rb = (0.5 + 0.5 * hb) * smoothstep(-1.0, 0.0, a) * step(0.5, hb);
      // 1.15 cells covers the jittered cell yet never reaches past the 3x3 search
      hole = min(hole, d - 1.15 * smoothstep(0.0, 1.0, a) + 4.0 * (1.0 - smoothstep(-0.5, 0.0, a)));
      float k = (1.0 - smoothstep(rb - 0.06, rb, d)) * smoothstep(0.15, 0.5, rb) * (1.0 - smoothstep(-0.15, 0.0, a));
      dome += k;
      domeN += k * (g - c) / max(rb, 0.001);
    }
  }
  domeN /= max(dome, 0.001);
  dome = min(dome, 1.0);
  // trailing fronts from the same heat field: one wipes the thin seams left between merged holes,
  // the other eats the last shreds so the frame always clears
  hole = min(hole * s, 0.5 * (tt + 0.16 - progress));
  hole = min(hole, (0.6 * reach + 0.3 - 0.95 * smoothstep(0.35, 1.0, progress)) * dmax);

  float r2 = min(dot(domeN, domeN), 1.0);
  float nz = sqrt(1.0 - r2);
  vec2 uvd = uv - domeN * dome * (1.0 - nz) * 0.5 * s / vec2(ratio, 1.0);
  vec4 a = getFromColor(1.0 - abs(1.0 - abs(uvd)));
  float heat = smoothstep(0.0, 0.12, progress) * smoothstep(tt - 0.3, tt + 0.05, progress);
  float lum = dot(a.rgb, vec3(0.299, 0.587, 0.114));
  a.rgb = mix(a.rgb, lum * vec3(1.2, 0.88, 0.55), 0.6 * heat);
  float scorch = (1.0 - smoothstep(0.0, 0.035, hole)) * smoothstep(0.0, 0.1, progress);
  a.rgb = mix(a.rgb, a.rgb * vec3(0.45, 0.28, 0.14), scorch);
  float lit = dot(vec3(domeN * vec2(-1.0, 1.0), nz), vec3(0.45, 0.55, 0.7));
  float spec = pow(max(lit, 0.0), 24.0);
  a.rgb *= mix(vec3(1.0), vec3(1.0, 0.82, 0.6) * (0.85 + 0.3 * lit), dome);
  a.rgb += dome * spec * 0.4;

  vec4 b = getToColor(uv);
  float fade = 1.0 - smoothstep(0.75, 1.0, progress);
  // the bare lamp floods each fresh hole, then the screen adapts and the picture comes through
  float fresh = 1.0 - smoothstep(0.0, 0.1, progress - tt - 0.05);
  float glare = max(exp(min(hole, 0.0) / 0.01) * (1.0 - smoothstep(0.05, 0.2, progress - tt)), fresh) * fade;
  b.rgb = mix(b.rgb, vec3(1.0, 0.96, 0.88), 0.9 * glare);

  float film = smoothstep(-0.0015, 0.0015, hole);
  vec4 c = mix(b, a, film);
  float lip = (1.0 - smoothstep(0.002, 0.008, abs(hole - 0.005))) * fade;
  c.rgb = mix(c.rgb, vec3(0.1, 0.05, 0.02), lip * film);
  float glow = clamp(exp(-max(hole / 0.004, -hole / 0.0015)) * glowColor.a * fade, 0.0, 1.0);
  float outA = mix(c.a, 1.0, glow);
  c.rgb = mix(c.rgb, glowColor.rgb, glow / max(outA, 1e-4));
  c.a = outA;
  return c;
}
