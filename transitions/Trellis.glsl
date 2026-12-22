// Author: gre
// License: MIT
// Description: The image is painted on slats pinned together like an expanding garden trellis: pulled open, they scissor on their pins, diamonds open between them onto the incoming image, and the lattice stretches wider while its slats thin out and vanish
// Tags: grid, geometric, lattice, rotate
// Preview: 0.45

// @range(4, 30) Number of slats across the width of the frame
uniform float bars; // = 11.0
// @color Pins holding the slats together
uniform vec4 pinColor; // = vec4(0.98, 0.76, 0.32, 1.0)

const float REST = 0.2;
const float EDGE = 0.002;

vec4 transition(vec2 uv) {
  vec2 asp = vec2(ratio, 1.0);
  vec2 p = (uv - 0.5) * asp;
  float m = mix(progress, smoothstep(0.0, 1.0, progress), 0.6);
  float th = mix(REST, 1.0, m);
  float cs = cos(th), sn = sin(th);
  float cs0 = cos(REST), sn0 = sin(REST);
  float w0 = max(ratio, 0.8) / max(bars, 1.0);
  float gap = w0 * sin(2.0 * th) / sin(2.0 * REST) * (1.0 + 1.2 * m * m);
  float thin = 1.0 - pow(clamp((progress - 0.1) / 0.9, 0.0, 1.0), 1.3);
  // below the edge width a slat fades instead of narrowing, or it would break into dots
  float w = max(w0 * thin, 2.0 * EDGE);
  float solid = smoothstep(0.0, 1.0, w0 * thin / w);
  float opened = smoothstep(0.0, 0.08, progress);

  vec4 c = getToColor(uv);
  vec4 slat = vec4(0.0);
  for (int k = 0; k < 2; k++) {
    float s = k == 0 ? -1.0 : 1.0;
    float across = dot(p, vec2(cs, -s * sn));
    float id = floor(across / gap + 0.5);
    float n = across - id * gap;
    float along = dot(p - vec2(id * gap / cs, 0.0), vec2(s * sn, cs));
    vec2 src = vec2(id * w0 / cs0, 0.0) + along * vec2(s * sn0, cs0) + n * vec2(cs0, -s * sn0);
    slat = getFromColor(1.0 - abs(1.0 - mod(src / asp + 0.5, 2.0)));

    float d = abs(n) - 0.5 * w;
    float light = (k == 0 ? 0.62 : 1.0) * (1.0 + 0.25 * n / w0);
    float rim = 1.0 - smoothstep(0.0, 3.0 * EDGE, abs(d + 1.5 * EDGE));
    slat.rgb *= mix(1.0, light, opened);
    slat.rgb += 0.22 * slat.a * rim * smoothstep(0.0, 0.3, progress);

    // the offset shadow of the next slat reaches past the middle of a narrow gap
    float reach = min(abs(n + 0.012), abs(n + 0.012 - gap));
    float shadow = 1.0 - smoothstep(-0.01, 0.03, reach - 0.5 * w);
    c.rgb *= 1.0 - 0.4 * slat.a * shadow * opened * smoothstep(0.0, 0.4, thin);
    c = mix(c, slat, mix(1.0, solid * (1.0 - smoothstep(-EDGE, EDGE, d)), opened));
  }

  // nearest crossing: the lattice points whose coordinates have an even sum
  vec2 cell = 0.5 * gap / vec2(cs, sn);
  vec2 g = p / cell;
  vec2 q = floor(g + 0.5);
  if (mod(q.x + q.y, 2.0) > 0.5) {
    vec2 f = g - q;
    q += abs(f.x) > abs(f.y) ? vec2(sign(f.x), 0.0) : vec2(0.0, sign(f.y));
  }
  float r = 0.16 * w0 * thin * smoothstep(0.03, 0.2, progress);
  float pin = 1.0 - smoothstep(-2.0 * EDGE, 0.0, length(p - q * cell) - r);
  return mix(c, vec4(pinColor.rgb, 1.0), pin * pinColor.a * slat.a);
}
