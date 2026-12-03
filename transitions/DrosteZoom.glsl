// Author: gre
// License: MIT
// Description: A recursive picture-in-picture Droste effect nests the incoming image inside gently tilted framed windows spiraling smoothly inward as the camera zooms into the incoming image
// Tags: droste, zoom, recursive, spiral, optical
// Preview: 0.45

// @range(-0.6, 0.6) Rotation tilt per recursive nesting level in radians
uniform float tilt; // = 0.22
// @range(0.35, 0.72) Scale ratio between consecutive nested frames
uniform float nestRatio; // = 0.56
// @range(0, 0.06) Width of the gallery mat border around each nested frame
uniform float frameWidth; // = 0.022

vec2 rotate2d(vec2 p, float a) {
  float c = cos(a);
  float s = sin(a);
  return vec2(c * p.x - s * p.y, s * p.x + c * p.y);
}

vec4 transition(vec2 uv) {
  float t = progress * progress * (3.0 - 2.0 * progress);

  float s0 = mix(1.0, 1.0 / max(nestRatio, 0.2), t);
  float rot0 = tilt * t;

  float s1 = t;
  float rot1 = -tilt * (1.0 - t);

  float innerDecay = nestRatio * smoothstep(1.0, 0.62, t);

  vec2 centered = (uv - 0.5) * vec2(ratio, 1.0);
  vec2 p0 = rotate2d(centered, -rot0);
  vec2 uv0 = p0 / (vec2(ratio, 1.0) * s0) + 0.5;
  vec4 col = getFromColor(clamp(uv0, 0.0, 1.0));

  for (int k = 1; k < 5; k++) {
    float fk = float(k);
    float sk = s1 * pow(max(innerDecay, 0.0001), fk - 1.0);
    float rotK = rot1 - tilt * (fk - 1.0);

    float levelVis = smoothstep(0.003, 0.025, sk);
    float frameVis = levelVis * smoothstep(1.0, 0.90, sk);

    vec2 pk = rotate2d(centered, -rotK);
    vec2 luv = pk / (vec2(ratio, 1.0) * max(sk, 0.0001)) + 0.5;

    vec2 dBox = abs(luv - 0.5) - 0.5;
    float outDist = length(max(dBox, 0.0));
    float inEdge = max(dBox.x, dBox.y);

    float aa = 0.004 / max(sk, 0.05);
    // Expand the inside mask as sk reaches 1.0 so boundary pixels at progress 1.0 are fully covered
    float fullCover = smoothstep(0.96, 1.0, sk) * aa * 2.0;
    float inside = smoothstep(aa, -aa, inEdge - fullCover) * levelVis;
    float shadow = exp(-outDist * 14.0) * (1.0 - inside) * frameVis * 0.42;

    col.rgb *= (1.0 - shadow);

    vec2 clampedUV = clamp(luv, 0.0, 1.0);
    float isIncoming = mod(fk, 2.0);
    vec4 levelCol = mix(getFromColor(clampedUV), getToColor(clampedUV), isIncoming);

    float borderMask = smoothstep(-frameWidth - aa, -frameWidth + aa, inEdge) * frameVis;
    levelCol.rgb = mix(levelCol.rgb, vec3(0.95, 0.94, 0.92), borderMask * 0.9 * levelCol.a);

    col = mix(col, levelCol, inside);
  }

  return col;
}
