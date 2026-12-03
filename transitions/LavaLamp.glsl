// Author: gre
// License: MIT
// Description: Buoyant glossy metaball wax blobs rise and sink lazily across the frame, merging with smooth surface tension and refracting the incoming image inside until they coalesce over the whole frame
// Tags: liquid, metaball, glossy, organic, refraction
// Preview: 0.45

// @range(0.05, 0.4, 0.01) Softness of the metaball surface-tension blend
uniform float viscosity; // = 0.18
// @color Warm subsurface glow tint along the wax rims
uniform vec4 glowColor; // = vec4(1.0, 0.45, 0.15, 1.0)

vec4 transition(vec2 uv) {
  vec2 p = (uv - 0.5) * vec2(ratio, 1.0);
  float env = 4.0 * progress * (1.0 - progress);
  float grow = progress * (1.45 - 0.45 * progress);

  float field = 0.0;
  vec2 grad = vec2(0.0);

  for (int i = 0; i < 7; i++) {
    float fi = float(i);
    float seed = fi * 1.6180339;
    float xBase = (fract(sin(seed * 19.31) * 43758.5453) - 0.5) * ratio * 0.88;
    float yStart = (fract(sin(seed * 37.17) * 28461.2317) - 0.5) * 0.85;
    float dir = mod(fi, 2.0) < 0.5 ? 1.0 : -1.0;

    vec2 center = vec2(
      xBase + sin(progress * 4.2 + seed * 5.0) * 0.12 * ratio,
      yStart + dir * (progress - 0.5) * 0.55
    );

    float sizeVar = 0.24 + 0.12 * fract(sin(seed * 73.11) * 19283.41);
    float r = grow * sizeVar * max(ratio, 1.0);
    float r2 = r * r;

    vec2 d = p - center;
    float denom = dot(d, d) + 0.018;
    field += r2 / denom;
    grad += -2.0 * r2 * d / (denom * denom);
  }

  // Global swell guarantees all blobs coalesce cleanly before progress reaches 1.0
  field += smoothstep(0.62, 0.96, progress) * 2.8;

  float edgeW = clamp(viscosity, 0.05, 0.4);
  float blobMask = smoothstep(1.0 - edgeW, 1.0 + edgeW, field);

  vec2 nxy = grad / (1.0 + length(grad));
  vec2 refractOffset = nxy * 0.065 * env;

  vec4 fromCol = getFromColor(uv);
  vec4 toCol = getToColor(clamp(uv + refractOffset * blobMask, 0.0, 1.0));
  vec4 baseCol = mix(fromCol, toCol, blobMask);

  vec3 normal = normalize(vec3(nxy * 2.4, 1.0));
  vec3 lightDir = normalize(vec3(-0.45, 0.65, 0.6));
  float spec = pow(max(dot(reflect(-lightDir, normal), vec3(0.0, 0.0, 1.0)), 0.0001), 20.0);
  float rim = blobMask * (1.0 - blobMask) * 4.0;
  float domeSheen = blobMask * env * (1.0 - normal.z);

  vec3 waxGlow = glowColor.rgb * glowColor.a * (rim * 0.55 + domeSheen * 0.45) * env;
  vec3 specular = vec3(1.0) * spec * blobMask * env * 0.65;

  return vec4(baseCol.rgb + (waxGlow + specular) * baseCol.a, baseCol.a);
}
