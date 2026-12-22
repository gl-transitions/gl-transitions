// Author: gre
// License: MIT
// Description: A chrome pinball pings between pop bumpers standing on the outgoing picture: each hit lights a bumper, kicks the picture and fires neon rings whose bands show the incoming picture and thicken until all the bursts join up
// Tags: game, pinball, arcade, neon, rings

// @range(0, 2) How hard each hit kicks the picture outward
uniform float kick; // = 1.0
// @range(0, 1.5) Brightness of the neon light
uniform float glow; // = 1.0
// @color Neon color of the 1st, 4th and 7th bumpers hit
uniform vec4 colorA; // = vec4(1.0, 0.25, 0.5, 1.0)
// @color Neon color of the 2nd and 5th bumpers hit
uniform vec4 colorB; // = vec4(0.15, 0.85, 1.0, 1.0)
// @color Neon color of the 3rd and 6th bumpers hit
uniform vec4 colorC; // = vec4(1.0, 0.78, 0.15, 1.0)
// @color Color of the ball and its streak
uniform vec4 ballColor; // = vec4(0.93, 0.96, 1.0, 1.0)

const float FIRST_HIT = 0.05;
const float HIT_EVERY = 0.095;
const float RING_PERIOD = 0.075;
// half a pixel on a 225 px high thumbnail, still crisp at 1080p
const float SOFT = 0.0024;

// -1 and 7 are the points off the frame where the ball enters and leaves
vec2 bumperAt(float i) {
  vec2 c = vec2(-0.15, 1.05);
  if (i > 6.5) c = vec2(1.15, 1.1);
  else if (i > 5.5) c = vec2(0.5, 0.88);
  else if (i > 4.5) c = vec2(0.6, 0.14);
  else if (i > 3.5) c = vec2(0.13, 0.22);
  else if (i > 2.5) c = vec2(0.88, 0.34);
  else if (i > 1.5) c = vec2(0.4, 0.47);
  else if (i > 0.5) c = vec2(0.8, 0.79);
  else if (i > -0.5) c = vec2(0.17, 0.74);
  return ratio < 1.0 ? vec2(c.y * ratio, c.x) : vec2(c.x * ratio, c.y);
}

vec4 bumperColor(float i) {
  float m = mod(i, 3.0);
  return m < 0.5 ? colorA : (m < 1.5 ? colorB : colorC);
}

vec2 mirrored(vec2 uv) {
  return 1.0 - abs(1.0 - abs(uv));
}

float disc(float d, float radius) {
  return 1.0 - smoothstep(radius - SOFT, radius + SOFT, d);
}

// straight alpha: over a transparent image the paint keeps its own color
vec4 over(vec4 col, vec3 paint, float a) {
  float alpha = a + col.a * (1.0 - a);
  return vec4(mix(col.rgb, min(paint, 1.0), a / max(alpha, 0.0001)), alpha);
}

vec3 bumperTop(vec2 q, float size, vec3 neon) {
  float d = length(q);
  // three angle doublings give cos(8 * angle) without atan
  vec2 z = q / max(d, 0.0001);
  z = vec2(z.x * z.x - z.y * z.y, 2.0 * z.x * z.y);
  z = vec2(z.x * z.x - z.y * z.y, 2.0 * z.x * z.y);
  float spokes = smoothstep(-0.3, 0.3, z.x * z.x - z.y * z.y);
  vec3 c = mix(neon * 0.75, vec3(1.0), spokes);
  c = mix(mix(c, vec3(0.97), 0.85), c, disc(d, size * 0.8));
  c = mix(c, neon * 0.9 + 0.1, disc(d, size * 0.46));
  vec2 h = q / size - vec2(-0.25, 0.3);
  return c + 0.35 * exp(-dot(h, h) * 14.0);
}

