// Author: gre
// License: MIT
// Description: Fractures the frame into overlapping angular Cubist planes tilted at shifting perspectives with warm and cool tonal facets before unifying into the incoming image
// Tags: art, cubism, geometric, planes, shatter, artistic
// Preview: 0.48

// @range(3, 12) Number of Cubist plane facets across the height
uniform float facets; // = 6.0
// @range(0.1, 0.8) Maximum angular tilt of each facet in radians
uniform float tilt; // = 0.35
// @range(0, 0.6) Strength of the warm and cool tonal facet tinting
uniform float warmth; // = 0.24

vec2 hash22(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.xx + p3.yz) * p3.zy);
}

vec4 transition(vec2 uv) {
  float bell = 4.0 * progress * (1.0 - progress);
  float env = bell * (0.7 + 0.3 * bell);

  vec2 grid = vec2(facets * ratio, facets);
  vec2 p = uv * grid;
  vec2 baseCell = floor(p);
  vec2 local = fract(p);

  float d1 = 10.0;
  float d2 = 10.0;
  vec2 bestSite = vec2(0.0);
  vec2 bestRand = vec2(0.0);

  for (int y = -1; y <= 1; y++) {
    for (int x = -1; x <= 1; x++) {
      vec2 neighbor = vec2(float(x), float(y));
      vec2 cell = baseCell + neighbor;
      vec2 rnd = hash22(cell);
      vec2 site = neighbor + 0.15 + 0.70 * rnd;
      float d = length(local - site);

      if (d < d1) {
        d2 = d1;
        d1 = d;
        bestSite = cell + 0.15 + 0.70 * rnd;
        bestRand = rnd;
      } else if (d < d2) {
        d2 = d;
      }
    }
  }

  vec2 planeCenter = bestSite / grid;
  vec2 rnd2 = hash22(floor(bestSite) + 17.3);

  float angle = (bestRand.x - 0.5) * 2.0 * tilt * env;
  vec2 slide = (bestRand - 0.5) * 0.22 * env;
  float planeScale = 1.0 + (rnd2.x - 0.5) * 0.28 * env;

  float ca = cos(angle);
  float sa = sin(angle);
  vec2 rel = (uv - planeCenter) * vec2(ratio, 1.0);
  vec2 rotRel = vec2(ca * rel.x - sa * rel.y, sa * rel.x + ca * rel.y) / vec2(ratio, 1.0);
  vec2 facetUv = clamp(planeCenter + rotRel * planeScale + slide, 0.0, 1.0);

  // Per-facet swap completes strictly within (0.15, 0.85) for exact endpoint continuity
  float swapStart = 0.15 + bestRand.y * 0.35;
  float planeSwap = smoothstep(swapStart, swapStart + 0.35, progress);

  vec4 facetCol = mix(getFromColor(facetUv), getToColor(facetUv), planeSwap);

  vec3 warmTone = vec3(1.10, 0.96, 0.80);
  vec3 coolTone = vec3(0.80, 0.92, 1.06);
  vec3 facetTint = mix(coolTone, warmTone, step(0.5, rnd2.y));
  float planeShade = 1.0 + clamp(dot(rel, vec2(ca, sa)) * 1.4, -0.18, 0.18) * env;

  vec3 rgb = mix(facetCol.rgb, facetCol.rgb * facetTint * planeShade, warmth * 2.2 * env);

  float edgeSeam = smoothstep(0.045, 0.0, d2 - d1) * env;
  rgb = mix(rgb, rgb * 0.60 + vec3(0.10, 0.09, 0.07) * facetCol.a, edgeSeam * 0.72);

  return vec4(rgb, facetCol.a);
}
