// Author: gre
// License: MIT
// Description: Separates the image into grainy fluorescent pink, teal, and yellow soy-ink offset plates that drift out of registration, swap to the incoming plates, and snap back together
// Tags: print, offset, halftone, retro, color
// Preview: 0.48

// @range(0.01, 0.12) Maximum registration offset between the three ink plates
uniform float misregister; // = 0.045
// @range(0, 0.6) Stochastic soy-ink grain intensity on each plate
uniform float grain; // = 0.22
// @color Paper stock color underneath the overprinted inks
uniform vec4 paperColor; // = vec4(0.97, 0.95, 0.90, 1.0)

float hash21(vec2 p) {
  p = fract(p * vec2(234.34, 435.345));
  p += dot(p, p + 34.23);
  return fract(p.x * p.y);
}

vec4 transition(vec2 uv) {
  float bell = 4.0 * progress * (1.0 - progress);
  float env = bell * (0.75 + 0.25 * bell);
  vec4 baseCol = mix(getFromColor(uv), getToColor(uv), smoothstep(0.34, 0.66, progress));

  float swapP = smoothstep(0.24, 0.58, progress);
  float swapT = smoothstep(0.34, 0.68, progress);
  float swapY = smoothstep(0.44, 0.78, progress);

  vec2 aspect = vec2(1.0 / ratio, 1.0);
  vec2 offP = vec2(0.92, 0.39) * misregister * env * aspect;
  vec2 offT = vec2(-0.80, 0.60) * misregister * env * aspect;
  vec2 offY = vec2(-0.12, -0.99) * misregister * env * aspect;

  vec2 uvP = clamp(uv + offP, 0.0, 1.0);
  vec2 uvT = clamp(uv + offT, 0.0, 1.0);
  vec2 uvY = clamp(uv + offY, 0.0, 1.0);

  vec4 cP = mix(getFromColor(uvP), getToColor(uvP), swapP);
  vec4 cT = mix(getFromColor(uvT), getToColor(uvT), swapT);
  vec4 cY = mix(getFromColor(uvY), getToColor(uvY), swapY);

  float gP = hash21(floor(uvP * 320.0));
  float gT = hash21(floor(uvT * 320.0 + 19.7));
  float gY = hash21(floor(uvY * 320.0 + 53.3));

  float dP = clamp(1.0 - cP.g + (gP - 0.5) * grain, 0.0, 1.0);
  float dT = clamp(1.0 - cT.r + (gT - 0.5) * grain, 0.0, 1.0);
  float dY = clamp(1.0 - cY.b + (gY - 0.5) * grain, 0.0, 1.0);

  vec3 printRgb = paperColor.rgb;
  printRgb *= mix(vec3(1.0), vec3(1.0, 0.16, 0.56), dP * 0.92);
  printRgb *= mix(vec3(1.0), vec3(0.0, 0.72, 0.68), dT * 0.92);
  printRgb *= mix(vec3(1.0), vec3(1.0, 0.88, 0.08), dY * 0.88);

  vec3 finalRgb = mix(baseCol.rgb, printRgb, env);
  float finalAlpha = mix(baseCol.a, (cP.a + cT.a + cY.a) / 3.0, env);
  return vec4(finalRgb, finalAlpha);
}
