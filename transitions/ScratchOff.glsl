// Author: gre
// License: MIT
// Description: Overlapping diagonal zig-zag strokes scrub across the outgoing image like a silver lottery scratch-off ticket, leaving brushed foil flakes along ragged edges as the incoming image is revealed
// Tags: scratch, foil, metallic, wipe, tactile
// Preview: 0.45

// @range(0.15, 0.28) Width of each scratch stroke
uniform float brushSize; // = 0.20
// @range(0, 1) Raggedness of the scraped foil edges
uniform float roughness; // = 0.55
// @color Color of the metallic scratch-off foil
uniform vec4 foilColor; // = vec4(0.84, 0.86, 0.90, 1.0)

float hash1(vec2 p) {
  return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = fract(p);
  vec2 u = f * f * (3.0 - 2.0 * f);
  return mix(
    mix(hash1(i), hash1(i + vec2(1.0, 0.0)), u.x),
    mix(hash1(i + vec2(0.0, 1.0)), hash1(i + vec2(1.0, 1.0)), u.x),
    u.y
  );
}

float sdSegment(vec2 p, vec2 a, vec2 b) {
  vec2 pa = p - a;
  vec2 ba = b - a;
  float h = clamp(dot(pa, ba) / max(dot(ba, ba), 0.0001), 0.0, 1.0);
  return length(pa - ba * h);
}

vec4 transition(vec2 uv) {
  vec4 fromCol = getFromColor(uv);
  vec4 toCol = getToColor(uv);

  float ang = -0.52;
  float ca = cos(ang);
  float sa = sin(ang);
  vec2 c = uv - 0.5;
  vec2 q = vec2(c.x * ca - c.y * sa, c.x * sa + c.y * ca);

  float totalT = progress * 8.0;
  float minDist = 10.0;

  for (int i = 0; i < 8; i++) {
    float fi = float(i);
    float segT = clamp(totalT - fi, 0.0, 1.0);
    if (segT > 0.0001) {
      float y0 = mix(0.82, -0.82, fi / 7.0);
      float y1 = mix(0.82, -0.82, min(fi + 1.0, 7.0) / 7.0);
      float dir = mod(fi, 2.0) < 0.5 ? 1.0 : -1.0;
      vec2 a = vec2(-0.92 * dir, y0);
      vec2 b = vec2(0.92 * dir, mix(y0, y1, 0.55));
      minDist = min(minDist, sdSegment(q, a, mix(a, b, segT)));
    }
  }

  float n1 = vnoise(q * 18.0 + vec2(3.1, 7.4));
  float n2 = vnoise(q * 48.0 + vec2(11.3, 2.7));
  float ragged = ((n1 - 0.5) * 0.055 + (n2 - 0.5) * 0.024) * roughness;

  // Widen the final strokes so ragged edges clear the rotated corners before progress reaches 1
  float endBoost = 0.65 * smoothstep(0.82, 0.99, progress);
  float effectiveR = brushSize * smoothstep(0.0, 0.025, progress) + endBoost;
  float edgeVal = minDist - effectiveR + ragged;

  float revealed = smoothstep(0.012, -0.012, edgeVal);
  revealed = mix(revealed, 1.0, smoothstep(0.95, 1.0, progress));

  float rimFade = 1.0 - smoothstep(0.90, 1.0, progress);
  float foilRim = smoothstep(0.036, 0.0, abs(edgeVal - 0.010)) * smoothstep(0.0, 0.02, progress) * rimFade;

  float crumbNoise = hash1(floor(uv * vec2(120.0 * ratio, 120.0)));
  float crumbZone = smoothstep(0.0, -0.06, edgeVal) * smoothstep(-0.14, -0.02, edgeVal);
  float crumbs = step(0.91, crumbNoise) * crumbZone * (1.0 - smoothstep(0.88, 1.0, progress));

  float brushGrain = 0.80 + 0.25 * sin(q.x * 260.0 + n1 * 8.0) + 0.15 * n2;
  vec3 silverRgb = foilColor.rgb * brushGrain + vec3(0.18) * (n2 * n2 * n2);

  float lipShadow = smoothstep(-0.035, 0.0, edgeVal) * smoothstep(0.012, -0.005, edgeVal) * rimFade;
  vec4 shadedTo = vec4(toCol.rgb * (1.0 - 0.30 * lipShadow), toCol.a);

  vec4 col = mix(fromCol, shadedTo, revealed);
  float foilMask = clamp(max(foilRim * 0.92, crumbs * 0.85), 0.0, 1.0);
  float refAlpha = max(fromCol.a, toCol.a);
  col.rgb = mix(col.rgb, silverRgb, foilMask * foilColor.a * refAlpha);
  col.a = max(col.a, foilMask * foilColor.a * refAlpha);

  return col;
}
