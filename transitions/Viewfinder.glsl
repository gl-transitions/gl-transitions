// Author: gre
// License: MIT
// Description: Classic SLR camera viewfinder overlays appear as the central split-prism shifts out of alignment and snaps sharply into focus on the incoming image before the HUD fades away
// Tags: camera, viewfinder, cinema, focus, optical
// Preview: 0.34

// @range(0.08, 0.24) Radius of the central split-prism focusing circle
uniform float prismRadius; // = 0.14
// @range(0.01, 0.08) Maximum horizontal misalignment inside the split-prism
uniform float prismShift; // = 0.042
// @color Color of the viewfinder focusing marks and reticle
uniform vec4 hudColor; // = vec4(0.95, 0.97, 0.92, 1.0)
// @param Point the viewfinder is centered on: (0, 0) is the bottom left, (1, 1) the top right
uniform vec2 center; // = vec2(0.5, 0.5)

vec4 softSample(vec2 uv, float radius, float cutMix) {
  vec4 acc = mix(getFromColor(uv), getToColor(uv), cutMix);
  vec2 aspect = vec2(1.0 / ratio, 1.0);
  for (int i = 0; i < 6; i++) {
    float a = float(i) * 1.04719755;
    vec2 off = vec2(cos(a), sin(a)) * radius * aspect;
    vec2 suv = clamp(uv + off, 0.0, 1.0);
    acc += mix(getFromColor(suv), getToColor(suv), cutMix);
  }
  return acc / 7.0;
}

vec4 transition(vec2 uv) {
  float hudEnv = smoothstep(0.0, 0.14, progress) * smoothstep(1.0, 0.86, progress);

  float misalign = smoothstep(0.0, 0.38, progress) * (1.0 - smoothstep(0.56, 0.74, progress));
  float focusLock = smoothstep(0.68, 0.76, progress) * smoothstep(0.95, 0.82, progress);

  vec2 centered = (uv - center) * vec2(ratio, 1.0);
  float r = length(centered);
  float collarOuter = prismRadius * 1.42;

  float inPrism = smoothstep(prismRadius + 0.003, prismRadius - 0.003, r);
  float inCollar = smoothstep(collarOuter + 0.003, collarOuter - 0.003, r) * (1.0 - inPrism);

  float halfSign = uv.y >= center.y ? 1.0 : -1.0;
  vec2 prismOffset = vec2(halfSign * prismShift * misalign * inPrism, 0.0);
  vec2 sampleUV = clamp(uv + prismOffset, 0.0, 1.0);

  float cutMix = smoothstep(0.42, 0.54, progress);
  float outerBlur = 0.014 * misalign * (1.0 - inPrism * 0.7);
  vec4 base = softSample(sampleUV, outerBlur, cutMix);

  vec2 microCell = fract(centered * 85.0) - 0.5;
  float microDiamond = smoothstep(0.32, 0.18, abs(microCell.x) + abs(microCell.y));
  float microShimmer = inCollar * misalign * (microDiamond - 0.5) * 0.22;
  vec3 col = base.rgb * (1.0 + microShimmer);

  // as dark at the farthest corner wherever the center is
  vec2 far = max(center, 1.0 - center);
  float vig = 1.0 - 0.13 * dot(uv - center, uv - center) / dot(far, far) * 2.2 * hudEnv;
  col *= vig;

  // where the point is in the viewfinder's own frame
  vec2 view = uv - center + 0.5;
  float thirdsX = smoothstep(0.0022, 0.0005, min(abs(view.x - 0.3333), abs(view.x - 0.6667)));
  float thirdsY = smoothstep(0.0022, 0.0005, min(abs(view.y - 0.3333), abs(view.y - 0.6667)));
  float gridMask = max(thirdsX, thirdsY) * 0.22;

  vec2 corner = abs(uv - center);
  float bracketBox = step(0.32, max(corner.x, corner.y)) * step(max(corner.x, corner.y), 0.43);
  float bracketArmH = smoothstep(0.0035, 0.001, abs(corner.y - 0.42)) * step(0.34, corner.x) * step(corner.x, 0.42);
  float bracketArmV = smoothstep(0.0035, 0.001, abs(corner.x - 0.42)) * step(0.34, corner.y) * step(corner.y, 0.42);
  float cornerBrackets = max(bracketArmH, bracketArmV) * bracketBox * 0.85;

  float innerRing = smoothstep(0.0032, 0.001, abs(r - prismRadius)) * 0.85;
  float outerRing = smoothstep(0.0028, 0.0008, abs(r - collarOuter)) * 0.55;
  float splitLine = smoothstep(0.0022, 0.0006, abs(centered.y)) * inPrism * 0.65;

  float hudMask = clamp(max(max(gridMask, cornerBrackets), max(max(innerRing, outerRing), splitLine)), 0.0, 1.0);
  col = mix(col, hudColor.rgb, hudMask * hudEnv * base.a);

  float lockDot = smoothstep(0.014, 0.009, length((view - vec2(0.86, 0.12)) * vec2(ratio, 1.0)));
  col = mix(col, vec3(0.25, 0.95, 0.45), lockDot * focusLock * base.a);

  return vec4(col, base.a);
}
