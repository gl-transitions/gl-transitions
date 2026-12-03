// Author: gre
// License: MIT
// Description: Bold diagonal op-art barber-pole ribbons twist and expand continuously across the frame, each stripe acting as a clean window onto the incoming image until they widen seamlessly to cover the frame
// Tags: stripes, opart, geometric, kinetic, diagonal
// Preview: 0.42

// @range(3, 20) Number of diagonal op-art ribbons
uniform float stripes; // = 8.0
// @range(-1.57, 1.57) Base diagonal angle of the ribbons in radians
uniform float angle; // = 0.65
// @range(0, 2) Progressive swirl twist along the ribbons
uniform float twist; // = 0.6

const float PI = 3.14159265359;

vec4 transition(vec2 uv) {
  float env = sin(progress * PI);
  vec2 p = (uv - 0.5) * vec2(ratio, 1.0);

  // Monotonic swirl advances in one direction only (no back-and-forth reversal)
  float theta = angle + twist * length(p) * progress;
  vec2 dir = vec2(cos(theta), sin(theta));
  vec2 perp = vec2(-dir.y, dir.x);

  float across = dot(p, dir);
  float along = dot(p, perp);

  float scaled = across * stripes;
  float bandId = floor(scaled);
  float bandPos = fract(scaled);
  float alt = mod(bandId, 2.0) * 2.0 - 1.0;

  float aa = 0.015;
  float ripple = 0.04 * sin(along * 5.0 * alt + progress * 6.2831853 * alt) * env;
  float halfWidth = mix(-0.02, 0.52, progress) + ripple;
  float dist = abs(bandPos - 0.5);

  float mask = smoothstep(halfWidth + aa, halfWidth - aa, dist);

  // Continuous one-way parallax drift: outgoing glides out, incoming glides into place
  vec2 driftDir = perp * alt * 0.045;
  vec2 fromUV = clamp(uv - driftDir * progress, 0.0, 1.0);
  vec2 toUV = clamp(uv + driftDir * (1.0 - progress), 0.0, 1.0);

  vec4 fromCol = getFromColor(fromUV);
  vec4 toCol = getToColor(toUV);
  vec4 result = mix(fromCol, toCol, mask);

  float edge = smoothstep(aa * 2.8, 0.0, abs(dist - halfWidth)) * env;
  result.rgb += vec3(0.14) * edge * result.a;

  return result;
}
