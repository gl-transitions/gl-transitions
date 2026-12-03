// Author: gre
// License: MIT
// Description: Dissolves both images into vibrant pointillist dabbed paint dots of pure hues on warm woven canvas that swirl and regroup into the incoming photograph
// Tags: art, pointillism, painting, dots, canvas, artistic
// Preview: 0.5

// @range(25, 140) Density of the pointillist paint dabs
uniform float dotScale; // = 62.0
// @range(0, 1.2) Swirl drift of the paint dabs mid-transition
uniform float swirl; // = 0.35
// @color Warm woven canvas color visible between dabs
uniform vec4 canvasColor; // = vec4(0.95, 0.92, 0.84, 1.0)

vec2 hash22(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.xx + p3.yz) * p3.zy);
}

vec4 transition(vec2 uv) {
  float env = smoothstep(0.0, 0.28, progress) * smoothstep(1.0, 0.72, progress);
  float morph = smoothstep(0.22, 0.78, progress);

  vec4 baseCol = mix(getFromColor(uv), getToColor(uv), morph);

  vec2 grid = vec2(dotScale * ratio, dotScale);
  vec2 swirlShift = vec2(
    sin(uv.y * 6.28318 + progress * 6.28318),
    cos(uv.x * 6.28318 - progress * 6.28318)
  ) * swirl * env * 1.4;

  vec2 sp = uv * grid + swirlShift;
  vec2 baseCell = floor(sp);
  vec2 local = fract(sp);

  float bestDist = 10.0;
  vec2 bestSite = vec2(0.0);
  vec2 bestRand = vec2(0.0);

  for (int y = -1; y <= 1; y++) {
    for (int x = -1; x <= 1; x++) {
      vec2 neighbor = vec2(float(x), float(y));
      vec2 cell = baseCell + neighbor;
      vec2 rnd = hash22(cell);
      vec2 site = neighbor + 0.18 + 0.64 * rnd;
      vec2 diff = local - site;

      float ang = rnd.x * 6.28318;
      float ca = cos(ang);
      float sa = sin(ang);
      vec2 rotDiff = vec2(ca * diff.x - sa * diff.y, sa * diff.x + ca * diff.y);
      rotDiff.x *= 1.35;

      float d = length(rotDiff);
      if (d < bestDist) {
        bestDist = d;
        bestSite = cell + 0.18 + 0.64 * rnd;
        bestRand = rnd;
      }
    }
  }

  vec2 dabUv = clamp((bestSite - swirlShift) / grid, 0.0, 1.0);
  float cellMorph = smoothstep(0.14, 0.86, progress + (bestRand.x - 0.5) * 0.30);
  vec4 dabCol = mix(getFromColor(dabUv), getToColor(dabUv), cellMorph);

  float luma = dot(dabCol.rgb, vec3(0.299, 0.587, 0.114));
  vec3 pureHue = mix(vec3(luma), dabCol.rgb, 1.48);
  vec3 hueSplit = vec3(bestRand.x - 0.5, bestRand.y - 0.5, fract(bestRand.x + bestRand.y) - 0.5) * 0.18;
  pureHue = clamp(pureHue + hueSplit, 0.0, 1.0);

  float dabMask = smoothstep(0.58, 0.24, bestDist);
  float weave = 0.96 + 0.04 * sin(uv.x * 260.0 * ratio) * sin(uv.y * 260.0);
  vec3 paintRgb = mix(canvasColor.rgb * weave, pureHue, dabMask);

  vec3 finalRgb = mix(baseCol.rgb, paintRgb, env);
  float finalAlpha = mix(baseCol.a, dabCol.a, env);
  return vec4(finalRgb, finalAlpha);
}
