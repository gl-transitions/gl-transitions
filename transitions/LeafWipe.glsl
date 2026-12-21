// Author: @Flexi23
// License: MIT
// Description: A leaf shape grows from the center to reveal the incoming image
// Tags: shape, wipe
// Preview: 0.5

// @param Point the leaf grows from: (0, 0) is the bottom left, (1, 1) the top right
uniform vec2 center; // = vec2(0.5, 0.5)

// inspired by http://www.wolframalpha.com/input/?i=cannabis+curve

vec4 transition (vec2 uv) {
  // Shrunk so the frame around an off-center point fits in the square the leaf covers when centered
  float far = 2.0 * max(max(center.x, 1.0 - center.x), max(center.y, 1.0 - center.y));
  vec2 leaf_uv = (uv - center)/far/10./max(pow(progress,3.5), 1e-6);
	leaf_uv.y += 0.35;
	float r = 0.18;
	float o = atan(leaf_uv.y, leaf_uv.x);
  return mix(getFromColor(uv), getToColor(uv), 1.-step(1. - length(leaf_uv)+r*(1.+sin(o))*(1.+0.9 * cos(8.*o))*(1.+0.1*cos(24.*o))*(0.9+0.05*cos(200.*o)), 1.));
}
