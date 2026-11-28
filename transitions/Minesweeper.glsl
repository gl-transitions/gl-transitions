// Author: gre
// License: MIT
// Description: The outgoing image becomes a board of raised tiles; clicks flood open lobed regions onto the incoming image, the tiles bordering hidden mines showing how many touch them, then the mines open one by one and their numbers fade away
// Tags: game, grid, reveal

// @range(4, 24) Number of tile rows (the columns follow the aspect ratio)
uniform float rows; // = 10.0
// @range(0, 0.3) Share of tiles hiding a mine, opened last
uniform float mines; // = 0.12
// @color Light bevel on the top and left of the raised tiles
uniform vec4 highlight; // = vec4(1.0, 1.0, 1.0, 0.55)
// @color Shaded bevel on the bottom and right of the raised tiles, and the lines between opened tiles
uniform vec4 shade; // = vec4(0.36, 0.38, 0.42, 0.6)
// @color Plate under the numbers
uniform vec4 plate; // = vec4(0.8, 0.8, 0.8, 0.7)
// @color Color of a 1
uniform vec4 one; // = vec4(0.1, 0.2, 0.95, 1.0)
// @color Color of a 2
uniform vec4 two; // = vec4(0.05, 0.5, 0.1, 1.0)
// @color Color of a 3 or more
uniform vec4 three; // = vec4(0.88, 0.08, 0.08, 1.0)
// @color Flash of a mine tile as it opens
uniform vec4 flash; // = vec4(0.95, 0.15, 0.1, 0.7)

const float OPEN = 0.05;

float hash(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * 0.1031);
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
  vec2 i = floor(p), f = fract(p);
  f = f * f * (3.0 - 2.0 * f);
  return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
             mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float isMine(vec2 c, vec2 grid) {
  vec2 inside = step(vec2(0.0), c) * step(c, grid - 1.0);
  return step(hash(c + 71.3), mines) * inside.x * inside.y;
}

float floodTime(vec2 c, vec2 grid) {
  float t = 1.0;
  for (int k = 0; k < 6; k++) {
    float fk = float(k);
    vec2 click = floor(vec2(hash(vec2(fk, 3.1)), hash(vec2(fk, 8.7))) * grid * 0.8 + grid * 0.1);
    vec2 d = abs(c - click);
    float dist = (max(d.x, d.y) + 0.6 * min(d.x, d.y)) / max(grid.x, grid.y);
    // noise walls hold the flood back into lobes
    float n = vnoise(c * 3.3 / grid.y + fk * 5.0);
    t = min(t, 0.02 + fk * 0.11 + 0.75 * dist * (1.0 + 2.0 * n * n));
  }
  return min(t, 0.64 + 0.12 * hash(c + 5.1));
}

// a mine opens once the flood around it has settled
float mineTime(vec2 c, float flood) {
  return mix(flood, 0.94, 0.35 + 0.6 * hash(c + 13.7));
}

float digitBit(float d, vec2 q) {
  if (q.x < 0.0 || q.x > 2.0 || q.y < 0.0 || q.y > 4.0) return 0.0;
  float code = 29850.0;
  if (d > 1.5) code = 29671.0;
  if (d > 2.5) code = 31207.0;
  if (d > 3.5) code = 18925.0;
  if (d > 4.5) code = 31183.0;
  if (d > 5.5) code = 31695.0;
  if (d > 6.5) code = 18727.0;
  if (d > 7.5) code = 31727.0;
  return mod(floor(code / exp2(q.y * 3.0 + q.x)), 2.0);
}

// 3x5 bitmap sampled with a smoothed nearest filter so the pixel edges stay antialiased
float digitMask(float d, vec2 q, vec2 e) {
  vec2 g = q * vec2(3.0, 5.0) - 0.5;
  vec2 i = floor(g);
  vec2 w = smoothstep(0.5 - e, 0.5 + e, g - i);
  vec2 r = vec2(i.x, 4.0 - i.y);
  return mix(mix(digitBit(d, r), digitBit(d, r + vec2(1.0, 0.0)), w.x),
             mix(digitBit(d, r - vec2(0.0, 1.0)), digitBit(d, r + vec2(1.0, -1.0)), w.x), w.y);
}

vec4 transition(vec2 uv) {
  float nr = floor(rows + 0.5);
  vec2 grid = vec2(max(1.0, floor(nr * ratio + 0.5)), nr);
  vec2 p = uv * grid;
  vec2 c = floor(p), f = fract(p);
  vec4 a = getFromColor(uv), b = getToColor(uv);
  // edge softness in tile units, about a pixel at 1080p
  float e = 0.0012 * nr;

  float mine = isMine(c, grid);
  float ft = floodTime(c, grid);
  float t0 = mine > 0.5 ? mineTime(c, ft) : ft;
  float o = smoothstep(t0, t0 + OPEN, progress);

  float count = 0.0, closedMines = 0.0;
  for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
    vec2 n = c + vec2(float(i), float(j));
    if (isMine(n, grid) > 0.5) {
      float tn = mineTime(n, floodTime(n, grid));
      count += 1.0;
      closedMines += 1.0 - smoothstep(tn, tn + OPEN, progress);
    }
  }
  float numbered = (1.0 - mine) * step(0.5, count) * closedMines / max(count, 1.0);

  float amp = smoothstep(0.0, 0.08, progress);
  float bw = 0.11;
  float lt = min(f.x, 1.0 - f.y), rb = min(1.0 - f.x, f.y);
  float band = 1.0 - smoothstep(bw - e, bw + e, min(lt, rb));
  float lit = smoothstep(-e, e, rb - lt);
  vec3 closed = mix(a.rgb, highlight.rgb, highlight.a * band * lit * amp);
  closed = mix(closed, shade.rgb, shade.a * band * (1.0 - lit) * amp);

  float fin = 1.0 - smoothstep(0.7, 1.0, progress);
  vec2 lo = mix(vec2(1.0), f, step(1.0, c)), hi = mix(vec2(1.0), 1.0 - f, step(c, grid - 2.0));
  vec2 edge = min(lo, hi);
  float line = 1.0 - smoothstep(0.0, 2.0 * e, min(edge.x, edge.y));
  vec3 opened = mix(b.rgb, shade.rgb, shade.a * 0.6 * line * fin);
  opened = mix(opened, plate.rgb, plate.a * numbered);
  vec4 ink = count < 1.5 ? one : (count < 2.5 ? two : three);
  vec2 q = (f - vec2(0.24, 0.17)) / vec2(0.52, 0.66);
  opened = mix(opened, ink.rgb, ink.a * numbered * digitMask(count, q, e * vec2(5.8, 7.6)));

  vec3 col = mix(closed, opened, o);
  col = mix(col, flash.rgb, flash.a * 4.0 * mine * o * (1.0 - o));
  return vec4(col, mix(a.a, b.a, o));
}
