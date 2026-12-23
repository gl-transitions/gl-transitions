// Author: Fernando Kuteken
// License: MIT
// Description: A flower shape with several petals grows to reveal the incoming image
// Tags: shape, wipe, polar

#define PI 3.14159265359

// @param Number of petals
uniform int segments; // = 5
// @param Point the flower grows from: (0, 0) is the bottom left, (1, 1) the top right
uniform vec2 center; // = vec2(0.5, 0.5)

vec4 transition (vec2 uv) {
  
  float angle = atan(uv.y - center.y, uv.x - center.x) - 0.5 * PI;
  float normalized = (angle + 1.5 * PI) * (2.0 * PI);
  
  float radius = (cos(float(segments) * angle) + 4.0) / 4.0;
  // Off-center, the flower has to grow as much larger as the farthest corner is farther away
  float reach = length(max(center, 1.0 - center)) / length(vec2(0.5));
  float difference = length(uv - center) / reach;
  
  if (difference > radius * progress)
    return getFromColor(uv);
  else
    return getToColor(uv);
}
