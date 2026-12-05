// Author: gre
// License: MIT
// Description: Clods of mud are slung sideways at the outgoing picture: each one smacks flat into a glossy splat with fingers and drops flung ahead in its direction, then dries from its thin rim inward, crazes into a crust and the flakes curl up and drop off one by one, the picture underneath now the incoming one
// Tags: mud, throw, splat, dry, crack, nature

// @range(2.0, 6.0) Density of the clods: about how many rows of them fit across the short side of the frame
uniform float rows; // = 3.5
// @range(0.0, 1.0) Size of the dried flakes
uniform float flakes; // = 0.5
// @color Color of the wet mud
uniform vec4 mudColor; // = vec4(0.27, 0.19, 0.12, 1.0)

const float FLIGHT = 0.05;
const float DRY = 0.1;
const float CURL = 0.035;
const float FALL = 0.05;
const float LIFE = 0.3;
const float ROW = 0.866;
const float WIDE = 1.25;

vec4 msHash4(vec2 p) {
  vec4 q = fract(p.xyxy * vec4(0.1031, 0.103, 0.0973, 0.1099));
  // a small offset keeps the products small, so the hash rounds the same in every target
  q += dot(q, q.wzxy + 3.33);
  return fract((q.xxyz + q.yzzw) * q.zywx);
}

vec2 msHash2(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.103, 0.0973));
  p3 += dot(p3, p3.yzx + 3.33);
  return fract((p3.xx + p3.yz) * p3.zy);
}

float msHash(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * 0.1031);
  p3 += dot(p3, p3.yzx + 3.33);
  return fract((p3.x + p3.y) * p3.z);
}

float msNoise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = p - i;
  f = f * f * (3.0 - 2.0 * f);
  return mix(
    mix(msHash(i), msHash(i + vec2(1.0, 0.0)), f.x),
    mix(msHash(i + vec2(0.0, 1.0)), msHash(i + vec2(1.0, 1.0)), f.x),
    f.y);
}

// periodic over n cells so the outline has no seam where atan wraps around
float msRing(float t, float n, float seed) {
  float x = t * n;
  float i = floor(x);
  float f = x - i;
  f = f * f * (3.0 - 2.0 * f);
  return mix(msHash(vec2(mod(i, n), seed)), msHash(vec2(mod(i + 1.0, n), seed)), f);
}

// p in the clod's frame (x along its flight, in units of its size); negative inside
float msSplat(vec2 p, float grow, vec2 seed) {
  vec2 e = p / vec2(WIDE, 1.0);
  float l = length(e);
  float t = atan(e.y, e.x + 1e-5) / 6.28318531 + 0.5;
  float ahead = max(e.x / max(l, 1e-4), 0.0);
  float spike = msRing(t, 29.0, seed.y);
  // never below 0.75: on the stretched hex grid every point lies within 0.68 of a clod
  float r = 0.75 + 0.1 * (2.0 + sin(18.85 * t + seed.x) + sin(31.42 * t + 1.7 * seed.x)) + (0.15 + 1.1 * ahead * ahead * ahead * ahead) * spike * spike * spike;
  // soft cap keeps the fingers inside the neighbour search without cutting their tips flat
  r = 0.95 + (r - 0.95) / (1.0 + 0.6 * max(r - 0.95, 0.0));
  float body = l - r * grow;
  float spray = smoothstep(0.4, 0.85, ahead) * (1.0 - smoothstep(1.4, 1.6, l / grow));
  if (spray <= 0.0) return body;
  float drops = (0.6 + 0.25 * smoothstep(0.9, 1.6, l) - msNoise(vec2(e.x * 0.6, e.y) * 4.0 + seed)) * 1.5;
  return min(body, mix(1.0, drops, spray));
}

vec3 msFlat(float age) {
  return mix(mudColor.rgb * 0.75, mudColor.rgb * 1.45 + 0.09, smoothstep(0.03, 0.12, age));
}

