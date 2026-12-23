// Author: Zeh Fernando
// License: MIT
// Description: Zooms and rotates into a bright flash, then out to the incoming image
// Tags: zoom, rotate, flash
// Preview: 0.2

#define DEG2RAD 0.03926990816987241548078304229099


// In degrees
uniform float rotation; // = 6

// Multiplier
uniform float scale; // = 1.2

// @param Point the image zooms and rotates about: (0, 0) is the bottom left, (1, 1) the top right
uniform vec2 center; // = vec2(0.5, 0.5)


vec4 transition(vec2 uv) {
  float phase = progress < 0.5 ? progress * 2.0 : (progress - 0.5) * 2.0;
  float angleOffset = progress < 0.5 ? mix(0.0, rotation * DEG2RAD, phase) : mix(-rotation * DEG2RAD, 0.0, phase);
  float newScale = progress < 0.5 ? mix(1.0, scale, phase) : mix(scale, 1.0, phase);
  
  vec2 p = (uv.xy - center) / newScale * vec2(ratio, 1.0);

  float angle = atan(p.y, p.x) + angleOffset;
  float dist = length(p);
  p.x = cos(angle) * dist / ratio + center.x;
  p.y = sin(angle) * dist + center.y;
  vec4 c = progress < 0.5 ? getFromColor(p) : getToColor(p);

  // The flash lights up the image, not the transparent areas around it.
  return vec4(c.rgb + (progress < 0.5 ? mix(0.0, 1.0, phase) : mix(1.0, 0.0, phase)), c.a);
}
