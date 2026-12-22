// Author: gre
// License: MIT
// Description: A thick line leaps along the middle of the frame in ever longer half circles, above then below, often jumping back over its own steps; each arc splits open onto the incoming image, and the openings swell until only fine circles are left
// Tags: circle, arcs, line, geometric, colorful
// Preview: 0.45

// @range(0.1, 0.9) Half thickness of the line, in widths of the first leap
uniform float stroke; // = 0.44
// @color Color of the first leaps
uniform vec4 startColor; // = vec4(1.0, 0.8, 0.3, 1.0)
// @color Color of the middle leaps
uniform vec4 midColor; // = vec4(1.0, 0.36, 0.38, 1.0)
// @color Color of the last leaps
uniform vec4 endColor; // = vec4(0.38, 0.36, 0.95, 1.0)

const float PI = 3.141592653589793;
const float LEAPS = 17.0;
const float HAIRLINE = 0.09;

vec4 premultiplied(vec4 c) {
  return vec4(c.rgb * c.a, c.a);
}

vec4 transition(vec2 uv) {
  // portrait is landscape turned a quarter, in units of the short side
  vec2 p = ratio < 1.0 ? vec2(0.5 - uv.y, (uv.x - 0.5) * ratio) / ratio : (uv - 0.5) * vec2(ratio, 1.0);
  float unit = max(ratio, 1.0 / ratio) * 0.96 / 25.0;
  p = p / unit + vec2(12.5, 0.0);
  float aa = 0.0035 / unit;
  // the openings first grow faster away from the line, or the corners of the frame would lag behind
  float lift = 5.0 * p.y * p.y * unit * unit;
  vec4 b = premultiplied(getToColor(uv));
  vec4 c = vec4(0.0);
  float left = 1.0;
  // Recaman's sequence, walked back from its 17th term so the newest arc is on top
  float end = 25.0;
  float t1 = 0.6;
  for (int i = 0; i < 17; i++) {
    float n = LEAPS - float(i);
    float dir = n == 4.0 || (n > 7.0 && mod(n, 2.0) < 0.5) ? -1.0 : 1.0;
    float start = end - dir * n;
    float m = (n - 1.0) / LEAPS;
    float t0 = 0.6 * m * sqrt(sqrt(m));
    if (progress > t0) {
      float tip = min((progress - t0) / (t1 - t0), 1.0);
      float side = mod(n, 2.0) * 2.0 - 1.0;
      vec2 q = vec2((0.5 * (start + end) - p.x) * dir, p.y * side);
      float r = 0.5 * n;
      vec2 pen = r * vec2(cos(PI * tip), sin(PI * tip));
      bool drawn = q.y >= 0.0 && (tip == 1.0 || q.x * pen.y >= q.y * pen.x);
      float d = drawn ? abs(length(q) - r) : min(distance(q, vec2(r, 0.0)), distance(q, pen));
      float age = (progress - t0) / (1.0 - t0);
      // from -aa, so a new arc does not pop in as a hairline
      float w = mix(-aa, stroke, smoothstep(0.0, 0.05, age)) + 0.9 * age * age * age * sqrt(age) * (1.0 + lift * (1.0 - age)) / unit;
      if (d < w + aa) {
        float line = stroke * (1.0 - smoothstep(0.1, 0.55, age)) + HAIRLINE * (1.0 - smoothstep(0.8, 1.0, age));
        float k = m * 2.125;
        vec4 ink = premultiplied(mix(mix(startColor, midColor, min(k, 1.0)), endColor, max(k - 1.0, 0.0)));
        float o = 1.0 - smoothstep(-aa, aa, d - w);
        float open = min(o, 1.0 - smoothstep(-aa, aa, d - w + line));
        c += left * (open * b + (o - open) * ink);
        left *= 1.0 - open - (o - open) * ink.a;
        if (left < 0.002) break;
      }
    }
    end = start;
    t1 = t0;
  }
  c += left * premultiplied(getFromColor(uv));
  return c.a > 0.0 ? vec4(c.rgb / c.a, c.a) : vec4(0.0);
}