vec4 transition(vec2 uv) {
  float scale = rows * ROW / min(ratio, 1.0);
  float px = scale * min(ratio, 1.0) / 1080.0 * 1.5;
  vec2 q = vec2(uv.x * ratio, uv.y) * scale;
  float row = floor(q.y / ROW);

  // only the newest splat over this pixel is fully shaded; the others are flat mud along its rim
  float top = -1.0;
  float topCover = 0.0;
  float topS = 0.0;
  float gone = 0.0;
  float older = 0.0;
  float olderS = 0.0;
  float newer = 0.0;
  float newerS = 0.0;
  vec2 tCenter = vec2(0.0);
  vec2 tDir = vec2(1.0, 0.0);
  vec4 tHash = vec4(0.0);
  float clod = 0.0;
  vec3 clodCol = vec3(0.0);

  for (int j = -1; j <= 1; j++) {
    float r = row + float(j);
    float off = 0.5 * mod(r, 2.0);
    float col = floor(q.x / WIDE - off);
    for (int i = -2; i <= 2; i++) {
      vec2 c = vec2(col + float(i), r);
      vec4 h = msHash4(c + 31.0);
      float hit = 0.06 + 0.62 * h.x;
      float s = progress - hit;
      if (s < -FLIGHT || (max(gone, topCover) >= 1.0 && s > LIFE)) continue;
      vec2 center = vec2((c.x + off + 0.5 + (h.y - 0.5) * 0.08) * WIDE, (r + 0.5 + (h.z - 0.5) * 0.08) * ROW);
      vec2 d = q - center;
      if (s >= 0.0 && dot(d, d * vec2(0.17, 0.55)) > 1.0) continue;
      vec2 dir = normalize(vec2(h.w < 0.5 ? 1.0 : -1.0, (fract(h.w * 7.0) - 0.5) * 0.24));
      float R = 0.95 + 0.08 * fract(h.y * 5.0);

      if (s < 0.0) {
        float f = 1.0 + s / FLIGHT;
        float e = 1.0 - (1.0 - f) * (1.0 - f);
        // comes in from the side and from the viewer, so it travels and shrinks at once
        vec2 bp = center - dir * 1.7 * (1.0 - e) + vec2(0.0, 0.5 * e * (1.0 - e));
        float br = 0.3 * (1.0 + 0.8 * (1.0 - e));
        vec2 bd = q - bp;
        bd = vec2(dot(bd, dir) / (1.0 + 0.8 * (1.0 - e)), dot(bd, vec2(-dir.y, dir.x))) / br;
        float bl = length(bd);
        float b = smoothstep(0.0, 0.2, f) * (1.0 - smoothstep(1.0 - mix(0.4, px / br, e), 1.0, bl));
        if (b > clod) {
          clod = b;
          vec2 bn = vec2(dot(bd, vec2(dir.x, -dir.y)), dot(bd, dir.yx));
          vec3 n = vec3(bn, sqrt(max(1.0 - bl * bl, 0.0)));
          float lit = max(dot(n, vec3(-0.45, 0.55, 0.7)), 0.0);
          clodCol = mudColor.rgb * (0.55 + 0.6 * lit) + 0.4 * pow(lit, 24.0);
        }
        continue;
      }

      float grow = mix(0.35, 1.0, sqrt(min(s / 0.015, 1.0)));
      vec2 p = vec2(dot(d, dir), dot(d, vec2(-dir.y, dir.x))) / R;
      float cover = 1.0 - smoothstep(-px, px, msSplat(p, grow, floor(h.zw * 60.0)) * R);
      float stuck = cover * (1.0 - smoothstep(0.06, 0.2, s));
      gone = max(gone, cover - stuck);
      if (cover > 0.5 && hit > top) {
        if (topCover * (1.0 - smoothstep(0.06, 0.2, topS)) > older) {
          older = topCover * (1.0 - smoothstep(0.06, 0.2, topS));
          olderS = topS;
        }
        top = hit;
        topCover = cover;
        topS = s;
        tCenter = center;
        tDir = dir;
        tHash = h;
      } else if (cover <= 0.5 && hit > top && stuck > newer) {
        newer = stuck;
        newerS = s;
      } else if (stuck > older) {
        older = stuck;
        olderS = s;
      }
    }
  }

  vec4 fromCol = getFromColor(uv);
  vec4 toCol = getToColor(uv);
  vec4 behind = mix(fromCol, toCol, gone);
  vec4 res = mix(behind, vec4(msFlat(olderS), 1.0), older * mudColor.a);

  if (top > 0.0) {
    float age = progress - top;
    float R = 0.95 + 0.08 * fract(tHash.y * 5.0);
    vec2 seed = floor(tHash.zw * 60.0);
    vec2 side = vec2(-tDir.y, tDir.x);

    float k = mix(5.0, 2.0, flakes);
    vec2 fq = q * k;
    // wavy cracks rather than straight cell borders
    fq += sin(fq.yx * vec2(1.9, 1.7) + vec2(1.3, 4.1)) * 0.22;
    vec2 rest = fq;
    vec2 fc = floor(fq);
    float d1 = 9.0;
    vec2 a = vec2(0.0);
    vec2 ac = vec2(0.0);
    for (int j = -1; j <= 1; j++) {
      for (int i = -1; i <= 1; i++) {
        vec2 g = fc + vec2(float(i), float(j));
        vec2 o = g + 0.5 + (msHash2(g) - 0.5) * 0.8;
        float dd = dot(fq - o, fq - o);
        if (dd < d1) {
          d1 = dd;
          a = o;
          ac = g;
        }
      }
    }
    vec4 fh = msHash4(ac + 7.0);

    float letGo = 1.0;
    if (age > 0.05) {
      vec2 sp = (a / k - tCenter);
      float seedDepth = clamp((1.1 - length(vec2(dot(sp, tDir) / WIDE, dot(sp, side)) / R)) * 1.6, 0.0, 1.0);
      // rim flakes are dry first, so they let go first
      letGo = 0.04 + DRY * (seedDepth + 0.15) / 1.15 + 0.03 * fh.z;
    }
    float curl = clamp((age - letGo) / CURL, 0.0, 1.0);
    float fall = clamp((age - letGo - CURL) / FALL, 0.0, 1.0);
    float shrink = (1.0 - 0.14 * curl) * (1.0 - fall);
    vec2 drift = vec2(0.08 * (fh.w - 0.5), -0.3) * fall * fall;
    vec2 pq = a + (fq - a - drift) / max(shrink, 1e-3);

    vec2 pl = q + (pq - rest) / k - tCenter;
    vec2 pp = vec2(dot(pl, tDir), dot(pl, side)) / R;
    float sd = msSplat(pp, mix(0.35, 1.0, sqrt(min(age / 0.015, 1.0))), seed) * R;
    float body = 1.0 - smoothstep(-px, px, sd);
    float depth = clamp(-sd / R * 1.6 + 0.15 * (msNoise(pl * 3.0) - 0.5), 0.0, 1.0);
    float dry = smoothstep(depth, depth + 0.15, (age - 0.025) / DRY * 1.15);

    // the exact border distance is only needed once cracks show
    float edge = 1.0;
    if (curl > 0.0 || dry > 0.6) {
      edge = 9.0;
      for (int j = -1; j <= 1; j++) {
        for (int i = -1; i <= 1; i++) {
          vec2 g = ac + vec2(float(i), float(j));
          vec2 o = g + 0.5 + (msHash2(g) - 0.5) * 0.8;
          vec2 ab = o - a;
          float len = length(ab);
          if (len > 1e-3) edge = min(edge, dot(0.5 * (a + o) - pq, ab / len));
        }
      }
    }
    float plate = smoothstep(-px * k, px * k, edge + 0.3 * (1.0 - curl)) * step(fall, 0.999);

    vec3 tint = mudColor.rgb * (0.9 + 0.2 * fract(tHash.w * 13.0));
    vec3 col = (tint * 1.45 + 0.09) * (0.82 + 0.3 * msNoise(pq * 6.0));
    if (dry < 1.0) {
      // ridges stretched along the flight, as the mud smeared when it hit
      vec2 wq = vec2(pp.x * 1.5, pp.y * 4.5) + seed;
      float g0 = msNoise(wq);
      vec2 slope = (vec2(msNoise(wq + vec2(0.2, 0.0)), msNoise(wq + vec2(0.0, 0.2))) - g0) * vec2(1.5, 3.0);
      vec3 nrm = normalize(vec3(normalize(pl + 1e-5) * 1.2 * (1.0 - depth) * (1.0 - depth) + tDir * slope.x + side * slope.y, 1.0));
      float diff = max(dot(nrm, normalize(vec3(-0.5, 0.6, 0.8))), 0.0);
      float spec = pow(max(dot(nrm, normalize(vec3(-0.25, 0.3, 1.0))), 0.0), 30.0);
      vec3 wetCol = tint * (0.45 + 0.55 * diff) * (0.8 + 0.4 * g0) + 0.4 * spec;
      // the drying front is darker: damp and matte, not yet pale
      col = mix(wetCol, col, dry) * (1.0 - 0.5 * dry * (1.0 - dry));
    }
    float crackLine = (1.0 - smoothstep(0.0, 0.035, edge)) * smoothstep(0.6, 1.0, dry);
    col *= 1.0 - 0.6 * crackLine;
    // a curled flake catches the light on its lifted rim and turns away as it drops
    col *= (1.0 + 0.35 * curl * (1.0 - smoothstep(0.0, 0.15, edge))) * (1.0 - 0.45 * fall);

    float m = body * plate;
    float shadow = max(curl - fall, 0.0) * (1.0 - smoothstep(0.0, 0.2, -edge)) * step(edge, 0.0) * body;
    vec4 inside = toCol;
    inside.rgb *= 1.0 - 0.45 * shadow;
    // translucent mud shows the outgoing picture until it flakes off
    inside = mix(inside, mix(behind, vec4(col, 1.0), mudColor.a), clamp(m / max(topCover, 1e-3), 0.0, 1.0));
    res = mix(res, inside, topCover);
  }
  if (newer > 0.0 && newerS < progress - top) res = mix(res, vec4(msFlat(newerS), 1.0), newer * mudColor.a);
  return mix(res, vec4(clodCol, 1.0), clod * mudColor.a);
}
