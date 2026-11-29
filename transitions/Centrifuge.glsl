// Author: gre
// License: MIT
// Description: The outgoing picture is spun like a sample in a centrifuge and separates by weight: its darkest parts let go first and are flung outward in curving spiral streaks, lighter and lighter parts follow, and the incoming picture shows where they left
// Tags: spin, centrifuge, luminance, streaks, reveal

// @range(0, 1) How much the order the parts let go follows their darkness, rather than their distance from the center
uniform float separation; // = 0.85
// @range(0, 1) Turns the drum makes over the transition
uniform float spin; // = 0.3
// @range(0, 3) How far the flung parts lag behind the spin, curving their streaks
uniform float twist; // = 1.5

const int TAPS = 16;
const float SOFT = 0.1;
const float TAU = 6.283185307179586;
const int BLUR = 6;

vec2 mirror(vec2 v) {
  return 1.0 - abs(1.0 - mod(v, 2.0));
}

vec2 toUv(float r, float a) {
  return mirror(vec2(cos(a), sin(a)) * r / vec2(ratio, 1.0) + 0.5);
}

float luma(vec3 c) {
  return dot(c, vec3(0.299, 0.587, 0.114));
}

float letGo(float l, vec2 range, float r0, float rmax) {
  float tone = clamp((l - range.x) / max(range.y - range.x, 0.05), 0.0, 1.0);
  float o = mix(0.5, tone, separation) * 0.8 + 0.2 * (1.0 - min(r0 / rmax, 1.0));
  return SOFT + 0.84 * o;
}

float flight(float t, float rmax, float p) {
  float s = max(p - t, 0.0);
  return 24.0 * rmax * s * s;
}

vec4 transition(vec2 uv) {
  float p = progress;
  vec2 q = (uv - 0.5) * vec2(ratio, 1.0);
  float r = length(q);
  float a = atan(q.y, q.x) - TAU * spin * p * p;
  float rmax = 0.5 * length(vec2(ratio, 1.0));

  // tone range of the picture from a coarse survey, so every picture spreads its let-go over the whole transition
  float s0 = luma(getFromColor(vec2(0.5)).rgb);
  float s1 = luma(getFromColor(vec2(0.25, 0.25)).rgb);
  float s2 = luma(getFromColor(vec2(0.75, 0.25)).rgb);
  float s3 = luma(getFromColor(vec2(0.25, 0.75)).rgb);
  float s4 = luma(getFromColor(vec2(0.75, 0.75)).rgb);
  vec2 range = vec2(min(min(min(s0, s1), min(s2, s3)), s4), max(max(max(s0, s1), max(s2, s3)), s4));

  vec2 at = toUv(r, a);
  float smear = 0.08 * TAU * spin * p;
  vec4 here = vec4(0.0);
  for (int k = 0; k < BLUR; k++) {
    here += getFromColor(toUv(r, a + (float(k) / float(BLUR - 1) - 0.5) * smear));
  }
  here /= float(BLUR);
  vec2 o = vec2(0.05) / vec2(ratio, 1.0);
  float l = 0.2 * luma(here.rgb) + 0.2 * luma(
    getFromColor(mirror(at + o)).rgb + getFromColor(mirror(at - o)).rgb +
    getFromColor(mirror(at + vec2(o.x, -o.y))).rgb + getFromColor(mirror(at - vec2(o.x, -o.y))).rgb);
  float t = letGo(l, range, r, rmax);
  float stay = 1.0 - smoothstep(t - SOFT, t + SOFT, p);

  float reach = min(flight(0.0, rmax, p), 0.32 * rmax);
  vec4 streak = vec4(0.0);
  float wsum = 0.0;
  float gap = max(reach / float(TAPS), 0.001);
  for (int i = 0; i < TAPS; i++) {
    float d = (float(i) + 1.0) / float(TAPS) * reach;
    float r0 = r - d;
    if (r0 < 0.0) break;
    vec4 c = getFromColor(toUv(r0, a + twist * d / (r0 + 0.3) + (mod(float(i), 2.0) - 0.5) * smear));
    float f = flight(letGo(luma(c.rgb), range, r0, rmax) - SOFT, rmax, p);
    float tail = 0.7 * f + 2.0 * gap;
    float w = smoothstep(f - tail, f - 0.4 * tail, d) * (1.0 - smoothstep(f - gap, f + gap, d));
    w *= smoothstep(0.0, gap, f) * smoothstep(0.0, 2.0 * gap, r0) * (1.0 - smoothstep(0.03 * rmax, 0.3 * rmax, f));
    streak += c * w;
    wsum += w;
  }
  vec4 flung = wsum > 0.0 ? streak / wsum : vec4(0.0);
  vec4 under = mix(getToColor(uv), flung, min(wsum, 1.0));
  return mix(under, here, stay);
}
