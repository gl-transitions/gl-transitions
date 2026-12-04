// Author: gre
// License: MIT
// Description: A storm darkens the outgoing picture and a heavy shaft of rain falls from its cloud base, hits the ground and bursts out both ways in curling gust fronts that race to the edges and swell up to fill the frame; behind the rain the incoming picture shows grey and streaked, then clears as the shower passes
// Tags: weather, rain, storm, nature, reveal
// Preview: 0.45

// @range(0.0, 1.0) Where the rain shaft comes down, across the frame
uniform float center; // = 0.5
// @range(0.0, 1.0) How many rain streaks fall
uniform float rain; // = 0.6
// @color Color of the rain haze; its alpha is the haze opacity
uniform vec4 hazeColor; // = vec4(0.5, 0.54, 0.6, 1.0)
// @color Color of the rain streaks; its alpha is their strength
uniform vec4 rainColor; // = vec4(0.86, 0.9, 0.95, 0.55)

float dbHash(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * 0.1031);
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.x + p3.y) * p3.z);
}

float dbNoise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = p - i;
  f = f * f * (3.0 - 2.0 * f);
  return mix(mix(dbHash(i), dbHash(i + vec2(1.0, 0.0)), f.x),
             mix(dbHash(i + vec2(0.0, 1.0)), dbHash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float dbFbm(vec2 p) {
  return 0.5 * dbNoise(p) + 0.3 * dbNoise(p * 2.1 + 3.7) + 0.2 * dbNoise(p * 4.3 + 8.1);
}

float dbStreaks(vec2 q, float cols, float speed, float seed) {
  float rx = q.x * cols;
  float cid = floor(rx);
  float h = dbHash(vec2(cid, seed));
  float v = fract(q.y * (0.9 + 0.5 * h) + progress * speed * (0.8 + 0.4 * h) + h * 7.0);
  float d = (fract(rx) - 0.5) / 0.17;
  return exp(-d * d) * smoothstep(0.0, 0.03, v) * (1.0 - smoothstep(0.05, 0.45, v))
    * step(1.0 - rain, dbHash(vec2(cid, seed + 5.3)) * 0.999 + 0.001);
}

vec2 dbMirror(vec2 v) {
  return 1.0 - abs(1.0 - mod(v, 2.0));
}

vec4 transition(vec2 uv) {
  float p = progress;
  float s = min(ratio, 1.0);
  float x0 = center * ratio;
  float dx = uv.x * ratio - x0;
  float ax = abs(dx);
  float y = uv.y;
  // each side of the shaft gets its own noise, blended across the middle to avoid a seam
  float left = 1.0 - smoothstep(-0.1, 0.1, dx / s);

  float fall = smoothstep(0.02, 0.3, p);
  float yb = 1.5 - 1.8 * fall * sqrt(fall);
  float o = smoothstep(0.25, 0.85, p);
  float spread = smoothstep(0.26, 0.66, p);
  float reach = 0.05 + (max(x0, ratio - x0) + 0.4) * spread * (2.0 - spread);

  // the lobes ride down the shaft with the falling rain
  vec2 sq = vec2(ax / s + 6.3 * left, y + 1.3 * p);
  float lobes = dbFbm(sq * vec2(3.5, 2.6)) - 0.5;
  float w = s * (0.08 + 0.07 * smoothstep(0.05, 0.3, p) + 0.22 * o
    + 0.09 * exp(-y / 0.15) * smoothstep(0.22, 0.34, p));
  w += 0.1 * s * fall * (dbNoise(vec2(5.0 * left, (y + 1.3 * p) * 3.0)) - 0.5);
  float shaft = min(w - ax, (y - yb) * 0.6) + (0.1 + 0.16 * fall) * s * lobes
    + 0.035 * s * (dbNoise(sq * vec2(18.0, 4.0)) - 0.5);

  // rotating the domain around the head rolls the top of the current into a curl
  float R = (0.06 + 0.13 * spread) * s;
  vec2 c = vec2(reach - R, 0.9 * R);
  vec2 d = vec2(ax, y) - c;
  float spin = (1.5 + 4.0 * o) * (1.0 - smoothstep(0.0, 2.2 * R, length(d)));
  float cs = cos(spin), sn = sin(spin);
  vec2 rq = c + vec2(cs * d.x - sn * d.y, sn * d.x + cs * d.y);
  float H = (0.06 + 0.1 * spread) * s + 1.8 * smoothstep(0.45, 0.86, p);
  float body = min(reach - rq.x, H * sqrt(max(1.0 - pow(max(rq.x, 0.0) / reach, 3.0), 0.0)) - rq.y);
  float head = R - length(vec2(rq.x - c.x, (rq.y - c.y) * 1.2));
  float billow = dbFbm((rq - vec2(reach, 0.0)) * 7.0 / s + vec2(9.1 * left, -p)) - 0.5;
  float outflow = mix(-1.0, max(body, head) + 0.14 * s * billow, smoothstep(0.0, 0.06, o));

  float field = max(max(shaft, outflow), (p - 0.88) * 6.0);
  float inR = smoothstep(-0.03, 0.03, field);
  float rainy = 1.0 - smoothstep(0.6, 0.98, p);
  float storm = smoothstep(0.0, 0.14, p) * (1.0 - smoothstep(0.7, 1.0, p));

  vec2 rq2 = vec2(dx + clamp(dx / (0.25 * s), -1.0, 1.0) * (0.1 + 0.25 * o) * y, y);

  // the haze peaks just inside the rain's edge to hide the swap, then thins out behind it
  float curtain = dbNoise(vec2(rq2.x * 26.0 / s, y * 1.5 + 4.0 * p));
  float fringe = smoothstep(-0.12 * s, 0.05 * s, field);
  float wall = fringe * exp(-max(field - 0.05 * s, 0.0) / (0.12 * s));
  float veil = (1.0 - smoothstep(0.58, 0.9, p)) * (0.75 * wall * (0.75 + 0.5 * clamp(billow + lobes + 0.5, 0.0, 1.0)) * (0.85 + 0.15 * curtain) + inR * (0.2 + 0.15 * curtain));

  float dropsNear = dbStreaks(rq2, 48.0 / s, 7.0, 1.7);
  float dropsFar = dbStreaks(rq2 * vec2(1.0, 1.4) + vec2(0.37, 0.0), 120.0 / s, 5.0, 4.1);
  float streak = (dropsNear + 0.5 * dropsFar) * rainy * max(inR, fringe);

  vec4 a = getFromColor(uv);
  vec4 b = getToColor(dbMirror(uv + vec2((fract(rq2.x * 48.0 / s) - 0.5) * dropsNear * rainy * 0.012, 0.0)));

  float cloud = storm * smoothstep(0.6, 1.05, y + 0.25 * dbFbm(vec2(dx * 2.5 - p, y * 4.0)));
  a.rgb *= (1.0 - 0.35 * storm) * (1.0 - 0.45 * cloud);
  b.rgb *= 1.0 - 0.3 * cloud * rainy;

  float alpha = mix(a.a, b.a, inR);
  vec3 col = alpha > 0.0 ? mix(a.rgb * a.a, b.rgb * b.a, inR) / alpha : vec3(0.0);

  float lit = clamp(2.0 * (lobes + billow) + 0.5, 0.0, 1.0);
  vec3 haze = hazeColor.rgb * (0.6 + 0.6 * lit) * (1.0 - 0.3 * cloud);
  float h = clamp(veil, 0.0, 1.0) * hazeColor.a;
  float outA = h + alpha * (1.0 - h);
  col = outA > 0.0 ? (haze * h + col * alpha * (1.0 - h)) / outA : vec3(0.0);
  float sA = clamp(streak * rainColor.a, 0.0, 1.0);
  float finA = sA + outA * (1.0 - sA);
  col = finA > 0.0 ? (rainColor.rgb * sA + col * outA * (1.0 - sA)) / finA : vec3(0.0);
  return vec4(col, finA);
}
