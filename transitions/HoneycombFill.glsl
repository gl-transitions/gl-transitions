// Author: gre
// License: MIT
// Description: A wax honeycomb shows through the outgoing picture and golden honey rises in its cells at staggered times, a little earlier near the bottom: each cell fills from its bottom point with a bright surface line, the honey is the incoming picture seen through amber and slightly magnified, then the amber and wax clear into the incoming picture
// Tags: hexagon, liquid, honey, fill, organic

// @range(3, 16) Number of cells across the shorter side
uniform float size; // = 5.0
// @color Color of the honey tinting the incoming picture
uniform vec4 honeyColor; // = vec4(1.0, 0.66, 0.16, 1.0)
// @color Color of the wax walls
uniform vec4 waxColor; // = vec4(0.97, 0.86, 0.55, 1.0)

float hash(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * 0.1031);
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.x + p3.y) * p3.z);
}

float hexDist(vec2 p) {
  p = abs(p);
  return max(p.x, dot(p, vec2(0.5, 0.8660254)));
}

float stage(vec2 center, vec2 toCells) {
  float cy = clamp(center.y / toCells.y + 0.5, 0.0, 1.0);
  float start = 0.42 * (0.6 * hash(center * 7.13 + 3.1) + 0.4 * cy);
  return clamp((progress - start) / 0.55, 0.0, 1.0);
}

vec2 mirror(vec2 v) {
  return 1.0 - abs(1.0 - mod(v, 2.0));
}

vec4 transition(vec2 uv) {
  vec2 toCells = vec2(ratio, 1.0) * size / min(ratio, 1.0);
  vec2 p = (uv - 0.5) * toCells;
  const vec2 grid = vec2(1.0, 1.7320508);
  vec2 a = (floor(p / grid) + 0.5) * grid;
  vec2 b = (floor((p - 0.5 * grid) / grid) + 1.0) * grid;
  vec2 center = dot(p - a, p - a) < dot(p - b, p - b) ? a : b;
  vec2 q = p - center;
  float hd = hexDist(q);
  float px = 0.0015 * toCells.y;

  float u = stage(center, toCells);

  // the level starts below the bottom vertex (y = -0.577) and ends above the top one
  float fill = smoothstep(0.0, 0.62, u);
  float wall = smoothstep(0.3, 0.5, hd);
  float level = mix(-0.64, 0.66, fill) + 0.36 * wall * fill * (1.0 - fill);
  float below = level - q.y;
  float inHoney = smoothstep(-px, px, below);

  float tint = honeyColor.a * (1.0 - smoothstep(0.55, 1.0, u));
  vec4 toc = getToColor(mirror(uv - q * 0.3 * tint / toCells));
  vec3 amber = (toc.rgb * 1.1 + 0.16 * toc.a) * honeyColor.rgb;
  vec3 honey = mix(toc.rgb, amber, tint);
  float surface = exp(-max(below, 0.0) * 22.0) * smoothstep(0.0, 0.08, 0.66 - level);
  honey += tint * toc.a * mix(honeyColor.rgb, vec3(1.0), 0.5) * 0.55 * surface;
  honey *= 1.0 - 0.15 * tint * smoothstep(0.05, 0.55, -q.y);

  float busy = sin(3.14159265 * u);
  vec4 from = getFromColor(uv);
  from.rgb *= 1.0 - 0.14 * busy * (1.0 - inHoney);
  vec4 c = mix(from, vec4(honey, toc.a), inHoney);

  vec2 aq = abs(q);
  vec2 side = aq.x > dot(aq, vec2(0.5, 0.8660254)) ? vec2(sign(q.x), 0.0) : vec2(0.5, 0.8660254) * sign(q);
  // the neighbour across the nearest wall, so both halves of a wall agree
  float other = sin(3.14159265 * stage(center + side, toCells));
  float comb = max(max(busy, other), 0.4 * sin(3.14159265 * progress));
  float wax = comb * smoothstep(0.455 - px, 0.455 + px, hd);
  c.rgb *= 1.0 - 0.2 * busy * smoothstep(0.3, 0.455, hd) * (1.0 - wax);
  c.rgb = mix(c.rgb, waxColor.rgb * c.a, 0.85 * waxColor.a * wax);
  return c;
}
