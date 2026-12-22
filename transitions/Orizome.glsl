// Author: gre
// License: MIT
// Description: Two dyes soak into the outgoing image and spread as a mirrored, kaleidoscopic pattern of feathered flowers, which merge and clear from their hearts onto the incoming image
// Tags: dye, kaleidoscope, organic, pattern

// @range(1, 6) Flowers along the shorter side of the frame
uniform float repeats; // = 2.0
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
  vec2 c = cos(PI * vec2(p.x + p.y, p.x - p.y));

  // Mirrored coordinates with rounded turns: a plain abs() would crease the dye along the axes
  vec2 t = acos(0.996 * c) / PI;
  float gap = sqrt((t.x - t.y) * (t.x - t.y) + 0.001);
  // Turned so that the noise cells don't line up with the axes
  vec2 q = mat2(0.4, 0.3, -0.3, 0.4) * vec2(t.x + t.y + gap, t.x + t.y - gap) + 36.06;

  // Squared distances to the three families of dye points, periodic and smooth everywhere
  vec3 d = vec3(2.0 - c.x - c.y, 2.0 + c.x + c.y, 1.0 + c.x * c.y) + 1e-4;
  vec2 near = 1.0 - c;
  vec2 far = 1.0 + c;
  // cos(4 * angle) around each point, then cos(8 * angle)
  vec3 lobe = 1.0 - vec3(8.0 * near.x * near.y, 8.0 * far.x * far.y, 2.0 * near.x * near.y * far.x * far.y) / (d * d);
  lobe = 2.0 * lobe * lobe - 1.0;
  // Squared so that the notches are narrow and the petals round
  vec3 notch = 0.5 - 0.5 * lobe;
  notch *= notch;
  d *= vec3(0.14, 0.19, 0.3) * (1.0 + vec3(1.0, 0.8, 0.8) * notch);
  // Soft minimum, since a hard one meets along straight lines
  vec3 w = 1.0 / (d * d);
  float sum = w.x + w.y + w.z;
  float reach = inversesqrt(sqrt(sum));

  float n = noise(q * 6.0 + 3.0) * 0.42 + noise(q * 15.0 + 9.0) * 0.4 + noise(q * 34.0) * 0.18 - 0.5;
  float lag = noise(p * 1.3 + 20.0) - 0.5;
  // Slower in the middle, where the flowers cover the most ground at once
  float grow = progress * (1.8 - progress * (2.0 - 1.2 * progress));
  float f = grow * (0.875 + 0.35 * lag * (1.0 - progress)) - reach * (1.0 + 0.5 * n);

  float front = smoothstep(0.0, 0.07, f);
  float clear = smoothstep(0.05, 0.32, f + 0.12 * n);
  float rim = front * (1.0 - smoothstep(0.05, 0.13, f));
  // Premultiplied, so that a transparent dye does not darken the other one where they meet
  vec4 dye = mix(
    vec4(dyeColor.rgb, 1.0) * dyeColor.a,
    vec4(dyeColor2.rgb, 1.0) * dyeColor2.a,
    smoothstep(0.25, 0.75, w.y / sum)
  );
  dye.rgb *= 1.0 - 0.25 * rim;
  dye *= 0.92 * (1.0 - clear);
  vec4 from = getFromColor(uv);
  vec4 soaked = mix(from, getToColor(uv), smoothstep(0.02, 0.18, f));
  return mix(from, soaked * (1.0 - dye.a) + dye, front);
}
