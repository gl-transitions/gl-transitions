// Author: gre
// License: MIT
// Description: The outgoing picture is a plaster wall broken up with a jackhammer: blow after blow lands here and there, each one throws out a puff of dust and sends cracks running through the plaster, then the wall crumbles away in chunks around the hit, showing raw broken edges and the incoming picture behind, until the craters join and the last chunks fall
// Tags: jackhammer, plaster, crater, cracks, dust, demolition, tool

// @range(0.15, 0.45) Spacing between blows, in frame heights
uniform float spacing; // = 0.27
// @range(0, 1) Amount of dust thrown up by each blow
uniform float dust; // = 0.6
// @color Raw plaster on the broken edges and its dust
uniform vec4 plaster; // = vec4(0.86, 0.83, 0.77, 1.0)

float hash(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * 0.1031);
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.x + p3.y) * p3.z);
}

vec2 hash2(vec2 p) {
  return vec2(hash(p), hash(p + 19.19));
}

float noise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = p - i;
  f = f * f * (3.0 - 2.0 * f);
  return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
             mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// neighbouring blows land at similar times so the last stretch of wall is a real patch, not scattered crumbs;
// the field lives in frame coordinates so every aspect ratio gets early and late blows
float strikeTime(vec2 cell, vec2 u) {
  float n = 0.5 + 0.25 * (sin(u.x * 4.0 + 1.7) + sin(u.y * 3.5 + u.x * 1.6 + 0.3));
  float h = clamp((n - 0.2) / 0.6, 0.0, 1.0);
  return 0.05 + 0.55 * clamp(0.7 * h + 0.3 * hash(cell + 3.7), 0.0, 1.0);
}

vec2 mirror(vec2 v) {
  return 1.0 - abs(1.0 - mod(v, 2.0));
}

vec4 over(vec4 dst, vec3 c, float a) {
  float oa = a + dst.a * (1.0 - a);
  return vec4(mix(dst.rgb, c, a / max(oa, 1e-5)), oa);
}

