// Author: gre
// License: MIT
// Description: Large triangles tile the frame and in each one the incoming image pushes the outgoing one out toward a corner, neighbors sliding in different directions, until the pieces line up
// Tags: push, slide, triangle, geometric, mosaic
// Preview: 0.45

// @range(0.25, 1.0) Side of the triangles, relative to the frame height
uniform float size; // = 0.62
// @range(0, 90) Rotation of the triangle grid in degrees
uniform float angle; // = 14.0
// @range(0.0, 0.7) Delay between the first corner of the frame and the last
uniform float stagger; // = 0.4
// @range(0.0, 1.0) Darkness of the shadow in front of the pushing image
uniform float shadow; // = 0.5

const float AA = 0.0012;
const float TRIANGLE_HEIGHT = 0.86603;

float eased(float t) {
  t = clamp(t, 0.0, 1.0);
  return t * t * t * (t * (6.0 * t - 15.0) + 10.0);
}

vec2 mirrored(vec2 p) {
  return 1.0 - abs(mod(p, 2.0) - 1.0);
}

vec2 rotated(vec2 p, vec2 cs) {
  return vec2(cs.x * p.x - cs.y * p.y, cs.y * p.x + cs.x * p.y);
}

// xy: cell of the skewed grid, z: 1 for a triangle pointing up, 0 for one pointing down
vec3 triangleAt(vec2 q) {
  vec2 k = vec2(q.x - q.y * 0.57735, q.y * 1.1547);
  vec2 cell = floor(k);
  return vec3(cell, step(k.x - cell.x + k.y - cell.y, 1.0));
}

vec3 barycentric(vec2 q, vec3 tri) {
  vec2 f = vec2(q.x - q.y * 0.57735, q.y * 1.1547) - tri.xy;
  return tri.z > 0.5 ? vec3(f, 1.0 - f.x - f.y) : vec3(1.0 - f, f.x + f.y - 1.0);
}

vec2 towardCorner(float corner, float up) {
  vec2 d = corner < 0.5 ? vec2(0.86603, -0.5) : corner < 1.5 ? vec2(0.0, 1.0) : vec2(-0.86603, -0.5);
  return up > 0.5 ? d : -d;
}

vec4 shard(vec2 uv, vec2 q, vec2 cs) {
  vec3 tri = triangleAt(q);
  vec3 bary = barycentric(q, tri);
  float corner = mod(tri.x + 2.0 * tri.y + tri.z, 3.0);
  float along = corner < 0.5 ? bary.x : corner < 1.5 ? bary.y : bary.z;

  vec2 mid = tri.xy + mix(vec2(0.6667), vec2(0.3333), tri.z);
  mid = rotated(vec2(mid.x + mid.y * 0.5, mid.y * TRIANGLE_HEIGHT) * size, cs);
  float order = clamp(0.5 + dot(mid, vec2(0.8, -0.6)) / (0.8 * ratio + 0.6), 0.0, 1.0);
  float e = eased(progress * (1.0 + stagger) - stagger * order);

  float run = size * TRIANGLE_HEIGHT;
  vec2 move = rotated(towardCorner(corner, tri.z), cs) * run / vec2(ratio, 1.0);
  vec4 from = getFromColor(mirrored(uv - move * e));
  vec4 to = getToColor(mirrored(uv + move * (1.0 - e)));

  float px = AA / run;
  // The seam sticks to the pictures, then gets ahead so the tip of the triangle does not linger.
  float seam = along - e - 0.12 * smoothstep(0.5, 1.0, e) + px;
  float busy = smoothstep(0.0, 0.15, e) * (1.0 - smoothstep(0.85, 1.0, e));
  from.rgb *= 1.0 - shadow * busy * exp(-max(0.0, seam) * run * 16.0);
  vec4 col = mix(from, to, 1.0 - smoothstep(-px, px, seam));
  float rim = min(bary.x, min(bary.y, bary.z)) * run;
  col.rgb *= 1.0 - 0.4 * shadow * busy * exp(-rim * 110.0);
  return col;
}

vec4 transition(vec2 uv) {
  float a = radians(angle);
  vec2 cs = vec2(cos(a), sin(a));
  vec2 q = rotated((uv - 0.5) * vec2(ratio, 1.0), vec2(cs.x, -cs.y)) / size;
  vec3 tri = triangleAt(q);
  vec3 bary = barycentric(q, tri);
  float rim = min(bary.x, min(bary.y, bary.z));
  float side = bary.x <= rim ? 0.0 : bary.y <= rim ? 1.0 : 2.0;
  float dist = rim * TRIANGLE_HEIGHT;
  // Mirrored over its nearest side, the point falls in the neighbor: blending both smooths the cut.
  vec2 beyond = q - towardCorner(side, tri.z) * (2.0 * dist + 1e-4);
  float blend = 0.5 * (1.0 - smoothstep(0.0, AA / size, dist));
  return mix(shard(uv, q, cs), shard(uv, beyond, cs), blend);
}
