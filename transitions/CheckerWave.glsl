// Author: gre
// License: MIT
// Description: An undulating 3D op-art checkerboard flag ripples across the frame with wave shading as light squares open onto the incoming image and swell with the wave until they merge
// Tags: checkerboard, wave, opart, 3d, geometric
// Preview: 0.5

// @range(4, 16) Number of checkerboard squares along the height
uniform float squares; // = 8.0
// @range(0, 0.25) Amplitude of the traveling 3D flag wave
uniform float waveAmplitude; // = 0.12

const float PI = 3.14159265359;

vec4 transition(vec2 uv) {
  float env = sin(progress * PI);

  float p1 = uv.x * 7.0 + uv.y * 3.2 - progress * 7.5;
  float p2 = uv.y * 6.0 - uv.x * 2.4 + progress * 4.8;
  float wave = (sin(p1) * 0.65 + sin(p2) * 0.35) * waveAmplitude * env;

  float dwdx = (cos(p1) * 7.0 * 0.65 - cos(p2) * 2.4 * 0.35) * waveAmplitude * env;
  float dwdy = (cos(p1) * 3.2 * 0.65 + cos(p2) * 6.0 * 0.35) * waveAmplitude * env;

  vec2 waveUV = clamp(uv + vec2(dwdx, dwdy) * 0.022, 0.0, 1.0);

  // Continuous signed checkerboard field: 0.0 at light centers, 0.5 at grid lines, 1.0 at dark centers
  vec2 grid = vec2(waveUV.x * ratio, waveUV.y) * squares;
  vec2 cell = floor(grid);
  vec2 f = fract(grid) - 0.5;
  float isLight = mod(cell.x + cell.y, 2.0);
  float cheb = max(abs(f.x), abs(f.y));
  float field = mix(1.0 - cheb, cheb, isLight);

  float aa = 0.022;
  float thresh = mix(-0.04, 1.04, progress) + wave * 1.4;
  float mask = smoothstep(thresh + aa, thresh - aa, field);

  vec4 fromCol = getFromColor(waveUV);
  vec4 toCol = getToColor(waveUV);
  vec4 result = mix(fromCol, toCol, mask);

  vec3 normal = normalize(vec3(-dwdx * 0.8, -dwdy * 0.8, 1.0));
  vec3 lightDir = normalize(vec3(-0.45, 0.6, 0.7));
  float diffuse = dot(normal, lightDir);
  float neutralDiffuse = lightDir.z;
  float shade = 1.0 + (diffuse - neutralDiffuse) * 0.55 * env;
  result.rgb *= shade;

  return result;
}