vec4 transition(vec2 uv) {
  float tp = 0.04 + 0.8 * progress;
  vec2 p = uv * vec2(ratio, 1.0);
  float C = spacing;
  vec2 g = floor(p / C);

  float cs = C * 0.16;
  vec2 cg = floor(p / cs);
  float d1 = 9.0, d2 = 9.0;
  vec2 cA = vec2(0.0), cB = vec2(0.0), idA = vec2(0.0), idB = vec2(0.0);
  for (int y = -1; y <= 1; y++) {
    for (int x = -1; x <= 1; x++) {
      vec2 id = cg + vec2(float(x), float(y));
      // narrow jitter keeps the second-nearest site inside the 3x3 search
      vec2 c = (id + 0.25 + 0.5 * hash2(id)) * cs;
      float d = length(p - c);
      if (d < d1) { d2 = d1; cB = cA; idB = idA; d1 = d; cA = c; idA = id; }
      else if (d < d2) { d2 = d; cB = c; idB = id; }
    }
  }
  vec2 n = normalize(cB - cA);
  float e = dot(0.5 * (cA + cB) - p, n);

  float jA = 0.25 * cs * (hash(idA) - 0.5);
  float jB = 0.25 * cs * (hash(idB) - 0.5);
  float rag = 0.1 * C * (noise(p / C * 3.0) - 0.5);
  float kA = -9.0, kB = -9.0, crack = -9.0, puff = 0.0;
  vec2 hit = vec2(0.0), hitCell = vec2(0.0);
  for (int y = -1; y <= 1; y++) {
    for (int x = -1; x <= 1; x++) {
      vec2 cell = g + vec2(float(x), float(y));
      vec2 site = (cell + 0.35 + 0.3 * hash2(cell)) * C;
      float age = tp - strikeTime(cell, site / vec2(ratio, 1.0));
      float struck = step(0.0, age);
      float ga = clamp(age / 0.3, 0.0, 1.0);
      float grow = 0.2 * smoothstep(0.0, 0.15, ga) + 0.8 * ga * ga;
      float rad = (C * (0.06 + 0.9 * grow) + rag) * struck - 9.0 * (1.0 - struck);
      kA = max(kA, rad - length(cA - site) - jA);
      kB = max(kB, rad - length(cB - site) - jB);
      vec2 d = p - site;
      float r = length(d);
      // capped below the 1.35 spacing reach of the 3x3 search so cracks never stop on a cell border
      float ck = min(rad + C * 0.55 * smoothstep(0.0, 0.06, age), 1.25 * C) - r;
      if (ck > crack) { crack = ck; hit = site; hitCell = cell; }
      float da = clamp(age / 0.16, 0.0, 1.0);
      d.y += C * 0.25 * da;
      float pr = C * (0.3 + 0.6 * da);
      float q = max(1.0 - dot(d, d) / (pr * pr), 0.0);
      puff = max(puff, q * (1.0 - da) * smoothstep(0.0, 0.015, age));
    }
  }

  float fw = 0.07 * C;
  float fA = max(clamp(kA / fw, 0.0, 1.0), smoothstep(0.0, 0.08, progress - 0.82 - 0.08 * hash(idA + 9.0)));
  float fB = max(clamp(kB / fw, 0.0, 1.0), smoothstep(0.0, 0.08, progress - 0.82 - 0.08 * hash(idB + 9.0)));
  float end = 1.0 - smoothstep(0.85, 1.0, progress);

  float aa = 0.0015;
  // chunks erode instead of vanishing so each one leaves over several frames
  float thr = mix(-aa, 1.3 * cs, fA);
  float solid = smoothstep(thr - aa, thr, e) * (1.0 - step(1.0, fA));

  vec4 from = getFromColor(mirror(uv + vec2(0.0, 0.05 * fA * fA)));
  vec4 wall = from;
  wall.rgb *= 1.0 - 0.25 * fA;
  // only borders pointing away from the hit crack, which chains them into jagged rays
  vec2 dh = p - hit + 1e-5;
  float radial = abs(dot(vec2(-n.y, n.x), normalize(dh)));
  // a whole number of sectors per turn so the atan branch cut leaves no seam
  float ray = abs(fract(atan(dh.y, dh.x) * (7.0 / 6.2831853) + hash(hitCell + 7.0)) - 0.5);
  float line = (1.0 - smoothstep(0.6 * aa, 1.6 * aa, e)) * smoothstep(0.45, 0.65, radial) * (1.0 - smoothstep(0.12, 0.2, ray));
  wall.rgb *= 1.0 - 0.75 * line * smoothstep(0.0, 0.35 * C, crack) * (1.0 - step(1.0, fA));

  vec4 to = getToColor(uv);
  float edgeB = (1.0 - smoothstep(0.0, 0.5, fB)) * end;
  float rimW = 0.035 * C * (0.7 + 0.8 * max(dot(-n, vec2(0.0, -1.0)), 0.0));
  float rim = (1.0 - smoothstep(rimW - aa, rimW, e)) * edgeB;
  float shade = (1.0 - smoothstep(rimW, rimW + 0.08 * C, e)) * edgeB;
  vec4 hole = vec4(to.rgb * (1.0 - 0.5 * shade), to.a);
  float lit = 0.7 + 0.3 * dot(-n, vec2(-0.6, 0.8));
  hole = over(hole, plaster.rgb * lit, rim * plaster.a);

  vec4 col = mix(hole, wall, solid);
  float wisp = 0.65 * noise(p / C * 5.0 + vec2(0.0, tp * 6.0)) + 0.35 * noise(p / C * 11.0 - tp * 4.0);
  float pa = 0.75 * smoothstep(0.08, 0.6, puff * dust * (0.3 + wisp)) * end;
  return over(col, plaster.rgb, pa * plaster.a);
}
