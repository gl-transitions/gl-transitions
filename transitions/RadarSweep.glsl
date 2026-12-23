// Author: gre
// License: MIT
// Description: A glowing emerald phosphor radar beam sweeps 360 degrees over a polar reticle with range rings and blips, illuminating the incoming image in a decaying phosphor trail
// Tags: retro, radar, radial, sweep, phosphor, cyber
// Preview: 0.45

// @color Phosphor tint of the radar beam, reticle, and afterglow
uniform vec4 phosphorColor; // = vec4(0.12, 0.95, 0.42, 1.0)
// @range(2, 8) Number of concentric polar range rings
uniform float rings; // = 4.0
// @range(0.1, 0.8) Decay length of the phosphor afterglow trail
uniform float trailLength; // = 0.35
// @param Point the beam turns about: (0, 0) is the bottom left, (1, 1) the top right
uniform vec2 center; // = vec2(0.5, 0.5)

const float TWO_PI = 6.28318530718;

float hash21(vec2 p) {
  p = fract(p * vec2(123.34, 456.21));
  p += dot(p, p + 45.32);
  return fract(p.x * p.y);
}

vec4 transition(vec2 uv) {
  float env = smoothstep(0.0, 0.12, progress) * smoothstep(1.0, 0.88, progress);

  vec2 p = (uv - center) * vec2(ratio, 1.0);
  float r = length(p);
  vec2 dir = r > 0.0001 ? p : vec2(0.0, 1.0);
  float normAngle = mod(atan(dir.x, dir.y) / TWO_PI + 1.0, 1.0);

  // Overshoot [0, 1] so the angular wipe is cleanly off at 0.0 and complete at 1.0
  float sweep = mix(-0.04, 1.04, progress);
  float angleDist = sweep - normAngle;
  float revealed = smoothstep(-0.015, 0.015, angleDist);

  float trail = exp(-max(angleDist, 0.0) / (trailLength * 0.35))
              * smoothstep(-0.008, 0.004, angleDist);
  float beamArm = exp(-abs(angleDist) * 140.0);

  float maxR = length(max(center, 1.0 - center) * vec2(ratio, 1.0));
  float ringPhase = fract(r / (maxR / rings));
  float ringLine = smoothstep(0.032, 0.0, min(ringPhase, 1.0 - ringPhase));
  float crossLine = smoothstep(0.0045, 0.0, abs(p.x)) + smoothstep(0.0045, 0.0, abs(p.y));
  float reticle = clamp(ringLine * 0.55 + crossLine * 0.35, 0.0, 1.0);

  vec2 polarCell = floor(vec2(r * 7.5, normAngle * 18.0));
  vec2 polarLocal = fract(vec2(r * 7.5, normAngle * 18.0));
  float rnd = hash21(polarCell);
  vec2 blipPos = vec2(0.3 + 0.4 * fract(rnd * 13.7), 0.3 + 0.4 * fract(rnd * 29.3));
  float blipDot = smoothstep(0.22, 0.04, length(polarLocal - blipPos)) * step(0.76, rnd);
  float blipGlow = blipDot * trail * 1.4;

  vec4 fromCol = getFromColor(uv);
  vec4 toCol = getToColor(uv);
  vec4 base = mix(fromCol, toCol, revealed);

  float toLuma = dot(toCol.rgb, vec3(0.299, 0.587, 0.114));
  vec3 phosphorImage = phosphorColor.rgb * (0.28 + toLuma * 1.15);
  vec3 rgb = mix(base.rgb, phosphorImage, trail * 0.52 * env);

  vec3 overlay = phosphorColor.rgb * (trail * 0.42 + beamArm * 1.1 + reticle * 0.24 + blipGlow);
  rgb += overlay * env * base.a;

  return vec4(rgb, base.a);
}
