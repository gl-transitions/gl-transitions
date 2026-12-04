// Author: gre
// License: MIT
// Description: Electric arcs snap between unseen points all over the outgoing picture: each crackling zigzag arc strikes across a gap for an instant and burns a widening channel of the incoming picture with a hot glowing rim, and as more and more gaps arc over, the burnt channels join up into the incoming picture
// Tags: electricity, arc, discharge, crackle, light, reveal

// @range(0.12, 0.5) Spacing between the points the arcs jump between, in frame heights
uniform float gap; // = 0.26
// @range(0.0, 1.0) How much the arcs zigzag
uniform float crackle; // = 0.6
// @color Color of the arc glow and of the burning rims (its alpha is its strength)
uniform vec4 glowColor; // = vec4(0.55, 0.5, 1.0, 1.0)

float acHash(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * 0.1031);
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.x + p3.y) * p3.z);
}

vec3 acHash3(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
  p3 += dot(p3, p3.yxz + 33.33);
  return fract((p3.xxy + p3.yzz) * p3.zyx);
}

float acNoise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = p - i;
  f = f * f * (3.0 - 2.0 * f);
  return mix(mix(acHash(i), acHash(i + vec2(1.0, 0.0)), f.x),
             mix(acHash(i + vec2(0.0, 1.0)), acHash(i + vec2(1.0, 1.0)), f.x), f.y) * 2.0 - 1.0;
}

// linear in x so the arc is a zigzag, rerolled on each step of y so it snaps to a new path
float acZig(float x, float y) {
  float i = floor(x);
  return mix(acHash(vec2(i, y)), acHash(vec2(i + 1.0, y)), x - i) * 2.0 - 1.0;
}

vec3 acNode(vec2 c) {
  vec3 h = acHash3(c);
  return vec3((c + 0.3 + 0.4 * h.xy) * gap, h.z);
}

float acStrike(float id) {
  return 0.02 + 0.78 * id;
}

// x: signed distance to the burnt channel, y: distance to the arc while it flashes
vec2 acSeg(vec2 q, vec3 a, vec3 b, float rag) {
  vec2 e = b.xy - a.xy;
  vec2 rel = q - a.xy;
  float dl = length(rel - e * clamp(dot(rel, e) / dot(e, e), 0.0, 1.0));
  if (dl > 0.78 * gap) return vec2(1.0, 1e3);
  float te = acStrike(fract(a.z + b.z * 1.618));
  // the last arcs burn faster so every channel is fully open at the end
  float g = clamp((progress - te) / min(0.5, 1.0 - te), 0.0, 1.0);
  float lit = min(g * 20.0, 1.0);
  // all channels speed up at the end so the last islands of the outgoing picture burn away together
  float late = smoothstep(0.66, 0.96, progress);
  float rad = gap * (0.5 * g * (0.4 + 0.6 * g) + (0.03 + 0.17 * late) * lit) - 0.006 - 0.05 * (1.0 - lit);
  float on = abs(progress - te - 0.053) < 0.058 ? dl : 1e3;
  return vec2(dl + rag * min(g * 4.0, 1.0) * (1.0 - 0.5 * late) - rad, on);
}

