// Author: gre
// License: MIT
// Description: Horizontal depth slices slide sideways at distinct parallax speeds with crisp drop shadows between layers, carrying the outgoing image off while the incoming slices glide into alignment
// Tags: parallax, slices, layers, motion, slide
// Preview: 0.42

// @range(3, 14) Number of horizontal parallax slices
uniform float slices; // = 6.0
// @range(0, 0.8) Darkness of inter-layer drop shadows
uniform float shadowStrength; // = 0.45
// @range(0, 1) Speed contrast between foreground and background slices
uniform float depthSpread; // = 0.75

const float PI = 3.14159265359;

float sliceDepth(float idx) {
  float h = fract(sin(idx * 12.9898 + 4.1414) * 43758.5453);
  float wave = 0.5 + 0.5 * sin(idx * 2.1 + 0.6);
  return mix(0.5, mix(h, wave, 0.45), depthSpread);
}

float sliceProgress(float depth) {
  float duration = mix(0.84, 0.50, depth);
  float delay = (1.0 - duration) * 0.5 * (1.0 - depth);
  float p = clamp((progress - delay) / duration, 0.0, 1.0);
  return p * p * (3.0 - 2.0 * p);
}

vec4 transition(vec2 uv) {
  float yScaled = uv.y * slices;
  float idx = floor(yScaled);
  float localY = fract(yScaled);

  float depth = sliceDepth(idx);
  float e = sliceProgress(depth);

  float seamX = mix(1.002, -0.002, e);
  float isIncoming = smoothstep(seamX - 0.001, seamX + 0.001, uv.x);

  vec2 fromUV = vec2(clamp(uv.x + e, 0.0, 1.0), uv.y);
  vec2 toUV = vec2(clamp(uv.x - (1.0 - e), 0.0, 1.0), uv.y);
  vec4 col = mix(getFromColor(fromUV), getToColor(toUV), isIncoming);

  float depthAbove = sliceDepth(min(idx + 1.0, slices - 1.0));
  float depthBelow = sliceDepth(max(idx - 1.0, 0.0));
  float eAbove = sliceProgress(depthAbove);
  float eBelow = sliceProgress(depthBelow);

  float motionEnv = sin(progress * PI);
  float topCaster = max(depthAbove - depth, 0.0) * step(idx, slices - 1.5);
  float botCaster = max(depthBelow - depth, 0.0) * step(0.5, idx);

  float topShadow = exp(-(1.0 - localY) * 7.5) * topCaster * max(sin(e * PI), sin(eAbove * PI));
  float botShadow = exp(-localY * 7.5) * botCaster * max(sin(e * PI), sin(eBelow * PI));

  float seamShadow = exp(-max(seamX - uv.x, 0.0) * 18.0) * (1.0 - isIncoming) * sin(e * PI) * 0.45;

  float totalShadow = clamp((topShadow + botShadow) * 1.4 + seamShadow, 0.0, 0.85) * shadowStrength * motionEnv;
  col.rgb *= (1.0 - totalShadow);

  return col;
}