vec4 transition(vec2 uv) {
  vec2 p = vec2(uv.x * ratio, uv.y);
  float unit = min(1.0, sqrt(ratio * 0.6));
  float bumperRadius = 0.058 * unit;
  float ballRadius = 0.026 * unit;
  float leaving = smoothstep(0.84, 1.0, progress);
  float shown = smoothstep(0.0, FIRST_HIT, progress) * (1.0 - leaving * leaving);
  float calm = 1.0 - smoothstep(0.78, 1.0, progress);
  float spread = 0.75 + 0.25 * min(ratio, 1.0);
  // the bumpers spread apart with the width, so a banner needs a longer last push
  float closing = 0.25 * max(1.0, 0.55 * ratio) * smoothstep(0.75, 1.0, progress);
  float finish = smoothstep(0.7, 1.0, progress);

  float inside = 0.0;
  vec2 push = vec2(0.0);
  vec3 light = vec3(0.0);
  vec4 cap = vec4(0.0);
  vec2 ball = vec2(-9.0);
  float streak = 0.0;
  vec2 before = bumperAt(-1.0);
  vec2 here = bumperAt(0.0);
  vec2 bounce = before;
  float leg = (progress - FIRST_HIT) / HIT_EVERY;

  for (int k = 0; k < 8; k++) {
    float i = float(k);
    vec2 next = bumperAt(i + 1.0);

    if (abs(leg - i) < 2.0) {
      // the ball touches the bumper on the side that faces both its legs
      vec2 hit = k == 7 ? here : here + (bumperRadius + ballRadius) * normalize(normalize(before - here) + normalize(next - here));
      float along = k == 0 && leg < 0.0 ? progress / FIRST_HIT : leg - i + 1.0;
      if (along > 0.0 && (along <= 2.0 || k == 7)) {
        float span = length(hit - bounce);
        vec2 heading = (hit - bounce) / span;
        if (along <= 1.0 || k == 7) ball = bounce + heading * span * along;
        vec2 rel = p - bounce;
        float t = dot(rel, heading);
        // past the hit, the streak of this leg keeps fading while the next one grows
        float back = span * along - t;
        float side = abs(rel.x * heading.y - rel.y * heading.x) / ballRadius;
        float trail = exp(-9.0 * max(back, 0.0)) * smoothstep(0.0, 0.01, back) * (1.0 - smoothstep(0.3, 1.0, side));
        streak = max(streak, trail * smoothstep(-0.01, 0.01, t) * (1.0 - smoothstep(-0.01, 0.01, t - span)));
      }
      bounce = hit;
    }

    if (k < 7) {
      vec2 q = p - here;
      float d = length(q);
      float age = max(0.0, progress - FIRST_HIT - HIT_EVERY * i);
      float born = smoothstep(0.0, 0.012, age);
      vec4 paint = bumperColor(i);
      vec3 neon = paint.rgb * paint.a;
      float s = 1.25 * spread * pow(age, 0.85) + closing - d;

      if (age > 0.0 && s > -0.2) {
        // the bands thicken away from the leading ring, and end above 1 to close completely
        float duty = mix(0.3, 1.08, smoothstep(0.0, 0.36, s + 0.5 * finish));
        float saw = abs(fract(s / RING_PERIOD - 0.5) - 0.5) * 2.0;
        float soft = SOFT / (0.5 * RING_PERIOD);
        float band = 1.0 - smoothstep(duty - soft, duty + soft, saw);
        inside = max(inside, band * smoothstep(-SOFT, SOFT, s) * born);
        float fresh = exp(-age * 4.5) * born * calm;
        float line = exp(-abs(s) / 0.006) + 0.35 * exp(-abs(s) / 0.03);
        line += 0.5 * smoothstep(-SOFT, SOFT, s) * exp(-abs(saw - duty) / 0.12 - max(s, 0.0) * 6.0);
        push += q / max(d, 0.01) * exp(-s * s / 0.006) * fresh * 0.045;
        light += neon * line * fresh * 1.5;
      }

      if (d < 0.35) {
        float lit = exp(-age * 9.0) * born;
        float size = bumperRadius * shown * (1.0 + 0.3 * lit);
        // fades the last few pixels of a shrinking bumper instead of leaving specks
        float a = disc(d, size) * smoothstep(0.0, 0.15, shown) * paint.a;
        if (a > 0.0) cap = vec4(bumperTop(q, size, paint.rgb) + 0.5 * lit, a);
        light += neon * exp(-max(d - size, 0.0) / 0.035) * (0.25 + lit) * shown;
      }
    }
    before = here;
    here = next;
  }

  vec2 moved = mirrored(uv - push * kick / vec2(ratio, 1.0));
  vec4 col = mix(getFromColor(moved), getToColor(moved), inside);
  col.rgb += light * glow * (1.0 - 0.5 * col.rgb) * col.a;
  col.rgb = min(col.rgb, 1.0);
  col = over(col, cap.rgb, cap.a);
  col = over(col, mix(ballColor.rgb, vec3(1.0), 0.5), 0.55 * streak * ballColor.a);

  vec2 b = (p - ball) / ballRadius;
  vec3 n = vec3(b, sqrt(max(0.0, 1.0 - dot(b, b))));
  float sky = 0.5 + 0.5 * n.y;
  vec3 chrome = mix(ballColor.rgb * 0.35, ballColor.rgb, smoothstep(0.35, 0.65, sky + 0.12 * n.x));
  chrome = mix(chrome, ballColor.rgb * 0.6, smoothstep(0.75, 1.0, sky));
  chrome += pow(max(dot(n, normalize(vec3(-0.5, 0.6, 0.7))), 0.0), 30.0);
  return over(col, chrome, disc(length(p - ball), ballRadius) * ballColor.a);
}
