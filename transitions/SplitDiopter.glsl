// Author: gre
// License: MIT
// Description: A cinema split-diopter lens seam slides across the frame with one side razor sharp and the other in dreamy optical defocus, swapping focus onto the incoming image as the refracting glass edge sweeps past
// Tags: cinema, lens, blur, optical, diopter
// Preview: 0.45

// @range(0, 0.06) Optical defocus blur radius on the out-of-focus side
uniform float blurStrength; // = 0.026
// @range(0.02, 0.14) Width of the refracting half-lens seam
uniform float seamWidth; // = 0.06
// @range(-0.5, 0.5) Tilt angle of the split-diopter seam in radians
uniform float angle; // = 0.12

const float PI = 3.14159265359;

vec4 bokehFrom(vec2 uv, float radius) {
  vec4 acc = getFromColor(uv);
  vec2 aspect = vec2(1.0 / ratio, 1.0);
  for (int i = 0; i < 8; i++) {
    float a = float(i) * 2.39996323;
    float r = sqrt((float(i) + 1.0) / 8.0) * radius;
    vec2 offset = vec2(cos(a), sin(a)) * r * aspect;
    acc += getFromColor(clamp(uv + offset, 0.0, 1.0));
  }
  return acc / 9.0;
}

vec4 bokehTo(vec2 uv, float radius) {
  vec4 acc = getToColor(uv);
  vec2 aspect = vec2(1.0 / ratio, 1.0);
  for (int i = 0; i < 8; i++) {
    float a = float(i) * 2.39996323;
    float r = sqrt((float(i) + 1.0) / 8.0) * radius;
    vec2 offset = vec2(cos(a), sin(a)) * r * aspect;
    acc += getToColor(clamp(uv + offset, 0.0, 1.0));
  }
  return acc / 9.0;
}

vec4 transition(vec2 uv) {
  float env = sin(progress * PI);
  vec2 dir = vec2(cos(angle), sin(angle));
  float proj = dot(uv - 0.5, dir) + 0.5;

  float margin = 0.25 + seamWidth;
  float seamPos = mix(-margin, 1.0 + margin, progress);
  float d = proj - seamPos;

  float sNorm = d / max(seamWidth * 0.75, 0.005);
  float seamBand = exp(-sNorm * sNorm);
  vec2 refractShift = dir * (d / max(seamWidth, 0.01)) * seamBand * 0.018 * env;
  vec2 refractedUV = clamp(uv + refractShift, 0.0, 1.0);

  float fromBlur = blurStrength * smoothstep(0.0, 0.28, progress) * (0.45 + 0.55 * smoothstep(-seamWidth, seamWidth * 2.5, d));
  float toBlur = blurStrength * 0.65 * env * seamBand;

  vec4 fromCol = bokehFrom(refractedUV, fromBlur);
  vec4 toCol = bokehTo(refractedUV, toBlur);

  vec2 chromaOffset = dir * seamBand * 0.005 * env;
  float toR = getToColor(clamp(refractedUV + chromaOffset, 0.0, 1.0)).r;
  float toB = getToColor(clamp(refractedUV - chromaOffset, 0.0, 1.0)).b;
  toCol.r = mix(toCol.r, toR, seamBand * 0.55 * env);
  toCol.b = mix(toCol.b, toB, seamBand * 0.55 * env);

  float sideMix = smoothstep(seamWidth, -seamWidth, d);
  vec4 result = mix(fromCol, toCol, sideMix);

  float hNorm = (d - seamWidth * 0.12) / max(seamWidth * 0.28, 0.004);
  float shNorm = (d + seamWidth * 0.18) / max(seamWidth * 0.35, 0.004);
  float glassHighlight = exp(-hNorm * hNorm) * 0.16 * env;
  float glassShadow = exp(-shNorm * shNorm) * 0.10 * env;
  result.rgb = result.rgb * (1.0 - glassShadow) + vec3(0.96, 0.98, 1.0) * glassHighlight * result.a;

  return result;
}
