// Author: gre
// License: MIT
// Description: Ivory straps trace a honeycomb over the outgoing picture from the center outward, then every line pivots on the middle of its edge: the hexagons turn into a lattice of stars woven over and under, the incoming picture opens between them, and the stars sharpen into thin spikes and vanish
// Tags: geometry, pattern, star, hexagon, lattice, interlace, ornament
// Preview: 0.5

// @range(1.5, 6) Number of hexagons across the short side of the frame
uniform float cells; // = 3.0
// @range(0.02, 0.09) Width of the straps, relative to a hexagon
uniform float strapWidth; // = 0.05
// @param Point the pattern spreads from: (0, 0) is the bottom left, (1, 1) the top right
uniform vec2 center; // = vec2(0.5, 0.5)
// @color Color of the straps
uniform vec4 strapColor; // = vec4(0.97, 0.9, 0.74, 1.0)
// @color Color of the thin borders of the straps
uniform vec4 outlineColor; // = vec4(0.1, 0.27, 0.36, 1.0)

vec4 over(vec4 dst, vec3 rgb, float a) {
  float alpha = a + dst.a * (1.0 - a);
  return vec4(mix(dst.rgb, rgb, a / max(alpha, 1e-5)), alpha);
}

vec4 strap(vec4 c, float d, float w, float px) {
  float a = abs(d);
  float on = smoothstep(0.0, 0.6 * strapWidth, w);
  c.rgb *= 1.0 - 0.24 * on * (1.0 - smoothstep(w, w * 2.4 + px, a));
  c = over(c, outlineColor.rgb, outlineColor.a * on * (1.0 - smoothstep(-px, px, a - w)));
  float body = on * (1.0 - smoothstep(-px, px, a - max(w - 0.34 * strapWidth, 0.0)));
  return over(c, strapColor.rgb * (1.0 - 0.12 * smoothstep(0.0, w + 1e-4, a)), strapColor.a * body);
}

vec4 transition(vec2 uv) {
  vec2 aspect = vec2(ratio, 1.0) / sqrt(min(ratio, 1.0));
  vec2 p = (uv - center) * aspect;
  float reach = length(max(center, 1.0 - center) * aspect);
  // quicker at both ends, where only a corner of the pattern shows, and calmer on the woven stars
  float pace = progress + 0.05 * sin(6.2831853 * progress);
  float t = clamp(pace * 1.35 - 0.35 * length(p) / reach, 0.0, 1.0);
  float th = t * 1.5707963;
  float turn = 0.35 * (progress - 0.5);
  float zoom = cells * (1.15 - 0.3 * progress);
  vec2 g = mat2(cos(turn), sin(turn), -sin(turn), cos(turn)) * p * zoom;

  const vec2 S = vec2(1.0, 1.7320508);
  vec2 a = mod(g + 0.5 * S, S) - 0.5 * S;
  vec2 b = mod(g, S) - 0.5 * S;
  vec2 h = dot(a, a) < dot(b, b) ? a : b;
  float ang = atan(h.y, h.x + 1e-6);
  ang = mod(ang + 0.5235988, 1.0471976) - 0.5235988;
  vec2 m = length(h) * vec2(cos(ang), abs(sin(ang))) - vec2(0.5, 0.0);
  float own = dot(m, vec2(cos(th), sin(th)));
  float other = dot(m, vec2(cos(th), -sin(th)));

  // about one pixel of a 400 px wide frame, so thumbnails stay smooth
  float px = 0.0023 * zoom;
  // pushes the edge clear of the smoothing at both ends, so no hairline is left at t = 0 or 1
  float clear = 2.0 * px * (smoothstep(0.9, 1.0, t) + smoothstep(0.0, 0.1, t) - 1.0);
  float star = 1.0 - smoothstep(-px, px, own + clear);
  vec4 c = mix(getToColor(uv), getFromColor(uv), star);

  float grow = 1.0 - clamp(t / 0.3, 0.0, 1.0);
  float w = strapWidth * (1.0 - grow * grow) * (1.0 - smoothstep(0.7, 1.0, t));
  // swapping the order across the axis of each edge weaves the straps over and under
  float first = ang > 0.0 ? other : own;
  float second = ang > 0.0 ? own : other;
  return strap(strap(c, first, w, px), second, w, px);
}
