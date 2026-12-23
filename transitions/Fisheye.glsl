// Author: gre
// License: MIT
// Description: The outgoing image bulges toward the viewer through a strong fisheye lens, then the incoming one flattens back into place
// Tags: lens, distort, zoom, blend
// Preview: 0.5

// @range(0, 1) Strength of the lens at its peak
uniform float strength; // = 0.8
// @param Point the image bulges at: (0, 0) is the bottom left, (1, 1) the top right
uniform vec2 center; // = vec2(0.5, 0.5)

vec4 transition(vec2 uv) {
  // lens amount: grows, peaks in the middle, then relaxes, eased so that
  // the magnification of the center (1 / (1 - k)) changes at an even pace
  float h = smoothstep(0.0, 1.0, 1.0 - abs(2.0 * progress - 1.0));
  float k = 1.0 - pow(max(1.0 - strength, 0.01), h);
  // round lens: aspect-corrected coordinates, 1.0 at the farthest corner
  vec2 aspect = vec2(ratio, 1.0);
  vec2 c = (uv - center) * aspect;
  float r = length(c) / length(max(center, 1.0 - center) * aspect);
  // barrel mapping that keeps the farthest corner in place: the center is magnified,
  // the edges squeezed, and every sample stays inside the image
  vec2 q = center + (uv - center) * (1.0 - k + k * r * r);
  return mix(getFromColor(q), getToColor(q), smoothstep(0.38, 0.62, progress));
}