// x: arc core, y: arc halo; key packs the arc's distance with its cell and side, see the loop
vec2 acFlash(vec2 q, vec2 cell, float key, float t, float f3) {
  float n = key - 32.0 * floor(key / 32.0);
  // fades out as a third arc gets as near, so dropping to third place leaves no seam
  float keep = clamp((floor(f3 / 32.0) - floor(key / 32.0)) / 64.0, 0.0, 1.0);
  float j = floor((n + 0.5) / 9.0);
  float i = floor((n - 9.0 * j + 0.5) / 3.0);
  float k = n - 9.0 * j - 3.0 * i;
  vec2 c = cell + vec2(i, j);
  vec3 a = acNode(c);
  vec3 a1 = acNode(c + vec2(1.0, 0.0));
  vec3 b = acNode(c + vec2(0.0, 1.0));
  vec3 b1 = acNode(c + vec2(1.0, 1.0));
  vec3 p0 = k > 1.5 && a.z >= 0.5 ? a1 : a;
  vec3 p1 = k < 0.5 ? a1 : (k < 1.5 ? b : (a.z < 0.5 ? b1 : b));
  float id = fract(p0.z + p1.z * 1.618);
  float te = acStrike(id);
  float flash = smoothstep(te - 0.004, te + 0.004, progress) * (1.0 - smoothstep(te + 0.03, te + 0.11, progress));
  vec2 e = p1.xy - p0.xy;
  vec2 rel = q - p0.xy;
  float ee = dot(e, e);
  float len = sqrt(ee);
  float sc = dot(rel, e) / ee;
  float perp = (e.x * rel.y - e.y * rel.x) / len;
  // integer seeds: hashes of fractional inputs drift apart between GPU and CPU backends
  float st = floor(t) * 37.0 + c.x * 5.0 + c.y * 11.0 + k;
  float off = len * 0.16 * crackle * sin(3.14159 * clamp(sc, 0.0, 1.0)) *
    (0.65 * acZig(sc * 6.0, st) + 0.35 * acZig(sc * 17.0, st + 19.0));
  float dl = length(rel - e * clamp(sc, 0.0, 1.0));
  float d = sc < 0.0 || sc > 1.0 ? dl : abs(perp - off);
  // fades out before the distance where segments stop being looked at
  float buzz = flash * (0.55 + 0.45 * acHash(vec2(st, 7.0))) * (1.0 - smoothstep(0.5 * gap, 0.78 * gap, dl));
  return keep * buzz * vec2((1.0 - smoothstep(0.0, 0.003, d)) + 0.5 * exp(-d / 0.005), exp(-d / 0.035));
}

vec4 transition(vec2 uv) {
  vec2 q = uv * vec2(ratio, 1.0);
  // nodes stay in the middle 40% of their cell, so channels reaching 0.78 gap fit in 3x3 cells
  vec2 cell = floor(q / gap - 2.5) + 1.0;
  float rag = gap * (0.1 * acNoise(q * 9.0) + 0.04 * acNoise(q * 40.0 + 5.0));

  float burn = 1.0;
  // the two nearest flashing arcs, so overlapping halos add up without a seam between them
  float f1 = 1e6;
  float f2 = 1e6;
  float f3 = 1e6;
  for (int j = 0; j < 3; j++) {
    vec2 c = cell + vec2(0.0, float(j));
    vec3 a = acNode(c);
    vec3 b = acNode(c + vec2(0.0, 1.0));
    for (int i = 0; i < 3; i++) {
      vec3 a1 = acNode(c + vec2(1.0, 0.0));
      vec3 b1 = acNode(c + vec2(1.0, 1.0));
      // one diagonal per cell, picked at random, so the network has no grain
      vec3 d0 = a.z < 0.5 ? a : a1;
      vec3 d1 = a.z < 0.5 ? b1 : b;
      for (int k = 0; k < 3; k++) {
        vec2 r = acSeg(q, k == 2 ? d0 : a, k == 0 ? a1 : (k == 1 ? b : d1), rag);
        burn = min(burn, r.x);
        // quantized distance in the high bits, arc index in the low 5 bits: min() then keeps both
        float key = r.y < 1e2 ? floor(r.y * 4096.0) * 32.0 + float(j * 9 + i * 3 + k) : 1e6;
        f3 = min(f3, max(f2, key));
        f2 = min(f2, max(f1, key));
        f1 = min(f1, key);
      }
      a = a1;
      b = b1;
      c.x += 1.0;
    }
  }
  float t = progress * 47.0;
  vec2 arc = vec2(0.0);
  if (f1 < 1e5) arc += acFlash(q, cell, f1, t, f3);
  if (f2 < 1e5) arc += acFlash(q, cell, f2, t, f3);

  float m = burn;
  float reveal = 1.0 - smoothstep(-0.004, 0.004, m);
  float rim = exp(-abs(m) / 0.007) * smoothstep(0.0, 0.06, progress) * (1.0 - smoothstep(0.7, 1.0, progress));
  vec4 col = mix(getFromColor(uv), getToColor(uv), reveal);
  float ga = glowColor.a;
  float halo = min(arc.y, 2.0) * ga;
  col.rgb = min(col.rgb * (1.0 + 0.4 * halo), vec3(1.0));
  vec3 light = clamp(glowColor.rgb * (rim * 1.2 * ga + halo * 0.4) + mix(glowColor.rgb, vec3(1.0), 0.85) * min(arc.x, 1.5) * ga, 0.0, 1.0);
  // screen keeps bright pictures from clipping to a flat white band
  col.rgb += light * (1.0 - col.rgb);
  return col;
}
