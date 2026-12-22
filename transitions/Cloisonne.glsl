// Author: gre
// License: MIT
// Description: Gold wires net the outgoing picture into cells and curl inwards into scrolls, while the incoming picture wells up between their turns as glossy domed enamel
// Tags: gold, metal, cells, spiral, ornament
// Preview: 0.4

// @range(2, 7) Number of cells across the shorter side
uniform float scrolls; // = 3.6
// @range(2, 6) Number of turns of each scroll
uniform float turns; // = 4.5
// @range(0.5, 1.5) Thickness of the wires
uniform float wireWidth; // = 1.0
// @range(0, 1) Shine and relief of the fresh enamel
uniform float gloss; // = 1.0
// @color Color of the wires
uniform vec4 wireColor; // = vec4(1.0, 0.76, 0.30, 1.0)

float hash(vec2 p) {
  vec3 q = fract(vec3(p.xyx) * 0.1031);
  q += dot(q, q.yzx + 33.33);
  return fract((q.x + q.y) * q.z);
}

vec3 hash3(vec2 p) {
  vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
  q += dot(q, q.yxz + 33.33);
  return fract((q.xxy + q.yzz) * q.zyx);
}

float inward(float turn) {
  return 0.545 * (1.0 - clamp(turn / (turns * 0.7), 0.0, 1.0));
}

vec4 transition(vec2 uv) {
  vec2 g = uv * vec2(ratio, 1.0) / min(ratio, 1.0) * scrolls;
  vec2 cell = floor(g);
  float near = 9.0;
  float second = 9.0;
  vec2 d = vec2(0.0);
  vec2 id = vec2(0.0);
  vec2 id2 = vec2(0.0);
  for (int j = -1; j <= 1; j++) {
    for (int i = -1; i <= 1; i++) {
      vec2 c = cell + vec2(float(i), float(j));
      vec3 rnd = hash3(c + 9.0);
      vec2 e = g - c - 0.5 - 0.62 * (rnd.xy - 0.5);
      float l = length(e) - 0.18 * rnd.z;
      if (l < near) {
        second = near;
        id2 = id;
        near = l;
        d = e;
        id = c;
      } else if (l < second) {
        second = l;
        id2 = c;
      }
    }
  }

  float r = length(d);
  float border = (second - near) * 0.5;
  float hand = hash(id + 11.0) < 0.5 ? -1.0 : 1.0;
  float angle = fract(hand * atan(d.y, d.x) / 6.2831853 + hash(id + 2.0));
  float pitch = 0.75 / turns;
  float u = r / pitch - angle;
  float turn = floor(u);
  float lane = u - turn;

  // Each turn is laid from the border of the cell in towards the eye of the scroll.
  float laid = progress - 0.11 - 0.05 * hash(id + 19.0);
  float laneAge = laid - inward(turn + angle);
  float wire = floor(u + 0.5) + angle;

  // About one pixel of a thumbnail, in cell units.
  float aa = 0.0025 * scrolls;
  float scrollW = 0.022 * wireWidth;
  float netW = 0.031 * wireWidth;
  float dist = min(lane, 1.0 - lane) * pitch;
  // A wire goes with the enamel on its inner side, the last of the two to be poured.
  float scroll = smoothstep(0.0, 0.012, laid - inward(wire)) * (1.0 - smoothstep(0.22, 0.293, laid - inward(wire - 1.0)));
  scroll *= 1.0 - smoothstep(scrollW - aa, scrollW + aa, dist);
  // Two neighbors share the same edge: each edge grows from its middle to its ends.
  float netAge = progress - 0.01 - 0.04 * hash(id + id2 + 31.0) - 0.13 * max(near - 0.2, 0.0);
  float net = smoothstep(0.0, 0.03, netAge) * (1.0 - smoothstep(0.42, 0.80, progress));
  net *= 1.0 - smoothstep(netW - aa, netW + aa, border);

  float fill = smoothstep(0.0, 0.10, laneAge - 0.02);
  float dome = (lane - 0.5) * 2.0;
  float level = max(abs(dome), 1.0 - border / 0.12);
  float soft = 3.0 * aa / pitch;
  float front = 1.0 - (1.0 + soft) * fill;
  float wet = smoothstep(front, front + soft, level);
  float shine = gloss * (1.0 - smoothstep(0.12, 0.29, laneAge));

  vec4 b = getToColor(uv);
  float luma = dot(b.rgb, vec3(0.299, 0.587, 0.114));
  vec3 enamel = b.rgb + 0.5 * shine * (b.rgb - luma);
  enamel *= 1.0 - 0.35 * shine * dome * dome;
  enamel += b.a * shine * 0.35 * (1.0 - smoothstep(0.0, 0.35, abs(dome - 0.35))) * (0.5 + 0.5 * sin(angle * 12.566371 + 1.0));
  vec4 col = mix(getFromColor(uv), vec4(clamp(enamel, 0.0, 1.0), b.a), wet);

  float across = min(1.0, scroll > net ? dist / (scrollW + aa) : border / (netW + aa));
  vec3 metal = wireColor.rgb * (0.55 + 0.75 * sqrt(1.0 - across * across)) + 0.35 * pow(1.0 - across, 3.0);
  metal *= 0.8 + 0.35 * sin(angle * 12.566371 + r * 9.0);
  return mix(col, vec4(clamp(metal, 0.0, 1.0), 1.0), max(scroll, net) * wireColor.a);
}
