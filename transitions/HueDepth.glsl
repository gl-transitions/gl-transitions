// Author: gre
// License: MIT
// Description: The outgoing picture's colors are read as depth, reds and oranges nearest, greens farther and blues farthest, and the camera flies forward into it: each color swells and leaves in its turn, warm parts first, holes opening from the middle of the view, and the blues go last onto the incoming picture, which draws closer behind them
// Tags: color, hue, depth, parallax, fly-through, image-driven

// @range(0.5, 3) How far the blues sit behind the reds
uniform float span; // = 1.6

const int STEPS = 4;
const float CELLS = 14.0;
const float ZOOM = 2.2;
const float FIRST = 0.08;
const float FADE = 0.1;
const float LAG = 0.25;

float hueDepth(vec3 c) {
  float mx = max(c.r, max(c.g, c.b));
  float mn = min(c.r, min(c.g, c.b));
  float d = mx - mn;
  float h;
  if (mx == c.r) h = (c.g - c.b) / (d + 1e-4);
  else if (mx == c.g) h = (c.b - c.r) / (d + 1e-4) + 2.0;
  else h = (c.r - c.g) / (d + 1e-4) + 4.0;
  h = fract(h / 6.0 + 0.06);
  // red to blue goes far, then magenta wraps back near: continuous around the wheel
  float z = h < 0.72 ? h / 0.72 : (1.0 - h) / 0.28;
  float luma = dot(c, vec3(0.299, 0.587, 0.114));
  // gray areas sit mid-depth; luma keeps one-hue pictures from moving as one plane
  return mix(0.5, z, smoothstep(0.06, 0.3, d / (mx + 0.1))) + 0.2 * (0.5 - luma);
}

float rawDepth(vec2 p) {
  return hueDepth(getFromColor(clamp(p, 0.0, 1.0)).rgb);
}

// depth read on a coarse lattice fixed to the picture and smoothly interpolated, so fine texture cannot shred it
float latticeDepth(vec2 p) {
  vec2 R = vec2(ratio, 1.0) * CELLS;
  vec2 x = p * R - 0.5;
  vec2 i = floor(x);
  vec2 f = x - i;
  f = f * f * (3.0 - 2.0 * f);
  return mix(mix(rawDepth((i + 0.5) / R), rawDepth((i + vec2(1.5, 0.5)) / R), f.x),
             mix(rawDepth((i + vec2(0.5, 1.5)) / R), rawDepth((i + 1.5) / R), f.x), f.y);
}

vec4 transition(vec2 uv) {
  float lo = 10.0, hi = -10.0, mean = 0.0;
  for (int k = 0; k < 9; k++) {
    float z = rawDepth((vec2(mod(float(k), 3.0), floor(float(k) / 3.0)) + 0.5) / 3.0);
    lo = min(lo, z);
    hi = max(hi, z);
    mean += z / 9.0;
  }
  // pulled toward the mean so a fair share of the picture sits at each end and the flight lasts to the end
  lo = mix(mean, lo, 0.9);
  hi = mix(mean, hi, 0.9);
  float rng = max(hi - lo, 0.15);
  lo = 0.5 * (lo + hi - rng);

  float tmax = 1.05 + span;
  float t = progress;
  vec2 q = uv - 0.5;
  // the middle of the view goes first, so holes open from the center outward
  float lag = LAG * length(q * vec2(ratio, 1.0)) / length(vec2(0.5 * ratio, 0.5));
  float cam = tmax * (1.0 - 1.0 / ZOOM) * t * (0.65 + 0.35 * t);
  float pace = 1.0 - FIRST - FADE - LAG;
  // start the march past the depths that are already gone
  float t0 = min(1.0 + span * clamp((t - FIRST - FADE - lag) / pace, 0.0, 1.0), tmax);
  float u0 = 1.0 / t0, u1 = 1.0 / tmax;
  vec3 col = vec3(0.0);
  float a = 0.0, acc = 0.0;
  float uPrev = u0, fPrev = 0.0;
  for (int i = 0; i <= STEPS; i++) {
    float u = mix(u0, u1, float(i) / float(STEPS));
    vec2 p = 0.5 + q * (1.0 - cam * u);
    float z = clamp((latticeDepth(p) - lo) / rng, 0.0, 1.0);
    float f = 1.0 / u - (1.0 + z * span);
    if (i > 0 && fPrev <= 0.0 && f > 0.0) {
      float uh = mix(uPrev, u, fPrev / (fPrev - f));
      // each depth leaves at its own time, nearest first, so the flight spans the whole transition
      float leave = FIRST + pace * clamp((1.0 / uh - 1.0) / span, 0.0, 1.0) + lag;
      float w = (1.0 - smoothstep(leave, leave + FADE, t)) * (1.0 - acc);
      vec4 c = getFromColor(0.5 + q * (1.0 - cam * uh));
      col += w * c.rgb;
      a += w * c.a;
      acc += w;
    }
    uPrev = u;
    fPrev = f;
  }
  vec2 m = 0.5 + q * mix(1.2, 1.0, 1.0 - (1.0 - t) * (1.0 - t));
  vec4 b = getToColor(1.0 - abs(1.0 - mod(m, 2.0)));
  return vec4(col + (1.0 - acc) * b.rgb, a + (1.0 - acc) * b.a);
}
