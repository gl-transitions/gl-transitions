// Author: gre
// License: MIT
// Description: A writhing electric arc buzzes between the two sides of the frame and climbs the picture like on a Jacob's ladder, bowing upward as the hot air carries it and making the air shimmer above it; behind it the incoming picture shows through a fading violet afterglow, until the arc runs off the top
// Tags: electricity, arc, discharge, plasma, light, reveal

// @range(0.0, 0.5) How far the middle of the arc rises above its ends
uniform float bow; // = 0.22
// @range(0.0, 1.0) How much the arc writhes and crackles
uniform float crackle; // = 0.6
// @color Color of the arc's glow and afterglow (its alpha is its strength)
uniform vec4 glowColor; // = vec4(0.62, 0.48, 1.0, 1.0)

float jlHash(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * 0.1031);
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.x + p3.y) * p3.z);
}

float jlNoise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = p - i;
  f = f * f * (3.0 - 2.0 * f);
  return mix(mix(jlHash(i), jlHash(i + vec2(1.0, 0.0)), f.x),
             mix(jlHash(i + vec2(0.0, 1.0)), jlHash(i + vec2(1.0, 1.0)), f.x), f.y) * 2.0 - 1.0;
}

float jlJag(float x, float t) {
  return jlNoise(vec2(x * 4.0, t)) * 0.45
       + jlNoise(vec2(x * 13.0, t * 1.7 + 3.1)) * 0.33
       + jlNoise(vec2(x * 38.0, t * 2.9 + 7.4)) * 0.22;
}

vec4 transition(vec2 uv) {
  float t = progress * 40.0;
  float u = uv.x * 2.0 - 1.0;
  float amp = 0.08 * crackle;
  // the ends lag the middle so the arc stretches into a bow while it climbs
  float b = bow * (0.4 + 0.6 * progress);
  // the hot arc speeds up as it rises
  float climb = mix(progress, progress * progress, 0.35);
  float y0 = mix(-b - amp - 0.06, 1.0 + amp + 0.06, climb);
  float c = y0 + b * (1.0 - u * u) + amp * jlJag(uv.x * ratio, t);
  float dy = uv.y - c;
  // vertical distance overestimates on steep parts of the bow
  float slope = -4.0 * b * u / ratio;
  float norm = inversesqrt(1.0 + slope * slope);
  float d = abs(dy) * norm;
  float c2 = c + amp * 1.4 * jlJag(uv.x * ratio * 0.7 + 5.3, t * 0.8 + 20.0) * (1.0 - u * u);
  float d2 = abs(uv.y - c2) * norm;

  float env = smoothstep(0.0, 0.06, progress) * (1.0 - smoothstep(0.94, 1.0, progress));
  float buzz = env * (0.85 + 0.15 * jlNoise(vec2(t * 3.0, 1.0)));

  float heat = env * exp(-max(dy, 0.0) / 0.12) * smoothstep(0.0, 0.01, dy);
  float sx = uv.x + jlNoise(vec2(uv.x * ratio * 14.0, uv.y * 20.0 - t * 0.6)) * 0.012 * heat;
  vec4 col = mix(getToColor(uv), getFromColor(vec2(1.0 - abs(1.0 - abs(sx)), uv.y)), smoothstep(-0.06, 0.0, dy));

  float after = env * exp(min(dy, 0.0) / 0.18) * (1.0 - smoothstep(-0.02, 0.0, dy));
  vec3 g = glowColor.rgb;
  float ga = glowColor.a;
  col.rgb = min(col.rgb * (1.0 + 0.2 * ga * buzz * exp(-d / 0.06)), vec3(col.a));
  col.rgb = mix(col.rgb, col.rgb * 0.75 + g * (0.35 * dot(col.rgb, vec3(0.3, 0.59, 0.11)) + 0.1 * col.a), after * ga * 0.6);

  vec2 q = vec2(min(uv.x, 1.0 - uv.x) * ratio, dy);
  float roots = exp(-length(q) / 0.02);
  float core = ga * buzz * ((1.0 - smoothstep(0.0, 0.0035, d)) + 0.5 * exp(-d / 0.006) + 0.5 * (1.0 - smoothstep(0.0, 0.0025, d2)) + 0.8 * roots);
  float halo = ga * buzz * (0.5 * exp(-d / 0.025) + 0.25 * exp(-d / 0.09) + 0.25 * exp(-d2 / 0.012) + 0.6 * exp(-length(q) / 0.06));
  vec3 light = clamp(mix(vec3(1.0), g, 0.15) * core + g * halo, 0.0, 1.0);
  // screen keeps bright pictures from clipping to a flat white band
  col.rgb += light * (1.0 - col.rgb);
  col.a += max(light.r, max(light.g, light.b)) * (1.0 - col.a);
  return col;
}
