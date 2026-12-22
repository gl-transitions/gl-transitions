// Author: gre
// License: MIT
// Description: Wide sheets of colored lighting gel glide across at different angles while slowly turning, each leading edge swaps the two images and each sheet tints what it lies on, until the last one has crossed and the colors drain out of the incoming image
// Tags: color, light, overlap, geometric, xor
// Preview: 0.4

// @range(0, 1) Density of the gels
uniform float density; // = 0.85
// @range(0.1, 1) Width of the sheets, relative to the height of a 16:9 frame (other ratios scale it)
uniform float width; // = 0.5
// @color Color of the first sheet (the alpha of a sheet scales its tint and shadow)
uniform vec4 color1; // = vec4(1.0, 0.25, 0.5, 1.0)
// @color Color of the second sheet
uniform vec4 color2; // = vec4(0.2, 0.8, 1.0, 1.0)
// @color Color of the third sheet
uniform vec4 color3; // = vec4(1.0, 0.85, 0.2, 1.0)
// @color Color of the fourth sheet
uniform vec4 color4; // = vec4(0.55, 0.45, 1.0, 1.0)
// @color Color of the fifth sheet
uniform vec4 color5; // = vec4(1.0, 0.55, 0.25, 1.0)

// must stay odd so the swaps end on the incoming image
const int SHEETS = 5;
// about one pixel on a 400x225 thumbnail
const float SOFT = 0.0035;

vec4 gel(int i) {
  return i == 0 ? color1 : i == 1 ? color2 : i == 2 ? color3 : i == 3 ? color4 : color5;
}

vec4 transition(vec2 uv) {
  vec2 p = (uv - 0.5) * vec2(ratio, 1.0);
  float drain = 1.0 - smoothstep(0.75, 1.0, progress);
  float swap = 0.0;
  vec3 tint = vec3(1.0);
  float shade = 0.0;
  for (int i = 0; i < SHEETS; i++) {
    float k = float(i);
    float t = clamp((progress - 0.09 * k) / 0.64, 0.0, 1.0);
    float e = mix(t, t * t * (3.0 - 2.0 * t), 0.6);
    float angle = 2.4 * k + 0.5 + 0.55 * (1.0 - e);
    vec2 n = vec2(cos(angle), sin(angle));
    float span = abs(n.x) * ratio + abs(n.y);
    // a sheet covers the same share of its path at every ratio, or they pile up dark in portrait
    float sheet = width * span / (abs(n.x) * 16.0 / 9.0 + abs(n.y));
    // the margin keeps the edge off the corners at both ends
    float reach = 0.5 * span + 0.02;
    float d = dot(p, n) - mix(-reach, reach, e);
    float covered = 1.0 - smoothstep(-SOFT, SOFT, d);
    swap = mix(swap, 1.0 - swap, covered);
    vec4 color = gel(i);
    float strength = color.a * drain * smoothstep(0.0, 0.12, t);
    // the trailing edge takes the color away but does not swap back
    float band = covered * smoothstep(-SOFT, SOFT, d + sheet);
    tint *= mix(vec3(1.0), color.rgb, band * density * strength);
    shade += (1.0 - covered) * exp(-max(d, 0.0) * 40.0) * strength;
  }
  vec4 c = mix(getFromColor(uv), getToColor(uv), swap);
  float cut = 1.0 - min(tint.r, min(tint.g, tint.b));
  // multiplied gels darken the image: give back some light
  c.rgb = c.rgb * tint * (1.0 + 0.7 * cut) + 0.16 * tint * cut;
  c.rgb *= 1.0 - 0.18 * min(shade, 1.0);
  return vec4(min(c.rgb, 1.0), c.a);
}
