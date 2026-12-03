// Author: gre
// License: MIT
// Description: Quantizes the image into a 4-shade olive-green handheld dot-matrix LCD grid with pixel-gap shadows, sweeps in the next frame by scanline, and restores full color
// Tags: retro, pixel, lcd, dither, scanline
// Preview: 0.45

// @range(24, 140) Vertical resolution of the dot-matrix LCD grid
uniform float pixelCount; // = 64.0
// @color Darkest olive LCD ink shade
uniform vec4 darkShade; // = vec4(0.06, 0.22, 0.06, 1.0)
// @color Lightest olive LCD background shade
uniform vec4 lightShade; // = vec4(0.61, 0.74, 0.06, 1.0)

vec4 transition(vec2 uv) {
  float lcdEnv = smoothstep(0.0, 0.28, progress) * smoothstep(1.0, 0.72, progress);

  vec2 grid = vec2(pixelCount * ratio, pixelCount);
  vec2 cell = floor(uv * grid);
  vec2 cellUv = fract(uv * grid);
  vec2 pUv = clamp((cell + 0.5) / grid, 0.0, 1.0);

  float rowNorm = 1.0 - (cell.y + 0.5) / grid.y;
  float scanPos = rowNorm + (cell.x / grid.x) / grid.y;
  float wipeFront = mix(-0.04, 1.04, smoothstep(0.20, 0.80, progress));
  float swapMask = smoothstep(scanPos - 0.012, scanPos + 0.012, wipeFront);

  vec4 fromFull = getFromColor(uv);
  vec4 toFull = getToColor(uv);
  vec4 fullCol = mix(fromFull, toFull, swapMask);

  vec4 fromPix = getFromColor(pUv);
  vec4 toPix = getToColor(pUv);
  vec4 pixCol = mix(fromPix, toPix, swapMask);

  // 2x2 ordered Bayer dither before 4-level luminance quantization
  float bx = mod(cell.x, 2.0);
  float by = mod(cell.y, 2.0);
  float bayer = (bx * 2.0 + by * 3.0 - bx * by * 4.0) * 0.25 - 0.375;

  float luma = dot(pixCol.rgb, vec3(0.299, 0.587, 0.114));
  float shade = floor(clamp(luma + bayer * 0.16, 0.0, 0.999) * 4.0) / 3.0;
  vec3 lcdRgb = mix(darkShade.rgb, lightShade.rgb, shade);

  float pixelBody = smoothstep(0.06, 0.14, cellUv.x)
                  * smoothstep(0.06, 0.14, cellUv.y)
                  * smoothstep(0.98, 0.90, cellUv.x)
                  * smoothstep(0.98, 0.90, cellUv.y);
  float innerShadow = smoothstep(0.10, 0.26, cellUv.x) * smoothstep(0.90, 0.74, cellUv.y);
  vec3 substrate = mix(lightShade.rgb * 0.85, darkShade.rgb, 0.14);
  lcdRgb = mix(substrate, lcdRgb * mix(0.86, 1.0, innerShadow), pixelBody);

  vec3 finalRgb = mix(fullCol.rgb, lcdRgb, lcdEnv);
  float finalAlpha = mix(fullCol.a, pixCol.a, lcdEnv);
  return vec4(finalRgb, finalAlpha);
}
