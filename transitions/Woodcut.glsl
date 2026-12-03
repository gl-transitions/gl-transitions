// Author: gre
// License: MIT
// Description: Carves the outgoing image into bold black-and-cream linocut gouge strokes following image contours, morphs into the incoming woodcut, and floods back with full color
// Tags: art, woodcut, linocut, print, engraving, monochrome
// Preview: 0.5

// @range(20, 120) Density of the carved woodblock gouge strokes
uniform float carveDensity; // = 54.0
// @color Ink color for the carved woodblock shadows
uniform vec4 inkColor; // = vec4(0.08, 0.06, 0.05, 1.0)
// @color Paper color for the carved highlights
uniform vec4 paperColor; // = vec4(0.95, 0.91, 0.82, 1.0)

float hash21(vec2 p) {
  p = fract(p * vec2(127.1, 311.7));
  p += dot(p, p + 34.5);
  return fract(p.x * p.y);
}

float valueNoise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = fract(p);
  f = f * f * (3.0 - 2.0 * f);
  float a = hash21(i);
  float b = hash21(i + vec2(1.0, 0.0));
  float c = hash21(i + vec2(0.0, 1.0));
  float d = hash21(i + vec2(1.0, 1.0));
  return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float luma(vec3 c) {
  return dot(c, vec3(0.299, 0.587, 0.114));
}

vec4 transition(vec2 uv) {
  float env = smoothstep(0.0, 0.30, progress) * smoothstep(1.0, 0.70, progress);
  float morph = smoothstep(0.24, 0.76, progress);

  vec4 cC = mix(getFromColor(uv), getToColor(uv), morph);
  float eps = 0.008;
  float lC = luma(cC.rgb);
  float lR = luma(mix(getFromColor(clamp(uv + vec2(eps, 0.0), 0.0, 1.0)).rgb,
                      getToColor(clamp(uv + vec2(eps, 0.0), 0.0, 1.0)).rgb, morph));
  float lU = luma(mix(getFromColor(clamp(uv + vec2(0.0, eps), 0.0, 1.0)).rgb,
                      getToColor(clamp(uv + vec2(0.0, eps), 0.0, 1.0)).rgb, morph));

  // Smoothly fall back to a diagonal cut on flat areas so minor backend gradient noise cannot flip stroke direction
  vec2 grad = vec2(lR - lC, lU - lC);
  vec2 rawTan = vec2(-grad.y, grad.x);
  float gLen = length(rawTan);
  vec2 gradTan = rawTan / max(gLen, 0.0001);
  vec2 tangent = normalize(mix(vec2(0.866, 0.5), gradTan, smoothstep(0.02, 0.08, gLen)));
  vec2 normal = vec2(-tangent.y, tangent.x);

  vec2 p = uv * vec2(ratio, 1.0);
  float grain = valueNoise(p * 16.0);
  float across = dot(p, normal) * carveDensity;
  float along = dot(p, tangent) * carveDensity * 0.16;

  float strokeWave = 0.5 + 0.5 * sin(across + sin(along * 2.4 + grain * 3.8) * 0.65);
  float chiselDash = 0.70 + 0.30 * sin(along * 3.6 + grain * 5.5);
  float gouge = strokeWave * chiselDash;

  float paperMask = smoothstep(0.95 - lC * 1.15, 1.10 - lC * 1.15, gouge);
  float contourInk = smoothstep(0.05, 0.20, length(grad));
  paperMask *= (1.0 - contourInk * 0.85);

  vec3 woodRgb = mix(inkColor.rgb, paperColor.rgb * (0.96 + 0.06 * grain), paperMask);
  return vec4(mix(cC.rgb, woodRgb, env), cC.a);
}
