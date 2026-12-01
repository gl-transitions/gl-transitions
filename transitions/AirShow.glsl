// Author: gre
// License: MIT
// Description: Nine jets in a tight arrow formation fly across the outgoing picture, leader ahead and wingmen staggered behind, each laying a trail of colored smoke; the trails billow, swell and merge into one bank of smoke over the frame, and as it drifts apart and thins out the incoming picture shows through
// Tags: smoke, festival, celebration, organic, reveal

// @range(0, 1) How far the wingmen trail the leader
uniform float stagger; // = 0.5
// @range(0, 2) Strength of the wind that billows the smoke
uniform float billow; // = 1.0
// @color Smoke of the leader
uniform vec4 leaderColor; // = vec4(0.97, 0.97, 0.96, 1.0)
// @color Smoke of the four inner wingmen
uniform vec4 innerColor; // = vec4(0.16, 0.38, 0.9, 1.0)
// @color Smoke of the four outer wingmen
uniform vec4 outerColor; // = vec4(0.93, 0.17, 0.2, 1.0)
// @color Color of the jets
uniform vec4 jetColor; // = vec4(0.82, 0.84, 0.88, 1.0)

const float SPACING = 0.072;
const float JET = 0.017;

float asHash(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * 0.1031);
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.x + p3.y) * p3.z);
}

float asNoise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = p - i;
  f = f * f * (3.0 - 2.0 * f);
  return mix(mix(asHash(i), asHash(i + vec2(1.0, 0.0)), f.x),
             mix(asHash(i + vec2(0.0, 1.0)), asHash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float asFbm(vec2 p) {
  float s = 0.0;
  float w = 0.5;
  for (int i = 0; i < 4; i++) {
    s += w * asNoise(p);
    p = mat2(1.6, 1.2, -1.2, 1.6) * p + 5.3;
    w *= 0.5;
  }
  return s / 0.9375;
}

// plan view of a delta-wing jet, nose toward +x, in units of JET
float asJet(vec2 d) {
  float aa = 0.18;
  float body = 1.0 - smoothstep(-aa, aa, max(abs(d.y) - 0.26 * (1.0 - smoothstep(0.2, 1.6, d.x)), max(d.x - 1.6, -3.2 - d.x)));
  float wing = 1.0 - smoothstep(-aa, aa, max(max(abs(d.y) * 0.9 + d.x + 0.3, -2.5 - d.x), abs(d.y) - 1.7));
  float tail = 1.0 - smoothstep(-aa, aa, max(max(abs(d.y) * 0.9 + d.x + 2.4, -3.2 - d.x), abs(d.y) - 0.75));
  return max(body, max(wing, tail));
}

vec4 transition(vec2 uv) {
  float t = progress;
  vec2 p = vec2((uv.x - 0.5) * ratio, uv.y - 0.5);
  // the formation climbs a little as it crosses
  vec2 a = vec2(0.9903 * p.x + 0.1392 * p.y, -0.1392 * p.x + 0.9903 * p.y);
  float back = SPACING * (0.3 + 1.7 * stagger);
  float edge = 0.5 * ratio / 0.9903;
  // the last wingmen clear the frame at about 60% of the transition
  float speed = (2.0 * edge + 4.0 * back + 0.07 + 0.07 * ratio) / 0.6;
  // nose plus antialiasing just outside the left edge at progress 0
  float lead = -edge - 2.0 * JET + speed * t;

  vec2 wind = vec2(0.05, 0.06);
  vec2 s = a - wind * t;
  float n1 = asFbm(s * 2.2 + vec2(0.0, 0.3 * t));
  vec2 pq = s * 7.0 + 1.2 * vec2(n1, asNoise(s * 2.2 + 7.1)) - vec2(0.4 * t, -0.6 * t);
  float pf = smoothstep(0.2, 0.8, asFbm(pq));
  float lat = billow * (n1 - 0.5) * 0.25;

  float jet = 0.0;
  float jetSide = 0.0;
  float dens = 0.0;
  float dsq = 0.0;
  float reach = 0.0;
  vec4 col = vec4(0.0);
  for (int i = 0; i < 9; i++) {
    float c = float(i) - 4.0;
    float ac = abs(c);
    float hx = lead - ac * back;
    float y0 = c * SPACING;
    vec2 jd = vec2(a.x - hx, a.y - y0) / JET;
    if (abs(jd.y) < 2.0 && jd.x > -3.5 && jd.x < 2.0) {
      float jv = asJet(jd);
      if (jv > jet) {
        jet = jv;
        jetSide = jd.y;
      }
    }
    float age = max((hx - 3.0 * JET - a.x) / speed, 0.0);
    float grow = smoothstep(0.0, 0.35, age);
    float w = 0.005 + 0.85 * age * (0.7 + 0.6 * n1) / (1.0 + 1.4 * age);
    float dy = (a.y - y0 - wind.y * age + lat * grow) / w + billow * (pf - 0.5) * 2.2 * grow;
    float prof = exp(-dy * dy) * smoothstep(0.0, 0.02, age);
    float d = prof * 0.08 / (w + 0.02);
    dens += d;
    dsq += d * d;
    vec4 sc = ac < 0.5 ? leaderColor : (ac < 2.5 ? innerColor : outerColor);
    col += sc * d * d;
    reach += exp(-0.5 * dy * dy) * smoothstep(0.05, 0.3, age);
  }
  col /= max(dsq, 1e-6);

  // the smoke breaks up into wisps, thinnest parts first
  float thin = (t - 0.5) / 0.5 * 1.6 - 0.6 * pf;
  float keep = 1.0 - smoothstep(0.0, 1.0, thin);
  float alpha = 0.94 * (1.0 - exp(-dens * (1.2 + 3.0 * pf))) * keep;
  float r = max(smoothstep(0.3, 0.9, reach), smoothstep(0.0, 1.0, thin + 0.35));

  vec4 a0 = getFromColor(uv);
  vec4 b0 = getToColor(uv);
  vec4 base = mix(vec4(a0.rgb * a0.a, a0.a), vec4(b0.rgb * b0.a, b0.a), r);
  base = base.a > 0.0 ? vec4(base.rgb / base.a, base.a) : vec4(0.0);
  // billows catch the light on their upper side
  float lit = 1.0 + 0.7 * (asNoise(pq * 0.6) - asNoise(pq * 0.6 - vec2(0.0, 0.3))) + 0.12 * (pf - 0.5);
  vec3 smoke = clamp(mix(col.rgb, vec3(0.95), 0.25 + 0.2 * pf) * lit, 0.0, 1.0);
  // fills mix as straight RGBA, like every color param
  vec4 outc = mix(base, vec4(smoke, col.a), alpha);
  vec3 jc = jetColor.rgb * mix(0.55, 1.0, smoothstep(-0.3, 0.3, jetSide));
  return mix(outc, vec4(jc, jetColor.a), jet);
}
