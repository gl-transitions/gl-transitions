// Author: gre
// License: MIT
// Description: Oil drips onto the outgoing picture as if it were printed on a paper bag: each drop soaks in as a grease spot that spreads fast, then slower, with a fibrous damp fringe and a darker oil line, and the soaked paper turns translucent, showing the incoming picture lit from behind with the old print faintly on it, until the spots join and the print fades away
// Tags: paper, oil, kitchen, organic, translucent
// Preview: 0.4

// @range(1, 8, 1) Number of oil drops
uniform float drops; // = 6.0
// @color Hue the oil gives the soaked paper (its alpha is its strength)
uniform vec4 oil; // = vec4(0.95, 0.72, 0.35, 1.0)
// @param Random seed: another value drops the oil elsewhere
uniform float seed; // = 2.0

float hash(vec2 p) {
  vec3 q = fract(p.xyx * 0.1031);
  q += dot(q, q.yzx + 33.33);
  return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
  vec2 i = floor(p), f = fract(p);
  f = f * f * (3.0 - 2.0 * f);
  return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + 1.0), f.x), f.y);
}

vec4 transition(vec2 uv) {
  vec2 R = vec2(ratio, 1.0);
  vec2 P = uv * R;
  // backlit paper shows cloudy pulp clumps crossed by short fibers
  float fiber = 0.6 * (noise(P * 28.0) + noise(P * 61.0) - 1.0) + 0.5 * (noise(mat2(0.8, 0.6, -0.6, 0.8) * P * vec2(30.0, 140.0)) - 0.5);
  float lobes = noise(P * 5.0) + 0.5 * noise(P * 13.0) - 0.75;

  float size = 0.75 * sqrt(min(ratio, 1.0));
  float soak = -1.0;
  float depth = 0.0;
  float damp = 0.0;
  for (int i = 0; i < 8; i++) {
    if (float(i) >= drops) break;
    float fi = float(i) + seed * 7.13;
    vec2 c = vec2(0.1 + 0.8 * hash(vec2(fi, 1.3)), 0.1 + 0.8 * hash(vec2(2.7, fi))) * R;
    float t0 = 0.55 * float(i) / drops + 0.04 * hash(vec2(fi, 5.1));
    // capillary wicking: radius grows like the square root of time
    float r = size * sqrt(max(progress - t0, 0.0));
    float e = r - length(P - c) + 0.25 * r * lobes;
    soak = max(soak, e);
    depth = max(depth, e / (0.5 * r + 0.02));
    damp = max(damp, smoothstep(0.0, 0.08, r) * smoothstep(-0.03, 0.0, e + 0.03 * fiber));
  }
  float late = smoothstep(0.6, 1.0, progress);
  soak += late * 2.0;
  depth += late * 4.0;

  float edge = soak + 0.004 * damp * fiber;
  float wet = smoothstep(0.0, 0.004, edge);
  float clear = max(wet, 0.45 * damp);
  float rim = wet * (1.0 - smoothstep(0.0, 0.012, edge));
  float deep = clamp(depth, 0.0, 1.0);

  vec4 a = getFromColor(uv);
  vec4 b = getToColor(uv);
  float p = progress;
  float k = oil.a * (1.0 - smoothstep(0.45, 0.95, p));
  vec3 tone = oil.rgb / max(max(oil.r, oil.g), max(oil.b, 0.01));
  vec3 paper = a.rgb * (1.0 + 0.035 * k * smoothstep(0.0, 0.15, p) * fiber);
  // backlit through oiled paper: a warm glow lifts even the dark parts, fibers still visible
  vec3 lit = mix(b.rgb, (b.rgb * 1.1 + 0.12) * tone, 0.45 * k) * (1.0 + 0.07 * k * fiber);
  // the old print stays on the paper; screened over the light so it never muddies
  float ghost = 0.4 * (1.0 - deep) * (1.0 - p);
  vec3 soaked = lit + (1.0 - lit) * a.rgb * ghost;
  soaked *= mix(vec3(1.0), tone * 0.6, 0.5 * rim * k);

  return vec4(mix(paper, soaked, clear), mix(a.a, b.a, clear));
}
