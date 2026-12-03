// Author: gre
// License: MIT
// Description: Interlocking undulating wave-shaped tiles morph out of the outgoing image's grid, with alternating tiles sliding and flipping smoothly into the incoming image before flattening out
// Tags: geometry, tessellation, wave, tiles, flip
// Preview: 0.48

// @range(2, 14, 1) Number of tile rows across the height of the frame
uniform float tiles; // = 6.0
// @range(0.05, 0.3, 0.01) Amplitude of the interlocking wave deformation
uniform float waveAmp; // = 0.16

const float PI = 3.14159265359;
const float TWO_PI = 6.28318530718;

vec4 transition(vec2 uv) {
  float count = max(floor(tiles + 0.5), 2.0);
  vec2 gridScale = vec2(count * ratio, count);
  float env = 4.0 * progress * (1.0 - progress);

  // Composition of two orthogonal sinusoidal shears creates area-preserving interlocking wave tiles
  float amp = waveAmp * env;
  vec2 g = uv * gridScale;
  float wy = g.y + amp * sin(g.x * TWO_PI);
  float wx = g.x + amp * sin(wy * TWO_PI);

  vec2 cell = floor(vec2(wx, wy));
  vec2 local = fract(vec2(wx, wy));
  float parity = mod(cell.x + cell.y, 2.0);

  float normX = clamp(cell.x / max(gridScale.x, 1.0), 0.0, 1.0);
  float normY = clamp(cell.y / max(gridScale.y, 1.0), 0.0, 1.0);
  float delay = clamp(normX * 0.28 + normY * 0.2 + parity * 0.14, 0.0, 0.62);
  float tileP = smoothstep(delay, delay + 0.38, progress);

  float flipAngle = tileP * PI;
  float flipScale = abs(cos(flipAngle));
  float showTo = step(0.5, tileP);
  float tileEnv = 4.0 * tileP * (1.0 - tileP);

  float lx = (local.x - 0.5) / max(flipScale, 0.001) + 0.5;
  if (lx < 0.0 || lx > 1.0) {
    return vec4(0.0);
  }

  float slide = sin(tileP * PI) * (parity * 2.0 - 1.0) * 0.1;
  float wxSample = cell.x + lx;
  float wySample = cell.y + clamp(local.y + slide, 0.0, 1.0);

  // Exact closed-form inverse of the double shear maps back to undistorted image UVs
  float gxSample = wxSample - amp * sin(wySample * TWO_PI);
  float gySample = wySample - amp * sin(gxSample * TWO_PI);
  vec2 sampleUv = vec2(gxSample, gySample) / gridScale;

  if (sampleUv.x < 0.0 || sampleUv.x > 1.0 || sampleUv.y < 0.0 || sampleUv.y > 1.0) {
    return vec4(0.0);
  }

  vec4 col = showTo < 0.5 ? getFromColor(sampleUv) : getToColor(sampleUv);

  float seam = min(min(lx, 1.0 - lx), min(local.y, 1.0 - local.y));
  float bevelDark = (1.0 - smoothstep(0.0, 0.06, seam)) * 0.28 * tileEnv;
  float tiltShade = mix(1.0, 0.68 + 0.32 * flipScale, tileEnv);

  col.rgb *= tiltShade * (1.0 - bevelDark);
  return col;
}
