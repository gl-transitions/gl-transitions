// Author: gre
// License: MIT
// Description: A continuous space-filling Hilbert curve snakes across the frame as a glowing ribbon of the incoming image, then thickens evenly until adjacent turns fuse seamlessly into the full incoming picture
// Tags: geometry, fractal, curve, hilbert, wipe
// Preview: 0.42

// @range(0.1, 0.4, 0.02) Initial half-width of the tracing Hilbert ribbon
uniform float ribbonWidth; // = 0.24
// @color Glow color along the advancing ribbon edges
uniform vec4 glowColor; // = vec4(0.35, 0.85, 1.0, 1.0)

// Order-4 (16x16) iterative Hilbert curve index without bitwise operations
float hilbertIndex(vec2 cell) {
  float x = clamp(floor(cell.x), 0.0, 15.0);
  float y = clamp(floor(cell.y), 0.0, 15.0);
  float d = 0.0;
  float s = 8.0;

  for (int i = 0; i < 4; i++) {
    float rx = step(s, x);
    float ry = step(s, y);
    float q = rx * (3.0 - ry) + (1.0 - rx) * ry;
    d += s * s * q;

    x -= rx * s;
    y -= ry * s;

    if (ry < 0.5) {
      if (rx > 0.5) {
        x = (s - 1.0) - x;
        y = (s - 1.0) - y;
      }
      float tmp = x;
      x = y;
      y = tmp;
    }
    s *= 0.5;
  }
  return d;
}

float distToSegment(vec2 p, vec2 a, vec2 b) {
  vec2 pa = p - a;
  vec2 ba = b - a;
  float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
  return length(pa - ba * h);
}

vec4 transition(vec2 uv) {
  vec2 gridPos = uv * 16.0;
  vec2 cell = floor(clamp(gridPos, 0.0, 15.999));
  vec2 local = fract(gridPos) - 0.5;

  float d0 = hilbertIndex(cell);
  float dist = length(local);

  if (cell.x < 15.0 && abs(hilbertIndex(cell + vec2(1.0, 0.0)) - d0) < 1.5) {
    dist = min(dist, distToSegment(local, vec2(0.0), vec2(0.5, 0.0)));
  }
  if (cell.x > 0.0 && abs(hilbertIndex(cell + vec2(-1.0, 0.0)) - d0) < 1.5) {
    dist = min(dist, distToSegment(local, vec2(0.0), vec2(-0.5, 0.0)));
  }
  if (cell.y < 15.0 && abs(hilbertIndex(cell + vec2(0.0, 1.0)) - d0) < 1.5) {
    dist = min(dist, distToSegment(local, vec2(0.0), vec2(0.0, 0.5)));
  }
  if (cell.y > 0.0 && abs(hilbertIndex(cell + vec2(0.0, -1.0)) - d0) < 1.5) {
    dist = min(dist, distToSegment(local, vec2(0.0), vec2(0.0, -0.5)));
  }

  float tCell = d0 / 255.0;
  float localP = smoothstep(tCell * 0.55, tCell * 0.55 + 0.45, progress);

  // Ribbon traces at ribbonWidth then swells past sqrt(0.5) so adjacent turns fuse seamlessly
  float aa = 0.04;
  float baseW = clamp(ribbonWidth, 0.1, 0.4);
  float halfW = -aa * 1.5
    + smoothstep(0.0, 0.38, localP) * (baseW + aa * 1.5)
    + smoothstep(0.32, 1.0, localP) * (0.82 - baseW);

  float ribbonMask = smoothstep(halfW + aa, halfW - aa, dist);

  vec4 fromCol = getFromColor(uv);
  vec4 toCol = getToColor(uv);
  vec4 baseCol = mix(fromCol, toCol, ribbonMask);

  float edgeGlow = smoothstep(aa * 3.0, 0.0, abs(dist - halfW)) * 4.0 * localP * (1.0 - localP);
  vec3 finalRgb = baseCol.rgb + glowColor.rgb * glowColor.a * edgeGlow * 0.85 * baseCol.a;

  return vec4(finalRgb, baseCol.a);
}
