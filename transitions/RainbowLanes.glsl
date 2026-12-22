// Author: gre
// License: MIT
// Description: Thick round-headed lanes of paint, violet inside to red outside, race over the outgoing picture on concentric arcs like runners on a track, each with its own start; behind each head the paint thins into a colored glaze over the incoming picture, then clears
// Tags: rainbow, colorful, arc, stripes, paint, playful, reveal
// Preview: 0.42

// @range(0, 1) How far the lanes spread out from each other
uniform float stagger; // = 0.45
// @range(0.1, 1.5) Length of the colored streaks
uniform float streak; // = 0.8
// @range(3, 21, 1) Number of lanes
uniform float lanes; // = 9.0
// @color Innermost lane; the lanes in between blend from one color to the next
uniform vec4 violet; // = vec4(0.46, 0.13, 0.83, 1.0)
// @color Lanes a third of the way out
uniform vec4 blue; // = vec4(0.1, 0.68, 0.94, 1.0)
// @color Middle lane
uniform vec4 green; // = vec4(0.2, 0.76, 0.36, 1.0)
// @color Lanes two thirds of the way out
uniform vec4 yellow; // = vec4(1.0, 0.84, 0.16, 1.0)
// @color Outermost lane
uniform vec4 red; // = vec4(0.94, 0.17, 0.24, 1.0)

const float PI = 3.14159265;
// how far below the frame the arcs are centered
const float FOOT = 0.12;
// half width of the smoothed edges: about a pixel in a 400 px wide thumbnail
const float AA = 0.0032;
// end of the streak where the glaze is already gone, so the last frames do not wait for it
const float CLEAR = 0.08;

vec4 rainbow(float x) {
  vec4 c = mix(violet, blue, clamp(x * 3.0, 0.0, 1.0));
  c = mix(c, green, clamp(x * 6.0 - 2.0, 0.0, 1.0));
  c = mix(c, yellow, clamp(x * 6.0 - 3.0, 0.0, 1.0));
  return mix(c, red, clamp(x * 3.0 - 2.0, 0.0, 1.0));
}

float delay(float id, float n) {
  return 0.55 * id / n + 0.45 * fract(id * 0.618 + 0.3);
}

vec4 lane(float id, float n, float width, float r, float a, vec2 span, vec4 from, vec4 to) {
  float mid = (id + 0.5) * width;
  float h = width * 0.5;
  float side = r - mid;
  float s = 0.7 * stagger;
  // the clock runs from the first start to the last finish, so neither end stands still
  float clock = progress * (1.0 - s + s * (span.y - span.x));
  float t = clamp((clock - s * (clamp(delay(id, n), span.x, span.y) - span.x)) / (1.0 - s), 0.0, 1.0);
  // no braking at the end, or the last faint tails would linger
  float e = t * (0.6 + t * (0.7 - 0.3 * t));
  // every lane starts where it enters the frame, so narrow frames do not wait
  float enter = max(asin(min(FOOT / (mid + h + AA), 1.0)), acos(min(0.5 * ratio / max(mid - h - AA, 1e-3), 1.0))) - 0.02 - AA / mid;
  // on the tight inner lanes the round tip can be longer than a short streak
  float trail = max(2.0 * streak * (1.0 - CLEAR), 1.1 * h / mid);
  float head = enter + e * (PI - 2.0 * enter + trail);
  // distance to the round tip, measured along the lane's own circle
  float along = (a - head) * mid + h;
  float cap = length(vec2(max(along, 0.0), side)) - h + min(along, 0.0);
  float m = 1.0 - smoothstep(-AA, AA, cap);
  float tail = clamp(1.0 + (a - head) / (2.0 * streak), 0.0, 1.0);
  float paint = smoothstep(CLEAR, 0.7, tail);
  vec4 fill = rainbow(id / (n - 1.0));
  vec3 col = fill.rgb * (1.06 - 0.24 * side * side / (h * h));
  // the paint thins out into a glaze over the incoming image
  float l = dot(to.rgb, vec3(0.299, 0.587, 0.114));
  vec3 glaze = mix(col * (0.45 + 0.9 * l), col, smoothstep(0.5, 1.0, tail));
  return mix(from, mix(to, vec4(glaze, fill.a), paint), m);
}

vec4 transition(vec2 uv) {
  vec2 p = (uv - vec2(0.5, -FOOT)) * vec2(ratio, 1.0);
  float n = max(floor(lanes + 0.5), 2.0);
  float width = length(vec2(0.5 * ratio, 1.0 + FOOT)) / n;
  float r = length(p);
  // angle from the left horizon, clockwise over the top
  float a = PI - atan(p.y, p.x);
  // first and last delay, leaving out the inner lanes that are mostly below the frame
  vec2 span = vec2(1.0, 0.0);
  for (int i = 0; i < 21; i++) {
    float j = float(i);
    if (j < n && (j + 0.5) * width > FOOT) {
      float k = delay(j, n);
      span = vec2(min(span.x, k), max(span.y, k));
    }
  }
  vec4 from = getFromColor(uv);
  vec4 to = getToColor(uv);
  float x = r / width;
  float id = min(floor(x), n - 1.0);
  float f = x - id;
  float next = clamp(id + (f < 0.5 ? -1.0 : 1.0), 0.0, n - 1.0);
  float blend = 0.5 - 0.5 * smoothstep(0.0, AA, min(f, 1.0 - f) * width);
  vec4 c = lane(id, n, width, r, a, span, from, to);
  if (blend > 0.0) c = mix(c, lane(next, n, width, r, a, span, from, to), blend);
  return c;
}
