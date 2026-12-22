// Author: gre
// License: MIT
// Description: A spacecraft breaks up on re-entry over the outgoing picture: white-hot fragments tear across the frame side by side, shedding sparks, each dragging a turbulent wake of yellow, orange and magenta plasma that widens behind it and cools into the incoming picture
// Tags: space, plasma, fire, streaks

// @range(-60, 60) Angle of the fall in degrees
uniform float angle; // = -24.0
// @range(0.3, 2) How long the wakes stay incandescent
uniform float heat; // = 1.0
// @color White-hot fragments and their sparks
uniform vec4 coreColor; // = vec4(1.0, 0.98, 0.9, 1.0)
// @color Hot plasma close to the fragments
uniform vec4 hotColor; // = vec4(1.0, 0.72, 0.28, 1.0)
// @color Cooler plasma at the edges of the wakes
uniform vec4 coolColor; // = vec4(0.86, 0.2, 0.5, 1.0)

const float LANES = 9.0;
const float SPARK_CELLS = 16.0;

float hash1(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * 0.1031);
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 x) {
  vec2 i = floor(x);
  vec2 f = x - i;
  f = f * f * (3.0 - 2.0 * f);
  return mix(mix(hash1(i), hash1(i + vec2(1.0, 0.0)), f.x),
             mix(hash1(i + vec2(0.0, 1.0)), hash1(i + vec2(1.0, 1.0)), f.x), f.y);
}

vec2 mirror(vec2 v) {
  return 1.0 - abs(1.0 - abs(v));
}

vec4 transition(vec2 uv) {
  vec2 asp = vec2(ratio, 1.0);
  float a = radians(angle);
  vec2 dir = vec2(cos(a), sin(a));
  vec2 side = vec2(-dir.y, dir.x);
  vec2 p = (uv - 0.5) * asp;
  vec2 q = vec2(dot(p, dir), dot(p, side));
  float halfL = 0.5 * (dir.x * ratio + abs(dir.y));
  float halfW = 0.5 * (abs(dir.y) * ratio + dir.x);
  float gap = 2.0 * halfW / LANES;
  float spread = 0.82 + 0.18 * smoothstep(-halfL, halfL, q.x);

  float cover = 0.0;
  float merged = 0.0;
  float temp = 0.0;
  float white = 0.0;
  for (int i = 0; i < 9; i++) {
    float k = float(i);
    float h = hash1(vec2(k, 1.3));
    float h2 = hash1(vec2(k, 8.1));
    float b0 = (k + 0.5 + 0.5 * (h - 0.5)) * gap - halfW;
    float t0 = 0.64 * fract(k * 0.618 + 0.09) - 0.03;
    float speed = (2.0 * halfL + 0.3) / (0.36 + 0.14 * h2);
    // start where the lane enters the frame, so no fragment is late in a corner
    vec2 n = side * b0 * 0.82;
    float enter = max((-0.5 * ratio - n.x) / dir.x, (-0.5 - n.y * sign(dir.y)) / max(abs(dir.y), 0.01));
    float head = max(enter, -halfL) - 0.03 + speed * (progress - t0);
    float behind = head - q.x;
    if (behind < -0.1) continue;
    float y = q.y - b0 * spread;
    float past = max(behind, 0.0);
    float age = past / speed;
    float w = 0.012 + gap * (0.95 * pow(age * 2.0, 0.6) + 0.9 * age) * (0.8 + 0.4 * h);
    if (abs(y) > w * 2.2 + 0.09) continue;
    float churn = vnoise(vec2(q.x * 7.0 + progress * 9.0 + k * 13.0, q.y * 17.0)) - 0.5
                + 0.5 * (vnoise(vec2(q.x * 19.0 + progress * 14.0, q.y * 46.0 + k * 7.0)) - 0.5);
    float e = abs(y) / w + churn * mix(0.9, 0.55, smoothstep(0.04, 0.16, w)) * smoothstep(0.0, 0.12, past);
    float nose = smoothstep(-0.004, 0.012, behind);
    // the noise steepens e, so the edge needs this much of it to stay a pixel wide in small frames
    float soft = min(0.1 + 0.005 / w, 0.6);
    float wake = (1.0 - smoothstep(1.0 - soft, 1.0, e)) * nose;
    float rim = exp(-abs(e - 1.0 + 0.7 * soft) * w / 0.016);
    float cooled = age * 9.0 / heat;
    temp = max(temp, max(wake * exp(-cooled) * (1.0 + 0.6 * churn), rim * nose * exp(-0.9 * cooled) * 0.7));
    cover = max(cover, wake);
    // neighbouring wakes add up, which closes the slivers left between them
    merged += max(1.0 - e / 2.2, 0.0) * smoothstep(0.02, 0.08, w);

    float blunt = length(vec2(min(behind, 0.0) * 1.6 + past * 0.16, y)) / (0.013 + 0.01 * h2);
    white = max(white, exp(-blunt * blunt * 0.8));
    temp = max(temp, 0.78 * exp(-blunt * 0.35) - 0.06);

    // sparks drift along with the wake, slower than the fragment that shed them
    float sx = (q.x - 0.15 * progress) * SPARK_CELLS;
    float cell = floor(sx);
    float fx = sx - cell - 0.5;
    float sy = y - (hash1(vec2(cell, k)) - 0.5) * (0.03 + 2.2 * w);
    float spark = exp(-abs(sy) / 0.0026) * exp(-abs(fx) * 4.0) * (1.0 - 4.0 * fx * fx);
    white = max(white, spark * nose * exp(-age * 9.0) * 1.2);
  }

  cover = max(cover, smoothstep(0.57, 0.68, merged + 0.7 * smoothstep(0.75, 1.0, progress)));
  cover *= smoothstep(0.0, 0.015, progress);
  float glow = smoothstep(0.0, 0.04, progress) * (1.0 - smoothstep(0.93, 1.0, progress));
  temp = clamp(temp, 0.0, 1.0) * glow;
  white = clamp(white, 0.0, 1.0) * glow;

  vec4 c0 = getFromColor(mirror(uv + dir / asp * temp * 0.02));
  vec4 c1 = getToColor(mirror(uv - dir / asp * temp * 0.05));
  vec4 col = mix(vec4(c0.rgb * c0.a, c0.a), vec4(c1.rgb * c1.a, c1.a), cover);
  col.rgb /= max(col.a, 1e-4);
  vec4 plasma = mix(coolColor, hotColor, smoothstep(0.2, 0.65, temp));
  plasma = mix(plasma, coreColor, smoothstep(0.65, 1.0, temp));
  col.rgb = mix(col.rgb, plasma.rgb, smoothstep(0.05, 0.6, temp) * 0.95 * plasma.a);
  col.rgb = mix(col.rgb, coreColor.rgb, white * coreColor.a);
  return col;
}
