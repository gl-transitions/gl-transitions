// Author: gre
// License: MIT
// Description: Glowing nerve cells appear over the outgoing picture and push out wavy dendrites that reach for each other until they join into a network; impulses race along them while the membranes clear and swell into the incoming picture
// Tags: biology, neuron, network, glow, growth
// Preview: 0.4

// @range(1.5, 6.0) Nerve cells over the height of the frame
uniform float density; // = 3.0
// @range(0.0, 1.0) Brightness of the impulses and membranes
uniform float glow; // = 0.8
// @color Color of the nerve cells (its alpha is their strength)
uniform vec4 cellColor; // = vec4(0.2, 0.85, 0.95, 1.0)
// @color Color of the impulses (its alpha is their strength)
uniform vec4 pulseColor; // = vec4(1.0, 0.72, 0.3, 1.0)

vec2 cellHash(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
  // small, so that rounding does not reshape the cells from one GPU to another
  p3 += dot(p3, p3.yzx + 3.33);
  return fract((p3.xx + p3.yz) * p3.zy);
}

vec4 transition(vec2 uv) {
  // the offset keeps the hashed cells positive
  vec2 q = vec2((uv.x - 0.5) * ratio, uv.y - 0.5) * density + 20.0;
  vec2 cell = floor(q);
  float acc = 1e-9;
  float nucleus = 9.0;
  float core = 9.0;
  float pulse = 99.0;
  for (int j = -1; j <= 1; j++) {
    for (int i = -1; i <= 1; i++) {
      vec2 g = cell + vec2(float(i), float(j));
      vec2 h = cellHash(g + vec2(5.0, 0.0));
      vec2 d = q - g - 0.5 - 0.44 * (h - 0.5);
      float l = length(d);
      nucleus = min(nucleus, l);
      float a = atan(d.y, d.x) + h.x * 6.28318;
      a += 0.45 * sin(a + h.y * 9.0) + 0.22 * sin(l * 9.0 + h.y * 20.0) * l;
      float reach = (0.6 + 0.16 * sin(a * 3.0 + h.y * 30.0)) * smoothstep(0.0, 0.38, progress - 0.06 * h.y);
      // |sin| folds the seven dendrites onto one
      float side = l * abs(sin(a * 3.5)) / 3.5;
      float over = max(l - reach, 0.0);
      // the last term fades a cell out before it leaves the 3x3 search
      float arm = sqrt(side * side + over * over) + 1.5 * max(l - 0.9, 0.0);
      acc += exp(-15.0 * (arm - 0.16 * exp(-l * 7.0)));
      core = min(core, arm);
      // starts behind the nucleus so that an impulse does not pop in
      float along = l + 0.2 - 1.15 * fract(h.x * 5.0 + progress * 2.2);
      pulse = min(pulse, along * along * 90.0 + arm * arm * 1800.0);
    }
  }
  float field = -log(acc) / 15.0;

  float aa = 0.005 * density;
  float early = 1.0 - min(progress / 0.2, 1.0);
  float late = max(progress - 0.8, 0.0) / 0.2;
  // starts just below the deepest value of the field, at the nuclei
  float level = mix(-0.04, -0.17 - aa, early * early * early) + 0.05 * progress + 0.26 * pow(progress, 2.2)
    + 0.44 * smoothstep(0.88, 1.0, progress);
  float edge = field - level;
  float inside = 1.0 - smoothstep(-aa, aa, edge);
  float env = smoothstep(0.0, 0.03, progress) * (1.0 - late * late);
  vec4 col = mix(getFromColor(uv), getToColor(uv), inside);

  float strength = env * cellColor.a;
  // thin young cells are opaque, they clear as they fatten
  float body = 0.75 * strength * inside * (1.0 - smoothstep(0.1, 0.5, progress));
  vec3 flesh = cellColor.rgb * (0.55 + 0.6 * (1.0 - smoothstep(-0.12, 0.0, edge)));
  col = mix(col, vec4(flesh, 1.0), body);
  col.rgb *= 1.0 - 0.45 * strength * (1.0 - inside) * exp(-max(edge, 0.0) * 9.0);

  float membrane = strength * glow * (0.55 * exp(-abs(edge) * 38.0) + 0.14 * exp(-abs(edge) * 9.0));
  float impulse = env * pulseColor.a * glow * inside * (1.2 * exp(-pulse) + 0.18 * exp(-core * 45.0));
  // on bright pictures, dim what is under the light and scale rather than clip, so the glow keeps its hue
  col.rgb *= 1.0 - 0.6 * min(membrane + impulse, 1.0) * col.rgb * col.rgb;
  col.rgb += cellColor.rgb * membrane + pulseColor.rgb * impulse;
  col.rgb /= max(1.0, max(col.r, max(col.g, col.b)));

  float spot = 0.85 * env * pulseColor.a * inside * (1.0 - smoothstep(0.0525 - aa * 0.6, 0.0525 + aa * 0.6, nucleus));
  return mix(col, vec4(pulseColor.rgb, 1.0), spot);
}
