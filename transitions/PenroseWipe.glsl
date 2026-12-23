// Author: gre
// License: MIT
// Description: A star-like aperiodic Penrose rhombic tiling materializes over the frame as diamond tiles scale and open in a radial wave from the center with crisp beveled seams to reveal the incoming image
// Tags: geometry, fractal, tiling, penrose, mosaic
// Preview: 0.48

// @range(2, 14, 0.5) Density of the rhombic tiling
uniform float scale; // = 6.0
// @range(0, 1, 0.05) Strength of the beveled seams between tiles
uniform float bevel; // = 0.35
// @param Point the wave of tiles spreads from: (0, 0) is the bottom left, (1, 1) the top right
uniform vec2 center; // = vec2(0.5, 0.5)

const float TWO_PI = 6.28318530718;

vec4 transition(vec2 uv) {
  vec2 p = (uv - center) * vec2(ratio, 1.0);
  float maxR = length(max(center, 1.0 - center) * vec2(ratio, 1.0));
  vec2 qp = p * scale;

  // De Bruijn pentagrid: 5 symmetrically spaced line families define an aperiodic rhombic tiling
  float minEdge = 1.0;
  vec2 tileCenter = vec2(0.0);
  float hashAcc = 0.0;

  for (int k = 0; k < 5; k++) {
    float fk = float(k);
    float ang = fk * (TWO_PI / 5.0) + 0.31415926;
    vec2 axis = vec2(cos(ang), sin(ang));
    float gamma = 0.2;

    float proj = dot(qp, axis) + gamma;
    float idx = floor(proj);
    float frac = fract(proj);
    float edgeDist = min(frac, 1.0 - frac);
    minEdge = min(minEdge, edgeDist);

    // Tight-frame dual sum reconstructs each rhombus center in world coordinates
    tileCenter += (idx + 0.5 - gamma) * axis * 0.4;
    hashAcc += idx * (7.13 + fk * 5.71);
  }

  float tileHash = fract(sin(hashAcc * 12.9898) * 43758.5453);
  float tileRad = clamp(length(tileCenter / max(scale, 0.001)) / maxR, 0.0, 1.0);

  float delay = clamp(tileRad * 0.52 + tileHash * 0.14, 0.0, 0.66);
  float tileP = smoothstep(delay, delay + 0.34, progress);

  // minEdge spans [0.0, 0.5]; sweep threshold from above 0.5 down below 0.0
  float openThresh = 0.54 - tileP * 0.58;
  float aa = 0.025;
  float openMask = smoothstep(openThresh - aa, openThresh + aa, minEdge);

  float tileEnv = 4.0 * tileP * (1.0 - tileP);
  float globalEnv = 4.0 * progress * (1.0 - progress);

  vec2 centerUv = tileCenter / (max(scale, 0.001) * vec2(ratio, 1.0)) + center;
  vec2 toUv = clamp(mix(uv, centerUv, (1.0 - tileP) * 0.12 * tileEnv), 0.0, 1.0);
  vec2 fromUv = clamp(mix(uv, centerUv, tileP * 0.12 * tileEnv), 0.0, 1.0);

  vec4 fromCol = getFromColor(fromUv);
  vec4 toCol = getToColor(toUv);
  vec4 baseCol = mix(fromCol, toCol, openMask);

  float seamLine = 1.0 - smoothstep(0.0, 0.065, minEdge);
  float openBorder = 1.0 - smoothstep(0.0, 0.045, abs(minEdge - openThresh));
  float bevelShade = (seamLine * 0.38 * globalEnv + openBorder * 0.65 * tileEnv) * bevel;

  vec3 highlight = vec3(0.92, 0.96, 1.0) * openBorder * tileEnv * bevel * 0.55;
  vec3 shadedRgb = baseCol.rgb * (1.0 - seamLine * 0.32 * globalEnv * bevel) + highlight + vec3(0.12) * bevelShade;

  return vec4(mix(baseCol.rgb, shadedRgb, baseCol.a), baseCol.a);
}
