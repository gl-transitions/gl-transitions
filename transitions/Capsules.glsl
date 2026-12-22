// Author: gre
// License: MIT
// Description: Round-ended diagonal pills shoot out of dots in opposite directions, two flat colors nested one inside the other, then the incoming image inside them, until the pills fatten and close up
// Tags: shapes, geometric, colorful, diagonal, motion-design
// Preview: 0.45

// @range(4, 14) Number of lanes across the frame
uniform float lanes; // = 7.0
// @range(-60, 60) Tilt of the lanes, in degrees
uniform float angle; // = 32.0
// @color Leading color of half of the lanes, second color of the others
uniform vec4 firstColor; // = vec4(1.0, 0.36, 0.3, 1.0)
// @color Second color of these lanes, leading color of the others
uniform vec4 secondColor; // = vec4(1.0, 0.8, 0.25, 1.0)

const float EDGE = 0.0015;

float hash(float n) {
  vec3 q = fract(vec3(n + 3.7) * vec3(0.1031, 0.1030, 0.0973));
  q += dot(q, q.yzx + 33.33);
  return fract((q.x + q.y) * q.z);
}

float eased(float t) {
  t = clamp(t, 0.0, 1.0);
  return t * t * (3.0 - 2.0 * t);
}

float pill(vec2 p, float reach, float w, float t) {
  float head = eased(t * 1.15) * reach;
  float tail = eased(t * 1.15 - 0.15) * reach;
  // Below -EDGE an unborn pill leaves no dot; well past half a lane, the gaps close at full speed.
  float r = mix(-2.0 * EDGE, 0.37 * w, smoothstep(0.0, 0.16, t)) + 0.25 * w * smoothstep(0.5, 0.85, t);
  p.x -= clamp(p.x, -tail, head);
  return smoothstep(-EDGE, EDGE, r - length(p));
}

vec4 transition(vec2 uv) {
  float a = radians(angle);
  vec2 axis = vec2(cos(a), sin(a));
  vec2 p = (uv - 0.5) * vec2(ratio, 1.0);
  vec2 q = vec2(dot(p, axis), dot(p, vec2(-axis.y, axis.x)));
  vec2 extent = 0.5 * vec2(ratio * axis.x + abs(axis.y), ratio * abs(axis.y) + axis.x);
  float w = 2.0 * extent.y / lanes;
  float id = floor(q.y / w + 0.5);
  float dir = mod(id, 2.0) < 0.5 ? 1.0 : -1.0;
  q.y -= id * w;
  q.x = q.x * dir + extent.x * (0.15 + 0.6 * hash(id + 20.0));

  float reach = extent.x * 1.8 + w;
  float t = (progress - 0.25 * hash(id + 51.0)) / 0.78;
  bool swap = mod(floor(id * 0.5), 2.0) < 0.5;

  vec4 col = getFromColor(uv);
  col = mix(col, swap ? firstColor : secondColor, pill(q, reach, w, t * 1.3));
  col = mix(col, swap ? secondColor : firstColor, pill(q, reach, w, t * 1.3 - 0.13));

  vec2 slide = axis * dir * (1.0 - eased(t * 1.15)) * 0.3 / vec2(ratio, 1.0);
  vec2 s = 1.0 - abs(mod(uv - slide, 2.0) - 1.0);
  // The image starts last but runs faster, so the colors don't linger as thin stripes.
  return mix(col, getToColor(s), pill(q, reach, w, t * 1.75 - 0.55));
}
