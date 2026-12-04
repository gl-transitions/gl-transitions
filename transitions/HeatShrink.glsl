// Author: gre
// License: MIT
// Description: The outgoing image is a plastic film stretched over the incoming one and heated in spots: each spot shimmers and puckers into radial wrinkles, then melts open, and the hole grows with a wobbly outline while the film shrinks back into a thick glossy rolled bead holding the squeezed picture, until the holes merge and the last scraps shrink away at the corners
// Tags: plastic, heat, melt, film, organic

// @range(0, 1) Thickness of the glossy bead the film rolls into
uniform float bead; // = 0.6
// @range(0, 1) Depth of the radial wrinkles around the heated spots and in the bead
uniform float creases; // = 0.6
// @range(0, 1) Strength of the heat shimmer and of the puckering before each hole opens
uniform float heat; // = 0.6

vec2 mirror(vec2 p) {
  return 1.0 - abs(1.0 - mod(p, 2.0));
}

vec4 transition(vec2 uv) {
  vec2 asp = vec2(ratio, 1.0);
  vec2 q = (uv - 0.5) * asp;
  // enough for the five holes together to cover any frame shape, rim and shadow included
  float reach = 0.36 * length(asp) + 0.12 * min(ratio, 1.0) + 0.07;
  // softness of the union of holes: where two rims meet they merge into one bead
  const float K = 0.012;

  float dmin = 1e5;
  float sw = 0.0, sg = 0.0, sR = 0.0, scr = 0.0, pk = 0.0, hot = 0.0;
  vec2 ssrc = vec2(0.0), sn = vec2(0.0), pull = vec2(0.0);
  for (int i = 0; i < 5; i++) {
    float fi = float(i);
    vec2 cu = vec2(0.5 + 0.34 * cos(fi * 2.4 + 0.7), 0.5 + 0.3 * sin(fi * 2.4 + 0.7));
    if (i == 0) cu = vec2(0.42, 0.56);
    vec2 c = (cu - 0.5) * asp;
    float t0 = 0.03 + fi * 0.1;
    float x = clamp((progress - t0) / (1.0 - t0), 0.0, 1.0);
    vec2 rl = q - c;
    float r = length(rl);
    vec2 n = rl / max(r, 1e-4);
    float a = atan(rl.y, rl.x + 1e-6);
    float wob = 0.1 * sin(3.0 * a + fi * 1.7) + 0.06 * sin(5.0 * a + fi * 4.1) + 0.03 * sin(11.0 * a + fi);
    float R = reach * x * (0.3 + 0.7 * x) * (1.0 + wob);
    float g = smoothstep(0.0, 0.025, R);
    // a hole that has not opened yet stays far away so the soft union never opens it early
    float d = r - R + 0.06 * (1.0 - g);
    float w = 0.03 + 0.25 * R;
    float u = clamp((r - R) / w, 0.0, 1.0);
    float r0 = mix(r, u * u * (3.0 - 2.0 * u) * (R + w), g * step(r - R, w));
    // before it opens, the heated spot contracts: the picture is drawn in and folds radially
    float pre = smoothstep(t0 - 0.12, t0, progress) * (1.0 - smoothstep(t0, t0 + 0.2, progress)) * smoothstep(0.0, 0.05, progress);
    float fall = exp(-r * r / 0.012) * pre * heat * (1.0 - g);
    float fold = sin(a * 7.0 + 1.5 * sin(a * 3.0 + fi) + 8.0 * r);
    pull += rl * fall * (0.35 + 0.08 * fold);
    float cr = sin(a * 46.0 + 3.0 * sin(a * 7.0)) * exp(-max(d, 0.0) / (0.5 * w)) * g;
    pk += fold * fall * smoothstep(0.01, 0.08, r);
    hot += fall;

    float wt = exp(-(d - min(dmin, d)) / K);
    float sc = exp(-(max(dmin, d) - min(dmin, d)) / K);
    // running softmin: rescale the previous sums when a closer hole is found
    if (d < dmin) {
      sw *= sc; sg *= sc; sR *= sc; scr *= sc; ssrc *= sc; sn *= sc;
      dmin = d;
    }
    sw += wt; sg += wt * g; sR += wt * R; scr += wt * cr;
    ssrc += wt * (c + n * r0); sn += wt * n;
  }
  float ds = dmin - K * log(sw);
  float g = sg / sw;
  float R = sR / sw;
  float cr = scr / sw * creases;
  vec2 grad = sn / sw;

  float w = 0.03 + 0.25 * R;
  float u = clamp(ds / w, 0.0, 1.0);
  vec2 src = ssrc / sw + pull + vec2(sin(q.y * 70.0 - progress * 24.0), sin(q.x * 55.0 + progress * 19.0)) * 0.006 * hot;
  vec4 film = getFromColor(mirror(src / asp + 0.5));

  float bwid = (0.008 + 0.045 * min(R, 0.5)) * bead * g + 1e-4;
  float e = (ds - bwid) / bwid;
  float bh = exp(-e * e) * smoothstep(0.0, 0.1, bead);
  vec2 L = normalize(vec2(-0.6, 0.8));
  float slope = -2.0 * e * bh * dot(grad, L);
  float lit = slope * 0.25 * g + cr * 0.1 * (0.4 + bh) + pk * creases * 0.15;
  float spec = pow(max(0.0, slope), 4.0) * 0.7 * g;
  vec3 col = film.rgb * (1.0 - 0.25 * bh * g * (1.0 - max(slope, 0.0))) + lit + spec;
  col = mix(col, col * vec3(1.03, 0.98, 0.92), 0.2 * (1.0 - u) * g);

  vec4 to = getToColor(uv);
  float sd = min(ds, 0.0) / (bwid * 1.5 + 0.004);
  // the rim lit from the upper left casts its shadow on the far side of the hole
  to.rgb *= 1.0 - 0.35 * exp(-sd * sd) * g * (0.2 + 0.8 * clamp(dot(grad, L) + 0.3, 0.0, 1.0));
  float inside = 1.0 - smoothstep(-0.0015, 0.0015, ds);
  return mix(vec4(clamp(col, 0.0, 1.0), film.a), to, inside);
}
