// Author: gre
// License: MIT
// Description: Glass cat's-eye marbles of different sizes race across the frame, overtaking one another: each shows the picture upside down through its glass while twisted ribbons of color turn inside it, and rolls the incoming picture out behind it
// Tags: game, toy, glass, roll, race
// Preview: 0.45

// @range(3.0, 8.0) Number of marbles, more of them in portrait
uniform float marbles; // = 4.0
// @range(0.0, 1.0) How much the marbles overtake one another
uniform float rivalry; // = 0.8
// @color Color of the first ribbon in the glass
uniform vec4 ribbonA; // = vec4(1.0, 0.45, 0.1, 1.0)
// @color Color of the second ribbon in the glass
uniform vec4 ribbonB; // = vec4(0.1, 0.6, 0.95, 1.0)
// @color Color of the third ribbon in the glass
uniform vec4 ribbonC; // = vec4(1.0, 0.95, 0.8, 1.0)

const float TAU = 6.2831853;
// about one pixel in a 225 px high thumbnail
const float AA = 0.004;

// straight-alpha over, so ribbons on transparent pixels keep their color
vec4 over(vec4 under, vec3 rgb, float a) {
  float alpha = a + under.a * (1.0 - a);
  return vec4((rgb * a + under.rgb * under.a * (1.0 - a)) / max(alpha, 1e-4), alpha);
}

vec4 ribbons(vec3 q, float seed) {
  float a = (atan(q.x, q.z) + q.y * 2.6 + seed * 5.0) * 3.0 / TAU;
  float s = abs(fract(a) - 0.5) * 2.0;
  float id = mod(floor(a) + 3.0 + floor(seed * 3.0), 3.0);
  vec4 c = id < 0.5 ? ribbonA : (id < 1.5 ? ribbonB : ribbonC);
  return vec4(c.rgb, c.a * (1.0 - smoothstep(0.34, 0.46, s)) * (1.0 - smoothstep(0.75, 0.95, abs(q.y))));
}

float wind(float x) {
  return 0.045 * sin(x * 5.0 + 0.6);
}

vec4 marble(vec2 e, vec2 c, float r, float seed) {
  float l = min(length(e), 1.0);
  float z = sqrt(1.0 - l * l);
  float cr = cos(c.x / r);
  float sr = sin(c.x / r);
  vec2 u = (c - e * r * (0.6 + 0.9 * l * l)) / vec2(ratio, 1.0);
  // folded back into the frame when the lens looks past its border
  u = 1.0 - abs(1.0 - abs(u));
  vec4 g = mix(getFromColor(u), getToColor(u), smoothstep(-0.7, 0.7, -e.x));
  g.rgb = g.rgb * 0.85 + 0.12;

  vec2 b = e * 1.25;
  vec4 back = ribbons(vec3(b.x * cr + z * sr, b.y, b.x * sr - z * cr), seed);
  g = over(g, back.rgb * 0.6, 0.6 * back.a);
  vec4 front = ribbons(vec3(b.x * cr - z * sr, b.y, b.x * sr + z * cr), seed);
  g = over(g, front.rgb * (0.65 + 0.4 * z), 0.88 * front.a);

  float rim = 1.0 - z;
  g.rgb *= 1.0 - 0.55 * smoothstep(0.75, 1.0, l);
  g.rgb += 0.45 * rim * rim * rim * smoothstep(-0.2, 0.9, dot(e, vec2(0.55, -0.75)));
  vec2 hp = e - vec2(-0.38, 0.45);
  g.rgb += 0.9 * exp(-dot(hp, hp) * 42.0) + 0.12 * exp(-dot(hp, hp) * 5.0);
  return vec4(min(g.rgb, 1.0), g.a);
}

vec4 transition(vec2 uv) {
  vec2 p = vec2(uv.x * ratio, uv.y);
  float n = floor(ratio < 1.0 ? marbles * 1.6 : marbles);
  float h = 1.0 / n;
  float t = progress;
  float reveal = 0.0;
  float dark = 0.0;
  float spot = 0.0;
  vec4 glass = vec4(0.0);
  float cover = 0.0;

  for (int k = 0; k < 12; k++) {
    float i = float(k);
    if (i > n - 0.5) break;
    float seed = fract(i * 0.618034 + 0.12);
    float r = h * (0.62 + 0.2 * fract(i * 0.7548 + 0.1));
    float lane = (i + 0.5) * h;

    // above 0.15 the slowest marbles would roll backwards
    float s = t + rivalry * 0.15 * (sin(TAU * (t + seed)) - sin(TAU * seed));
    s = mix(s, t, t * t * t);
    float x = -1.3 * r + s * (ratio + 2.75 * r);
    vec2 c = vec2(x, lane + wind(x));
    vec2 d = p - c;

    // every lane winds alike, so the swaths always overlap and leave no gap
    float side = p.y - lane - wind(p.x);
    float swath = abs(side) - r * 0.86;
    // the outer lanes reach the frame border, trailing back where the marble cannot hide the front
    float lag = 0.0;
    if ((k == 0 && side < 0.0) || (i > n - 1.5 && side > 0.0)) {
      lag = max(swath, 0.0);
      swath = -1.0;
    }
    reveal = max(reveal, smoothstep(0.0, 2.0 * AA, -d.x - lag) * (1.0 - smoothstep(-AA, AA, swath)));

    vec2 e = d / r;
    dark = max(dark, 0.45 * (1.0 - smoothstep(0.75, 1.12, length(e - vec2(-0.12, -0.16)))));
    vec2 sp = e - vec2(0.55, -0.75);
    spot += 0.35 * exp(-dot(sp, sp) * 9.0);

    float a = 1.0 - smoothstep(-2.0 * AA, 0.0, length(d) - r);
    if (a > 0.0) {
      glass = mix(glass, marble(e, c, r, seed), a);
      cover = mix(cover, 1.0, a);
    }
  }
  vec4 col = mix(getFromColor(uv), getToColor(uv), reveal);
  col.rgb = col.rgb * (1.0 - dark) + spot * dark * 0.8;
  return col * (1.0 - cover) + glass;
}
