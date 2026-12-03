// Author: gre
// License: MIT
// Description: Collapses the image into glowing green analog oscilloscope waveform scanlines driven by luminance, morphs into the incoming waveforms, and expands back to full color
// Tags: retro, oscilloscope, waveform, vector, crt, cyber
// Preview: 0.5

// @range(10, 60) Number of horizontal oscilloscope waveform traces
uniform float traces; // = 28.0
// @range(0.2, 1.5) Vertical deflection amplitude driven by image luminance
uniform float amplitude; // = 0.75
// @color Phosphor color of the oscilloscope beam and graticule
uniform vec4 traceColor; // = vec4(0.15, 1.0, 0.45, 1.0)

vec4 transition(vec2 uv) {
  float env = smoothstep(0.0, 0.30, progress) * smoothstep(1.0, 0.70, progress);
  float morph = smoothstep(0.20, 0.80, progress);

  vec4 fromBase = getFromColor(uv);
  vec4 toBase = getToColor(uv);
  vec4 baseCol = mix(fromBase, toBase, morph);

  float yScaled = uv.y * traces;
  float centerRow = floor(yScaled);
  float traceEnergy = 0.0;

  // Evaluate neighboring trace bands so tall luminance peaks cross rows cleanly
  for (int k = -1; k <= 1; k++) {
    float rIdx = centerRow + float(k);
    float sampleY = clamp((rIdx + 0.5) / traces, 0.0, 1.0);
    vec4 cFrom = getFromColor(vec2(uv.x, sampleY));
    vec4 cTo = getToColor(vec2(uv.x, sampleY));
    vec4 cMix = mix(cFrom, cTo, morph);

    float luma = dot(cMix.rgb, vec3(0.299, 0.587, 0.114));
    float carrier = sin(uv.x * 44.0 + rIdx * 2.1 + progress * 16.0) * 0.08 * luma;
    float waveY = rIdx + 0.5 + (luma - 0.5) * amplitude + carrier;

    float dy = abs(yScaled - waveY);
    float core = exp(-dy * 14.0) * (0.35 + 0.85 * luma);
    float halo = exp(-dy * 3.8) * 0.28 * luma;
    traceEnergy += (core + halo) * cMix.a;
  }

  vec2 gUv = fract(uv * vec2(10.0, 8.0));
  float graticule = smoothstep(0.03, 0.0, min(gUv.x, 1.0 - gUv.x))
                  + smoothstep(0.03, 0.0, min(gUv.y, 1.0 - gUv.y));

  vec3 scopeBg = vec3(0.01, 0.035, 0.02) + traceColor.rgb * graticule * 0.07;
  float clampedE = clamp(traceEnergy, 0.0, 1.4);
  vec3 hotCore = vec3(0.75, 1.0, 0.85) * (clampedE * clampedE * clampedE) * 0.42;
  vec3 scopeRgb = scopeBg + traceColor.rgb * traceEnergy + hotCore;

  vec3 finalRgb = mix(baseCol.rgb, scopeRgb, env);
  return vec4(finalRgb, baseCol.a);
}
