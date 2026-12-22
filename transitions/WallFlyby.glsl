// Author: gre
// License: MIT
// Description: The camera pulls back and tilts: the outgoing image turns out to be one rounded card on an endless slanted wall of both images, whose columns glide in opposite directions; the view flies across the wall, straightens up and lands on an incoming card that fills the frame
// Tags: 3d, camera, grid, cards, perspective
// Preview: 0.4

// @range(0, 45) Angle of the wall at the middle of the flight, in degrees
uniform float tilt; // = 22.0
// @range(1, 4) How far the camera pulls back: more shows more cards
uniform float pullBack; // = 2.3
// @range(0, 0.12) Width of the gaps between the cards, as a part of the frame height
uniform float gutter; // = 0.05
// @color Color of the wall seen between the cards
uniform vec4 wallColor; // = vec4(0.93, 0.92, 0.89, 1.0)

const float PI = 3.141592653589793;
// nominal pixel sizes, in frame heights: the output resolution is unknown
const float EDGE = 0.0021;
const float TEXEL = 1.0 / 640.0;
const int TAPS = 8;

float eased(float t) {
  return t * t * t * (t * (6.0 * t - 15.0) + 10.0);
}

// position relative to the nearest card of a column (xy) and which image that card shows (z)
vec3 cardAt(vec2 w, float col, vec2 cell, float travel) {
  // two rows of travel is one period of the pattern: the columns glide opposite ways and still line up
  float way = mod(col, 2.0) < 0.5 ? 1.0 : -1.0;
  w.y += way * cell.y * 2.0 * travel;
  float row = floor(w.y / cell.y + 0.5);
  return vec3(w - vec2(col, row) * cell, mod(col + row, 2.0));
}

// distance to the card's outline (x) and its gradient (yz)
vec3 outline(vec2 q, float r) {
  vec2 d = abs(q) - 0.5 * vec2(ratio, 1.0) + r;
  vec2 m = max(d, 0.0);
  float l = length(m);
  vec2 n = l > 0.0 ? m / l : (d.x > d.y ? vec2(1.0, 0.0) : vec2(0.0, 1.0));
  return vec3(l + min(max(d.x, d.y), 0.0) - r, n * vec2(q.x < 0.0 ? -1.0 : 1.0, q.y < 0.0 ? -1.0 : 1.0));
}

vec4 transition(vec2 uv) {
  float lift = sin(PI * progress);
  lift *= lift;
  float travel = eased(progress);
  float a = radians(tilt) * lift;
  mat2 turn = mat2(cos(a), sin(a), -sin(a), cos(a));
  vec2 size = vec2(ratio, 1.0);
  vec2 lean = lift * vec2(0.16, 0.42);
  // keeps the wall's horizon out of very wide frames
  lean /= max(1.0, dot(abs(lean * turn), 0.5 * size) / 0.6);

  vec2 p = turn * ((uv - 0.5) * size);
  float depth = 1.0 / (1.0 - dot(lean, p));
  float zoom = depth * (1.0 + (pullBack - 1.0) * lift);
  // derivative of the projection: how far one step on the screen goes on the wall
  mat2 stretch = zoom * (mat2(1.0) + depth * mat2(p * lean.x, p * lean.y)) * turn;

  vec2 cell = size + gutter;
  vec2 w = p * zoom + vec2(2.0, 1.0) * cell * travel;
  vec3 card = cardAt(w, floor(w.x / cell.x + 0.5), cell, travel);
  float r = 0.07 * smoothstep(0.0, 0.3, lift);
  vec3 o = outline(card.xy, r);
  float px = EDGE * length(o.yz * stretch);
  // the outline starts outside the frame, so that the ends are exact
  float mask = 1.0 - smoothstep(-px, px, o.x - 2.0 * px * (1.0 - smoothstep(0.0, 0.05, lift)));

  // both columns around the gap cast a shadow: they are out of step, the nearest one alone would leave a seam
  vec2 lit = w + vec2(-0.015, 0.03);
  float left = floor(lit.x / cell.x);
  float gap = min(
    outline(cardAt(lit, left, cell, travel).xy, r).x,
    outline(cardAt(lit, left + 1.0, cell, travel).xy, r).x
  );
  vec3 wall = wallColor.rgb * (1.0 - 0.35 * exp(-40.0 * max(gap + 0.02, 0.0)));

  // the taps cover only what a pixel gained by the zoom: they meet when the card fills the frame
  mat2 spread = TEXEL * (stretch - mat2(1.0));
  vec4 sum = vec4(0.0);
  for (int i = 0; i < TAPS; i++) {
    float k = (float(i) + 0.5) / float(TAPS);
    vec2 tap = vec2(k, fract(float(i) * 0.375 + 0.0625)) - 0.5;
    vec2 at = clamp((card.xy + spread * tap) / size + 0.5, 0.0, 1.0);
    vec4 c = card.z < 0.5 ? getFromColor(at) : getToColor(at);
    sum += vec4(c.rgb * c.a, c.a);
  }
  sum = mix(vec4(wall * wallColor.a, wallColor.a), sum / float(TAPS), mask);
  return vec4(sum.rgb / max(sum.a, 1e-5), sum.a);
}
