// Author: gre
// License: MIT
// Description: A waterfall firework is lit along the top of the outgoing picture: the fuse catches in the middle and burns out to both sides, a curtain of golden sparks pours down over the frame, and the picture behind turns into the incoming one before the last sparks fall away
// Tags: fireworks, festival, celebration, sparks, light, reveal

// @range(0.0, 1.0) Density of the falling sparks
uniform float density; // = 0.6
// @range(0.0, 1.0) Length of the spark streaks
uniform float streak; // = 0.5
// @color Color of fresh sparks
uniform vec4 hotColor; // = vec4(1.0, 0.9, 0.62, 1.0)
// @color Color the sparks cool to as they fall
uniform vec4 coolColor; // = vec4(1.0, 0.42, 0.08, 1.0)

const float SPREAD = 0.1;
const float BURN = 0.6;
const float V0 = 2.5;
const float G = 12.0;

float scHash(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * 0.1031);
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.x + p3.y) * p3.z);
}

float scNoise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = p - i;
  f = f * f * (3.0 - 2.0 * f);
  return mix(mix(scHash(i), scHash(i + vec2(1.0, 0.0)), f.x),
             mix(scHash(i + vec2(0.0, 1.0)), scHash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float scIgnite(float x) {
  return SPREAD * abs(x - 0.5) * 2.0;
}

float scEmit(float te, float ign) {
  return smoothstep(ign, ign + 0.025, te) * (1.0 - smoothstep(ign + BURN - 0.1, ign + BURN, te));
}

// closed-form fall time from the fuse down to height y under gravity
float scAge(float y) {
  float d = 1.0 - y;
  return (sqrt(V0 * V0 + 2.0 * G * d) - V0) / G;
}

vec4 transition(vec2 uv) {
  float t = progress;
  float age = scAge(uv.y);
  float te = t - age;
  float ign = scIgnite(uv.x);
  float v = V0 + G * age;

  float sparks = 0.0;
  float glow = 0.0;
  float shutter = 0.003 + 0.012 * streak;
  for (int l = 0; l < 3; l++) {
    float fl = float(l);
    float cw = 0.008 + 0.003 * fl;
    float period = 0.011 + 0.005 * fl;
    float px = uv.x * ratio + 0.37 * fl;
    float ci = floor(px / cw);
    // a spark is only drawn by its own cell, so it fades out before the cell edge
    float win = 1.0 - smoothstep(0.3, 0.5, abs(px / cw - ci - 0.5));
    float ph = scHash(vec2(ci, 3.1 + fl));
    float q = te / period + ph;
    float k = floor(q);
    float f = q - k;
    for (int j = 0; j < 3; j++) {
      float kk = k - float(j);
      float ff = f + float(j);
      float h1 = scHash(vec2(ci, kk * 1.37 + 11.0 + fl));
      float h2 = scHash(vec2(ci + 27.0 + fl, kk * 0.73));
      float h3 = scHash(vec2(ci * 0.31 + 41.0 + fl, kk));
      float sx = (ci + 0.5 + 0.3 * (h1 - 0.5) + 0.8 * (h3 - 0.5) * age) * cw;
      float dx = px - sx;
      float emitT = (kk - ph) * period;
      // the fuse thins out rather than dims, so sparks never pop mid-fall
      float on = step(1.0 - density * scEmit(emitT, scIgnite((sx - 0.37 * fl) / ratio)), h2 * 0.998 + 0.001 * h1 + 0.001);
      float dt = ff * period;
      float dy = dt * v;
      float w = 0.0008 + 0.0005 * h3;
      float tail = exp(-dt / shutter) * (1.0 - smoothstep(2.2, 3.0, ff));
      float b = win * on * (0.4 + 0.6 * h1 * h1 + 1.5 * step(0.93, h1)) * (0.7 + 0.3 * sin(age * 70.0 + h1 * 40.0));
      sparks += b * (exp(-dx * dx / (w * w)) * tail + 2.5 * exp(-(dx * dx + dy * dy) / (4.0 * w * w)));
      glow += b * exp(-dx * dx / 0.000008) * tail;
    }
  }
  float cool = smoothstep(0.0, 0.2, age);
  sparks *= 1.0 - 0.35 * cool;

  float curtain = scEmit(te, ign);
  float passed = clamp((te - ign - 0.1) / (BURN - 0.24), 0.0, 1.0);
  vec2 nq = uv * vec2(ratio, 1.0);
  // stretched along the fall so the picture changes in runs under the sparks
  float n = 0.6 * scNoise(nq * vec2(28.0, 3.0)) + 0.4 * scNoise(nq * vec2(7.0, 5.0));
  float m = smoothstep(0.0, 0.25, 1.5 * passed - 0.25 + 0.4 * (n - 0.5));
  vec4 ca = getFromColor(uv);
  vec4 cb = getToColor(uv);
  vec4 bg = mix(vec4(ca.rgb * ca.a, ca.a), vec4(cb.rgb * cb.a, cb.a), m);

  vec4 hot = vec4(hotColor.rgb * hotColor.a, hotColor.a);
  vec4 warm = vec4(coolColor.rgb * coolColor.a, coolColor.a);
  float fr = (t - ign) / 0.008;
  float front = exp(-fr * fr) * smoothstep(0.0, 0.03, t);
  float fy = (1.0 - uv.y) / 0.004;
  float burning = scEmit(t, ign);
  float fuse = (0.8 * burning + 1.5 * front) * exp(-fy * fy) + (0.22 * burning + 0.5 * front) * exp(-(1.0 - uv.y) * 9.0);
  vec4 light = clamp(min(sparks, 1.0) * mix(hot, warm, cool) + (0.25 * glow + 0.1 * curtain) * warm + fuse * hot, 0.0, 1.0);
  vec3 prem = bg.rgb * (1.0 - 0.3 * curtain);
  prem = 1.0 - (1.0 - prem) * (1.0 - light.rgb);
  float alpha = bg.a + light.a * (1.0 - bg.a);
  return vec4(alpha > 0.0 ? min(prem / alpha, 1.0) : vec3(0.0), alpha);
}
