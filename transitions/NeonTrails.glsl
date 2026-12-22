// Author: gre
// License: MIT
// Description: Glowing racers speed across the outgoing image, turning at right angles and leaving cyan and orange trails of light; from every trail the incoming image spreads to both sides until the strips join
// Tags: arcade, neon, glow, game, lines, grid
// Preview: 0.45

// @range(4, 8) Number of racers
uniform int racers; // = 7
// @range(0.0, 1.0) Strength of the light
uniform float glow; // = 0.9
// @color Light of the first team
uniform vec4 teamA; // = vec4(0.2, 0.9, 1.0, 1.0)
// @color Light of the second team
uniform vec4 teamB; // = vec4(1.0, 0.5, 0.1, 1.0)

// a small quadratic sequence: unlike a hash, rounding never flips a turn from one GPU to another
vec2 route(float k) {
  return fract(k * (k * vec2(0.053, 0.158) + vec2(0.582, 0.486)) + vec2(0.95, 0.6));
}

vec4 transition(vec2 uv) {
  float len = max(ratio, 1.0 / ratio);
  vec2 p = ratio >= 1.0 ? vec2(uv.x * len, uv.y) : vec2(uv.y * len, uv.x);
  float n = float(racers);
  float fade = 1.0 - smoothstep(0.86, 0.99, progress);
  float rounding = 0.001 + 0.07 * smoothstep(0.5, 0.85, progress);
  float inside = -1.0;
  float best = -1.0;
  vec4 nearest = teamA;
  float light = 0.0;
  vec4 tint = vec4(0.0);

  for (int i = 0; i < 8; i++) {
    if (i >= racers) break;
    float f = float(i);
    float dir = mod(f, 2.0) * 2.0 - 1.0;
    vec2 pos = vec2(dir > 0.0 ? 0.0 : len, (f + 0.5) / n);
    vec2 h = route(f * 3.0);
    float run = progress * (len + 1.0) * (1.05 + 0.4 * h.x) - 0.3 * h.y;
    // two turns of two lanes at most, plus the widest strip: no racer reaches further
    if (run <= 0.0 || abs(p.y - pos.y) > 4.0 / n + 0.25) continue;
    float birth = min(run * 12.0, 1.0);
    vec4 team = dir > 0.0 ? teamA : teamB;
    float wall = 9.0;
    float wallAge = 0.0;
    float head = 9.0;
    float grown = -1.0;

    for (int j = 0; j < 3; j++) {
      h = route(f * 3.0 + 1.0 + float(j));
      float lanes = floor(h.y * 4.0) - 2.0;
      lanes = (lanes < 0.0 ? lanes : lanes + 1.0) / n;
      lanes = abs(pos.y + lanes - 0.5) > 0.5 ? -lanes : lanes;
      float l = j == 2 ? len : len * (0.2 + 0.22 * h.x);
      vec2 q = p - pos;
      float at = q.x * dir;
      float s = clamp(at, 0.0, min(l, run));
      float d = max(abs(q.y), abs(at - s));
      float age = run - s;
      grown = max(grown, 0.07 * age * age / (0.6 + age) - d);
      wallAge = d < wall ? age : wallAge;
      wall = min(wall, d);
      if (run < l || j == 2) {
        head = length(vec2(at - run, q.y));
        break;
      }
      run -= l;
      pos.x += dir * l;
      q.x -= dir * l;

      float up = sign(lanes);
      l = abs(lanes);
      at = q.y * up;
      s = clamp(at, 0.0, min(l, run));
      d = max(abs(q.x), abs(at - s));
      age = run - s;
      grown = max(grown, 0.07 * age * age / (0.6 + age) - d);
      wallAge = d < wall ? age : wallAge;
      wall = min(wall, d);
      if (run < l) {
        head = length(vec2(q.x, at - run));
        break;
      }
      run -= l;
      pos.y += lanes;
    }

    grown -= 0.003;
    if (grown > best) {
      best = grown;
      nearest = team;
    }
    float blend = max(rounding - abs(inside - grown), 0.0);
    inside = max(inside, grown) + blend * blend * 0.25 / rounding;

    float beam = 1.0 - smoothstep(0.001, 0.0055, wall) + 0.35 * exp(-wall * 60.0);
    beam = min(beam, 1.0) * (0.15 + 0.85 * exp(-wallAge * 1.6));
    float spark = exp(-head * 45.0);
    float power = max(beam, min(1.7 * spark, 1.0)) * birth * fade * team.a;
    light = max(light, power);
    tint += vec4(1.2 * team.rgb + 0.9 * spark * spark, 1.0) * power * power;
  }

  inside += 1.1 / n * pow(smoothstep(0.8, 1.0, progress), 5.0);
  float outline = (1.0 - smoothstep(0.001, 0.005, abs(inside))) * 0.8 * nearest.a;
  light = max(light, outline);
  tint += vec4(1.2 * nearest.rgb, 1.0) * outline * outline;

  vec4 c = mix(getFromColor(uv), getToColor(uv), smoothstep(-0.0022, 0.0022, inside));
  // laid over the picture rather than added, so that the hue survives on white
  c.rgb = mix(c.rgb, min(tint.rgb / max(tint.a, 1e-4), 1.0) * c.a, light * glow);
  return c;
}
