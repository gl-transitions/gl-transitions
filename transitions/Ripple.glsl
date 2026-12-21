// Author: gre
// License: MIT
// Description: Ripples spread from the center while crossfading
// Tags: ripple, wave, blend
// Preview: 0.5
// @param Frequency of the ripples
uniform float amplitude; // = 100.0
// @param Speed of the ripples
uniform float speed; // = 50.0
// @param Point the ripples spread from: (0, 0) is the bottom left, (1, 1) the top right
uniform vec2 center; // = vec2(0.5, 0.5)

vec4 transition (vec2 uv) {
  vec2 dir = uv - center;
  float dist = length(dir);
  vec2 offset = dir * (sin(progress * dist * amplitude - progress * speed) + .5) / 30. * progress;
  return mix(
    getFromColor(uv + offset),
    getToColor(uv),
    smoothstep(0.2, 1.0, progress)
  );
}
