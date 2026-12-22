// Author: gre
// License: MIT
// Description: Rows of flat waves in navy, teal and foam swell across the outgoing picture, neighboring rows rolling opposite ways; their crests curl up into scrolls while the incoming picture opens inside every wave, until only drops of foam are left
// Tags: waves, sea, scroll, ornament, graphic, colorful

// @range(1.5, 4.0) Rows of waves over the short side of the frame
uniform float rows; // = 1.8
// @range(2.0, 9.0) How far the crests roll up, in radians
uniform float roll; // = 5.5
// @color Foam lining the waves
uniform vec4 foam; // = vec4(1.0, 0.97, 0.9, 1.0)
// @color Outer stripe of the waves
uniform vec4 deep; // = vec4(0.08, 0.2, 0.52, 1.0)
// @color Inner stripe of the waves
uniform vec4 shallow; // = vec4(0.1, 0.66, 0.72, 1.0)

const float WAVE = 1.25;

float hash(vec2 p) {
  vec3 q = fract(vec3(p.xyx) * 0.1031);
  q += dot(q, q.yzx + 33.33);
  return fract((q.x + q.y) * q.z);
}

float sheet(vec2 q) {
  vec2 g = q;
  // two rows each way: strong rolls carry g within reach of the second one
  for (int j = -2; j <= 2; j++) {
    float row = floor(q.y) + float(j);
    float way = mod(row, 2.0) * 2.0 - 1.0;
    float drift = way * 1.1 * progress + 0.37 * row;
    float col = floor((q.x - drift) / WAVE);
    for (int i = -1; i <= 1; i++) {
      float n = col + float(i) + 0.5;
      vec2 c = vec2(n * WAVE + drift, row + 0.5);
      vec2 d = g - c;
      float lag = 0.85 + 0.3 * hash(vec2(n - 0.5, row + 7.0));
      float a = way * roll * lag * progress * (2.0 - progress) * exp(-dot(d, d) / 0.13);
      float s = sin(a), k = cos(a);
      g = c + vec2(k * d.x - s * d.y, s * d.x + k * d.y);
    }
  }
  return g.y;
}

vec4 over(vec4 top, float m, vec4 under) {
  m *= top.a;
  return vec4(top.rgb * m, m) + under * (1.0 - m);
}

vec4 transition(vec2 uv) {
  vec2 q = (uv - 0.5) * vec2(ratio, 1.0) / min(ratio, 1.0) * rows;
  float h = 0.004 * rows;
  float y = sheet(q);
  vec2 grad = vec2(sheet(q + vec2(h, 0.0)) - y, sheet(q + vec2(0.0, h)) - y) / h;
  float ridge = 0.5 - abs(fract(y) - 0.5);
  // rounded, so the last islands shrink as smooth drops
  float d = 0.5 - sqrt(ridge * ridge + 0.004);
  // less rounded, so the last gaps thin out steadily instead of filling with foam at once
  float rim = 0.5 - sqrt(ridge * ridge + 0.0004);
  float aa = 0.0018 * rows * clamp(length(grad), 0.4, 6.0);
  float e = 0.735 * progress * (1.15 - 0.15 * progress) - 0.012 - d + aa * progress * progress;
  vec4 a = getFromColor(uv), b = getToColor(uv);
  a.rgb *= a.a;
  b.rgb *= b.a;
  float body = smoothstep(0.0, 0.1, progress);

  float inB = smoothstep(-aa, aa, e - 0.27 * body);
  float outA = smoothstep(-aa, aa, e + d - rim);
  vec4 s = over(foam, 1.0, a);
  s = over(deep, smoothstep(-aa, aa, e - 0.05 * body), s);
  s = over(shallow, smoothstep(-aa, aa, e - 0.15 * body), s);
  s = over(foam, smoothstep(-aa, aa, e - 0.235 * body), s);
  vec4 c = mix(mix(a, s, outA), b, inB);
  return c.a > 0.0 ? vec4(c.rgb / c.a, c.a) : vec4(0.0);
}
