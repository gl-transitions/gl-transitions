// Author: gre
// License: MIT
// Description: Breaks the image down into fine pen-and-ink stipple dots on warm paper that scatter and regroup into the incoming image's stippling before full tone fills back in
// Tags: art, stipple, ink, dissolve, illustration, print
// Preview: 0.5

// @range(50, 220) Density of the pen-and-ink stipple dot grid
uniform float stippleDensity; // = 110.0
// @color Ink color for the stipple dots
uniform vec4 inkColor; // = vec4(0.10, 0.08, 0.07, 1.0)
// @color Warm paper background color
uniform vec4 paperColor; // = vec4(0.96, 0.93, 0.86, 1.0)

float hash21(vec2 p) {
  p = fract(p * vec2(123.34, 456.21));
  p += dot(p, p + 45.32);
  return fract(p.x * p.y);
}

vec2 hash22(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.xx + p3.yz) * p3.zy);
}

vec4 transition(vec2 uv) {
  float env = smoothstep(0.0, 0.28, progress) * smoothstep(1.0, 0.72, progress);
  float morph = smoothstep(0.24, 0.76, progress);
  float bell = 4.0 * progress * (1.0 - progress);
  float scatterEnv = bell * bell;

  vec4 baseCol = mix(getFromColor(uv), getToColor(uv), morph);
  vec2 grid = vec2(stippleDensity * ratio, stippleDensity);

  vec2 p1 = uv * grid;
  vec2 cell1 = floor(p1);
  vec2 local1 = fract(p1);
  vec2 h1 = hash22(cell1);
  vec2 center1 = 0.22 + 0.56 * h1 + (h1 - 0.5) * 0.72 * scatterEnv;
  float d1 = length(local1 - center1);

  vec2 cellUv1 = clamp((cell1 + 0.5) / grid, 0.0, 1.0);
  vec3 c1 = mix(getFromColor(cellUv1).rgb, getToColor(cellUv1).rgb, morph);
  float dark1 = 1.0 - dot(c1, vec3(0.299, 0.587, 0.114));
  float r1 = mix(0.0, 0.44, smoothstep(0.06, 0.92, dark1));
  float active1 = step(fract(h1.x * 19.3 + h1.y * 7.1), dark1 * 1.15);
  float ink1 = smoothstep(r1 + 0.08, r1 - 0.04, d1) * active1;

  // Second coarser stipple layer enriches deep shadow density
  vec2 p2 = uv * grid * 0.66 + vec2(13.7, 29.1);
  vec2 cell2 = floor(p2);
  vec2 local2 = fract(p2);
  vec2 h2 = hash22(cell2 + 41.0);
  vec2 center2 = 0.24 + 0.52 * h2 - (h2 - 0.5) * 0.62 * scatterEnv;
  float d2 = length(local2 - center2);

  float dark2 = 1.0 - dot(baseCol.rgb, vec3(0.299, 0.587, 0.114));
  float r2 = mix(0.0, 0.40, smoothstep(0.24, 0.95, dark2));
  float active2 = step(fract(h2.x * 11.7 + h2.y * 23.3), dark2 * 0.95);
  float ink2 = smoothstep(r2 + 0.08, r2 - 0.04, d2) * active2;

  float inkMask = clamp(max(ink1, ink2), 0.0, 1.0);
  float paperGrain = 0.97 + 0.04 * hash21(floor(uv * 280.0));
  vec3 stippleRgb = mix(paperColor.rgb * paperGrain, inkColor.rgb, inkMask);

  return vec4(mix(baseCol.rgb, stippleRgb, env), baseCol.a);
}
