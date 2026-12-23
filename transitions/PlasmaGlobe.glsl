// Author: gre
// License: MIT
// Description: The outgoing picture becomes the glass of a plasma globe: the room dims, an electrode lights up in the middle and pink filaments of plasma shoot out from it to the edges of the frame one after another, writhing and drifting; each filament carries the incoming picture, which spreads out along it in a fuzzy violet fringe until the bands merge and the globe switches off on the incoming picture
// Tags: electricity, plasma, discharge, glow, light, reveal

// @param Number of plasma filaments
// @range(3.0, 12.0)
uniform float filaments; // = 7.0
// @param How much the filaments writhe
// @range(0.0, 1.0)
uniform float writhe; // = 0.5
// @color Color of the plasma filaments and the electrode (its alpha is its strength)
uniform vec4 plasmaColor; // = vec4(1.0, 0.42, 0.9, 1.0)
// @color Color of the fringe where the incoming picture spreads (its alpha is its strength)
uniform vec4 glowColor; // = vec4(0.45, 0.35, 1.0, 1.0)
// @param Point the filaments shoot out from: (0, 0) is the bottom left, (1, 1) the top right
uniform vec2 center; // = vec2(0.5, 0.5)

const float PI = 3.14159265;
const int MAXF = 12;

float pgHash(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * 0.1031);
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.x + p3.y) * p3.z);
}

float pgNoise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = p - i;
  f = f * f * (3.0 - 2.0 * f);
  return mix(mix(pgHash(i), pgHash(i + vec2(1.0, 0.0)), f.x),
             mix(pgHash(i + vec2(0.0, 1.0)), pgHash(i + vec2(1.0, 1.0)), f.x), f.y) * 2.0 - 1.0;
}

vec4 transition(vec2 uv) {
  vec2 q = (uv - center) * vec2(ratio, 1.0);
  float r = length(q);
  // off-center the filaments have farther to go
  float far = length(max(center, 1.0 - center) * vec2(ratio, 1.0)) / length(vec2(0.5 * ratio, 0.5));
  // atan(0, 0) is undefined on some drivers
  float ang = atan(q.y, q.x + 1e-6);
  float t = progress * 6.0;
  float n = clamp(floor(filaments + 0.5), 3.0, float(MAXF));
  float spacing = 2.0 * PI / n;
  float env = smoothstep(0.0, 0.1, progress) * (1.0 - smoothstep(0.45, 0.8, progress));
  // the last push makes the bands wide enough to close every gap left by the jitter, for any count
  float push = smoothstep(0.78, 1.0, progress);
  push *= 2.2 * push;

  float reveal = 0.0;
  float core = 0.0;
  float halo = 0.0;
  for (int i = 0; i < MAXF; i++) {
    float fi = float(i);
    if (fi >= n) break;
    float h = pgHash(vec2(fi, 3.7));
    float start = 0.22 * h;
    float fa = spacing * (fi + 0.3 * h + 0.2 * sin(t * 0.5 + 6.2832 * h));
    float wig = writhe * (0.7 * pgNoise(vec2(r * 4.0 - t * 1.5, fi * 5.3)) + 0.3 * pgNoise(vec2(r * 13.0 - t * 3.0, fi * 2.9)));
    float da = ang - fa - wig * min(spacing, 0.9) * min(r, 0.8);
    da = mod(da + PI, 2.0 * PI) - PI;
    float d = abs(da) * r;

    float grow = smoothstep(start, 1.0, progress);
    float w = (grow + push) * (0.04 + 0.45 * spacing * r) - 0.004;
    float s = 0.004 + 0.045 * grow;
    float fuzz = 0.035 * grow * pgNoise(vec2(r * 9.0 + fi * 3.0, da * 20.0 + t));
    reveal = max(reveal, 1.0 - smoothstep(w - s, w + s, d + fuzz));

    float shot = smoothstep(start, start + 0.1, progress);
    float reach = 1.0 - smoothstep(1.6 * far * shot, 1.6 * far * shot + 0.08, r);
    float wd = 0.003 + 0.012 * r;
    core = max(core, shot * reach * exp(-d * d / (wd * wd)));
    halo += shot * reach * exp(-d / (0.03 + 0.06 * r));
  }

  vec4 a = getFromColor(uv);
  vec4 b = getToColor(uv);
  vec4 col = mix(a, b, reveal);
  col.rgb *= 1.0 - env * (0.55 - 0.25 * reveal);

  float luma = dot(col.rgb, vec3(0.299, 0.587, 0.114));
  float fringe = 4.0 * reveal * (1.0 - reveal) * glowColor.a;
  col.rgb = mix(col.rgb, glowColor.rgb * (0.35 + 0.9 * luma) * col.a, fringe * 0.35);

  float elec = exp(-r / 0.025) * smoothstep(0.0, 0.08, progress) * (1.0 - smoothstep(0.55, 0.85, progress));
  vec3 light = plasmaColor.a * (plasmaColor.rgb * env * (0.85 * core + 0.06 * min(halo, 3.0)) + mix(plasmaColor.rgb, vec3(1.0), 0.6) * elec);
  light = min(light, vec3(1.0));
  // screen rather than add, so bright skies do not clip to white under the filaments
  col.rgb += light * (1.0 - col.rgb);
  col.a += max(light.r, max(light.g, light.b)) * (1.0 - col.a);
  return col;
}
