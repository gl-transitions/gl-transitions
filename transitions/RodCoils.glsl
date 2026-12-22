// Author: gre
// License: MIT
// Description: Three streams of yellow-hot wire cross the frame in opposite directions, dropping loop after loop onto the last like a flattened spring; behind each head the coils cool through orange and red and turn into the incoming image
// Tags: metal, wire, glow, heat, loops, reveal
// Preview: 0.45

// @range(12, 60) Number of loops laid along the short side of the frame
uniform float loops; // = 34.0
// @range(0, 2) How long and how strongly the wire glows (0 leaves only its relief)
uniform float glow; // = 1.0
// @color Color of the glowing wire
uniform vec4 hotColor; // = vec4(1.0, 0.36, 0.06, 1.0)
// @color Light added to the freshest loops
uniform vec4 coreColor; // = vec4(1.0, 0.75, 0.35, 1.0)

const float RADIUS = 0.235;
// half an edge, wide enough to stay smooth on a thumbnail about 220 px high
const float AA = 0.002;

float disc(vec2 p, float r) {
  return clamp((r - length(p)) / (2.0 * AA) + 0.5, 0.0, 1.0);
}

// x: relief, y: hot body, z: hot core, w: opacity of the heat
vec4 shadeWire(float side, float age) {
  // not quite 0 on the rim, or edges meeting in one pixel leave dark specks
  float bulge = sqrt(max(0.06, 1.0 - side * side));
  float glint = max(0.0, 1.0 - abs(side + 0.35) * 2.0);
  float relief = mix(1.0, 0.35 + 0.65 * bulge + 0.35 * glint * glint, 1.0 - smoothstep(0.06, 0.2, age));
  float heat = exp(-age * 9.0) * (1.0 - smoothstep(0.1, 0.2, age));
  float core = smoothstep(0.45, 1.0, heat) * bulge;
  float hot = clamp(glow * 1.5 * heat, 0.0, 1.0);
  return vec4(relief, hot * (0.35 + 0.9 * bulge), hot * core, hot * max(hotColor.a, coreColor.a * core));
}

vec4 transition(vec2 uv) {
  vec2 size = vec2(ratio, 1.0) / min(ratio, 1.0);
  // the streams run along the long side of the frame
  vec2 q = ratio < 1.0 ? (uv * size).yx : uv * size;
  float len = max(size.x, size.y);
  q += 0.01 * vec2(sin(q.y * 6.0 + 1.0), sin(q.x * 7.0) + 0.6 * sin(q.x * 17.0 + 2.0));

  float gap = 1.0 / clamp(loops, 12.0, 60.0);
  float wire = gap * 0.62;
  float rim = RADIUS + wire;
  // the first and last loops lie just outside the frame, wobble included
  float margin = rim + 0.02;
  float speed = (len + 2.0 * margin) / 0.62;

  // the three wires on top at this point, latest first: time laid, place across the wire, coverage
  vec3 w1 = vec3(-1.0, 0.0, 0.0), w2 = w1, w3 = w1;
  float laid = 0.0;
  for (int k = 0; k < 3; k++) {
    float lane = float(k);
    float x = mix(q.x, len - q.x, mod(lane, 2.0)) + margin;
    float dy = q.y - (lane + 0.5) / 3.0;
    float start = 0.09 * mod(lane * 2.0, 3.0);
    float turns = (progress - start) * speed / gap;
    float nearest = min(floor(x / gap + 0.5), floor(turns));
    if (nearest >= 0.0) laid = max(laid, disc(vec2(x - nearest * gap, dy), rim));
    laid = max(laid, disc(vec2(x - turns * gap, dy), rim));

    float ro = rim + AA, ri = rim - 2.0 * wire - AA;
    float outer = sqrt(max(0.0, ro * ro - dy * dy));
    float inner = sqrt(max(0.0, ri * ri - dy * dy));
    // the head glides between the places where it leaves a loop, so the motion has no steps
    float i = turns;
    for (int j = 0; j < 3; j++) {
      if (j > 0) {
        i = min(floor((x + outer) / gap), j == 1 ? floor(turns) : i - 1.0);
        if (abs(i * gap - x) < inner) i = floor((x - inner) / gap);
      }
      float side = (length(vec2(x - i * gap, dy)) - RADIUS) / wire;
      float cover = clamp((1.0 - abs(side)) * wire / (2.0 * AA) + 0.5, 0.0, 1.0);
      if (i < 0.0 || cover <= 0.0) continue;
      vec3 w = vec3(start + i * gap / speed, side, cover);
      if (j == 0) w.x = progress;
      if (w.x > w1.x) { w3 = w2; w2 = w1; w1 = w; }
      else if (w.x > w2.x) { w3 = w2; w2 = w; }
      else if (w.x > w3.x) w3 = w;
    }
  }

  float left = 1.0 - w1.z;
  w2.z *= left;
  w3.z *= left - w2.z;
  // the tiny resting weight avoids a division by 0
  vec4 s = vec4(1e-4, 0.0, 0.0, 0.0)
    + w1.z * shadeWire(w1.y, progress - w1.x)
    + w2.z * shadeWire(w2.y, progress - w2.x)
    + w3.z * shadeWire(w3.y, progress - w3.x);
  s /= 1e-4 + w1.z + w2.z + w3.z;

  vec4 b = getToColor(uv);
  b.rgb *= s.x;
  vec3 light = hotColor.rgb * hotColor.a * s.y + coreColor.rgb * coreColor.a * s.z;
  b = min(b * (1.0 - s.w) + vec4(light, s.w), 1.0);
  return mix(getFromColor(uv), b, laid);
}
