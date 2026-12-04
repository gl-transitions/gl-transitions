// Author: gre
// License: MIT
// Description: A diamond lattice of white flour dots is set on the outgoing picture, then flour lines are laid stroke by stroke between the dots, bending round every other dot into a loop; the lines carry the incoming picture and swell until the loops close over their dots
// Tags: pattern, drawing, lines, dots, craft
// Preview: 0.45

// @range(3, 14) Number of dots across the height of the frame
uniform float dots; // = 7.0
// @range(0, 0.3) How far the lines bend round the dots, in dot spacings
uniform float curl; // = 0.2
// @range(0, 0.15) Hand tremor of the lines, in dot spacings
uniform float wobble; // = 0.06
// @color Color of the flour dots and line rims (its alpha is its strength)
uniform vec4 flour; // = vec4(0.97, 0.95, 0.9, 1.0)

const float PI = 3.14159265;

float hash11(float n) {
  n = fract(n * 0.1031);
  n *= n + 33.33;
  n *= n + n;
  return fract(n);
}

float hash21(vec2 p) {
  vec3 q = fract(vec3(p.xyx) * 0.1031);
  q += dot(q, q.yzx + 33.33);
  return fract((q.x + q.y) * q.z);
}

// Neighbouring strands bend in opposite phase, so every other dot gets a round loop.
vec3 strands(float u, float v, float L, float fam, float p, float aa) {
  float sd = 1e3;
  float k0 = floor(u);
  // wide enough to cover every point, however far the bends push the strands
  float full = 0.56 + curl + wobble;
  float swell = full * smoothstep(0.25, 1.0, p);
  // two neighbours each side: at high curl and wobble a strand's shadow reaches past the next one
  for (int i = -2; i <= 2; i++) {
    float k = k0 + float(i);
    float sg = mod(k, 2.0) < 0.5 ? 1.0 : -1.0;
    float h = hash11(k * 7.13 + fam * 91.7);
    float off = curl * sg * cos(PI * v) + wobble * sin(v * 1.9 + h * 6.283) * sin(v * 0.7 + k);
    float slope = curl * PI * sin(PI * v);
    float d = abs(u - (k + 0.5 + off)) / sqrt(1.0 + slope * slope);
    float t0 = 0.02 + 0.3 * h + fam * 0.05;
    float head = mix(-L - 0.6, L + 0.6, smoothstep(t0, t0 + 0.3, p));
    // the hand lays alternate strands in opposite directions
    float behind = head - sg * v;
    float w = max(0.07, swell) * smoothstep(0.0, 0.5, behind);
    w = max(w, full * smoothstep(0.9, 1.0, p));
    // signed distance to the union of the laid strands, so a rim never runs inside a neighbour
    sd = min(sd, d - w + 4.0 * (1.0 - smoothstep(0.0, 0.02, w)));
  }
  return vec3(
    1.0 - smoothstep(-2.0 * aa, 0.0, sd),
    1.0 - smoothstep(0.0, 0.045 + aa, abs(sd)),
    1.0 - smoothstep(0.0, 0.12, sd)
  );
}

vec4 transition(vec2 uv) {
  vec2 q = (uv - 0.5) * vec2(ratio, 1.0) * dots;
  float u = (q.x + q.y) * 0.70710678 + 0.5;
  float v = (q.x - q.y) * 0.70710678 + 0.5;
  float L = (0.5 * ratio + 0.5) * dots * 0.70710678 + 1.0;
  float aa = 0.0017 * dots;

  vec3 a = strands(u, v, L, 0.0, progress, aa);
  vec3 b = strands(v, u, L, 1.0, progress, aa);
  float band = max(a.x, b.x);
  float rim = max(a.y * (1.0 - b.x), b.y * (1.0 - a.x));

  vec4 c = mix(getFromColor(uv), getToColor(uv), band);
  float fade = 1.0 - smoothstep(0.85, 1.0, progress);
  // flour stands proud of the ground: a soft shadow just outside each laid line
  c.rgb *= 1.0 - 0.25 * flour.a * max(a.z, b.z) * (1.0 - band) * fade;

  float grain = hash21(floor(uv * vec2(ratio, 1.0) * 300.0));
  float rimA = rim * (0.55 + 0.45 * grain) * fade;

  vec2 g = fract(vec2(u, v)) - step(0.5, fract(vec2(u, v)));
  float dotA = (1.0 - smoothstep(0.07, 0.1, length(g))) * smoothstep(0.0, 0.12, progress);
  dotA *= (0.6 + 0.4 * grain) * (1.0 - band);

  return mix(c, vec4(flour.rgb, max(c.a, flour.a)), max(rimA, dotA) * flour.a);
}
