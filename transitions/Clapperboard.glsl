// Author: gre
// License: MIT
// Description: A classic black-and-white diagonal-striped cinema clapperboard bar snaps shut from the top edge onto the bottom bar, triggering a crisp white sync flash at impact, and swings back open to reveal the incoming image
// Tags: cinema, clapperboard, flash, mechanical, film
// Preview: 0.36

// @range(4, 16) Number of diagonal stripes across the clapper bars
uniform float stripes; // = 8.0
// @range(0, 1) Brightness of the white sync flash at impact
uniform float flashIntensity; // = 0.85

float stripePattern(float x, float y, float dir) {
  float v = fract((x + y * dir) * stripes);
  return smoothstep(0.46, 0.50, v) - smoothstep(0.96, 1.0, v);
}

vec4 transition(vec2 uv) {
  float slateEnter = smoothstep(0.0, 0.28, progress);
  float slateExit = smoothstep(0.68, 0.98, progress);
  float slateVis = slateEnter * (1.0 - slateExit);

  float stickEnter = smoothstep(0.0, 0.22, progress);
  float stickExit = smoothstep(0.70, 0.98, progress);
  float stickVis = stickEnter * (1.0 - stickExit);

  float closeT = smoothstep(0.18, 0.48, progress);
  float closeSnap = closeT * closeT * closeT;
  float openT = smoothstep(0.54, 0.82, progress);
  float openAngle = mix(0.62, 0.0, closeSnap) + openT * 0.75;

  float impactAge = max(progress - 0.48, 0.0);
  float joltEnv = smoothstep(0.47, 0.49, progress) * exp(-impactAge * 26.0) * smoothstep(1.0, 0.85, progress);
  float jolt = sin(impactAge * 75.0) * 0.012 * joltEnv;

  vec2 sampleUV = clamp(uv + vec2(0.0, jolt), 0.0, 1.0);
  float cutMix = smoothstep(0.47, 0.53, progress);
  vec4 base = mix(getFromColor(sampleUV), getToColor(sampleUV), cutMix);

  float barH = 0.085;
  float barY = mix(-0.18, 0.48, slateVis) + jolt;
  float topPivotY = mix(1.18, 0.48 + barH, stickVis) + jolt;

  float slateMask = smoothstep(barY + 0.004, barY - 0.004, uv.y);
  float botBarMask = smoothstep(barY - 0.004, barY + 0.004, uv.y)
    * smoothstep(barY + barH + 0.004, barY + barH - 0.004, uv.y);

  float slateLocalY = barY - uv.y;
  float chalkLine = smoothstep(0.004, 0.0, abs(fract(slateLocalY * 7.0) - 0.5))
    * step(0.05, slateLocalY) * step(0.08, uv.x) * step(uv.x, 0.92);
  vec3 slateCol = vec3(0.07, 0.075, 0.085) + vec3(0.18) * chalkLine;

  float botStripes = stripePattern(uv.x * ratio * 0.6, uv.y - barY, -0.65);
  float botBevel = 0.92 + 0.08 * smoothstep(barY, barY + barH, uv.y);
  vec3 botBarCol = mix(vec3(0.06), vec3(0.95), botStripes) * botBevel;

  // Rotate top clapper stick around its left hinge in aspect-corrected space
  vec2 p = vec2(uv.x * ratio, uv.y) - vec2(0.0, topPivotY);
  float c = cos(openAngle);
  float s = sin(openAngle);
  vec2 localTop = vec2(c * p.x + s * p.y, -s * p.x + c * p.y);

  float topBarMask = smoothstep(-0.004, 0.004, localTop.y)
    * smoothstep(barH + 0.004, barH - 0.004, localTop.y)
    * smoothstep(-0.004, 0.004, localTop.x);

  float topStripes = stripePattern(localTop.x * 0.6, localTop.y, 0.65);
  float topBevel = 0.92 + 0.08 * smoothstep(0.0, barH, localTop.y);
  vec3 topBarCol = mix(vec3(0.06), vec3(0.95), topStripes) * topBevel;

  float hingeDist = length(p - vec2(0.055, barH * 0.5));
  float boltMask = smoothstep(0.022, 0.017, hingeDist) * topBarMask;
  topBarCol = mix(topBarCol, vec3(0.72, 0.74, 0.78), boltMask);

  float botShadow = smoothstep(0.05, 0.0, uv.y - (barY + barH)) * step(barY + barH, uv.y) * slateVis * 0.35;
  float topShadow = smoothstep(0.05, 0.0, -localTop.y) * step(localTop.y, 0.0) * step(0.0, localTop.x) * stickVis * 0.35;
  vec3 col = base.rgb * (1.0 - max(botShadow, topShadow));

  col = mix(col, slateCol, slateMask * base.a);
  col = mix(col, botBarCol, botBarMask * base.a);
  col = mix(col, topBarCol, topBarMask * base.a);

  float fp = (progress - 0.50) / 0.045;
  float flashPeak = exp(-fp * fp) * smoothstep(0.0, 0.15, progress) * smoothstep(1.0, 0.85, progress);
  float seamGlow = exp(-abs(uv.y - (barY + barH)) * 4.5);
  float flash = flashPeak * flashIntensity * (0.65 + 0.35 * seamGlow);
  col = mix(col, vec3(1.0), clamp(flash, 0.0, 1.0) * base.a);

  return vec4(col, base.a);
}
