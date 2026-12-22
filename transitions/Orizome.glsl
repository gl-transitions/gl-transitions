// Author: gre
// License: MIT
// Description: Two dyes soak into the outgoing image and spread as a mirrored, kaleidoscopic pattern of large soft blots, which clear from their centers onto the incoming image and merge
// Tags: dye, kaleidoscope, organic, pattern

// @range(1, 6) Blots along the shorter side of the frame
uniform float repeats; // = 2.2
// @color First dye
uniform vec4 dyeColor; // = vec4(0.93, 0.16, 0.5, 1.0)
// @color Second dye
uniform vec4 dyeColor2; // = vec4(0.08, 0.42, 0.82, 1.0)

const float PI = 3.14159265;

float hash(vec2 p) {
  vec3 q = fract(p.xyx * 0.1031);
  q += dot(q, q.yzx + 33.33);
  return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = fract(p);
  f = f * f * (3.0 - 2.0 * f);
  return mix(
    mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
    mix(hash(i + vec2(0.0, 1.0)), hash(i + 1.0), f.x),
    f.y
  );
}

vec4 transition(vec2 uv) {
  vec2 p = (uv - 0.5) * vec2(ratio, 1.0) / min(ratio, 1.0) * repeats;
  vec2 c = cos(PI * p);

  // Mirrored coordinates with rounded turns: a plain abs() would crease the dye along the axes
  vec2 t = acos(0.996 * c) / PI;
  float gap = sqrt((t.x - t.y) * (t.x - t.y) + 0.001);
  // Turned so that the noise cells don't line up with the axes
  vec2 q = mat2(0.4, 0.3, -0.3, 0.4) * vec2(t.x + t.y + gap, t.x + t.y - gap) + 20.96;
  float n = noise(q * 5.0) * 0.65 + noise(q * 14.0) * 0.35 - 0.5;

  // Squared distances to the points of each dye, periodic and smooth everywhere
  float m = c.x * c.y;
  vec2 d = 0.2 * vec2(1.0 - m, 1.0 + m) + 1e-5;
  // sin(2 * angle)^2 around every point
  vec2 s = 1.0 - c * c + 1e-4;
  float petal = 4.0 * s.x * s.y / ((s.x + s.y) * (s.x + s.y));
  // Four soft petals on the second dye only: equal blots would meet along straight lines
  d *= vec2(1.0, 0.75 + 0.5 * petal * petal) + 0.35 * s.x * s.y;
  vec2 w = 1.0 / (d * d);
  float reach = inversesqrt(sqrt(w.x + w.y)) * (1.0 + 0.6 * n);

  float lag = noise(p * 1.3 + 20.0) - 0.5;
  // Slower in the middle, where the dye covers the most ground at once
  float grow = progress * (1.8 - progress * (2.0 - 1.2 * progress));
  float f = grow * (0.78 + 0.35 * lag * (1.0 - progress)) - reach;

  float front = smoothstep(0.0, 0.1, f);
  float clear = smoothstep(0.07, 0.27, f);
  float rim = front * (1.0 - smoothstep(0.06, 0.16, f));
  // Premultiplied, so that a transparent dye does not darken the other one where they meet
  vec4 dye = mix(
    vec4(dyeColor.rgb, 1.0) * dyeColor.a,
    vec4(dyeColor2.rgb, 1.0) * dyeColor2.a,
    smoothstep(0.25, 0.75, w.y / (w.x + w.y))
  );
  dye.rgb *= 1.0 - 0.25 * rim;
  dye *= 0.92 * (1.0 - clear);
  vec4 from = getFromColor(uv);
  vec4 soaked = mix(from, getToColor(uv), smoothstep(0.02, 0.18, f));
  return mix(from, soaked * (1.0 - dye.a) + dye, front);
}
