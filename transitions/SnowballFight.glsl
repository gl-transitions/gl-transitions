// Author: gre
// License: MIT
// Description: Snowballs are thrown at the outgoing picture from behind the viewer: each one shrinks onto its target, bursts into a ragged white pack with a puff of powder, clings and creeps for a moment, then drops off and crumbles away, leaving the incoming picture underneath, darker and wet where the snow was until it dries
// Tags: snow, winter, throw, impact, splat, play

// @range(2.0, 6.0) Rows of snowballs across the short side of the frame
uniform float rows; // = 3.5
// @range(0.0, 1.0) How dark and glossy the wet marks left by the snow are
uniform float wetness; // = 0.5
// @color Color of the snow
uniform vec4 snowColor; // = vec4(0.96, 0.97, 1.0, 1.0)

const float FLIGHT = 0.07;
const float STICK = 0.07;
const float FALL = 0.08;
const float DRY = 0.07;
// hex row spacing: with the jitter below, every point lies within 0.68 of some target
const float ROW = 0.866;

vec4 sfHash4(vec2 p) {
  vec4 q = fract(p.xyxy * vec4(0.1031, 0.103, 0.0973, 0.1099));
  // a small offset keeps the products small, so the hash rounds the same in every target
  q += dot(q, q.wzxy + 3.33);
  return fract((q.xxyz + q.yzzw) * q.zywx);
}

float sfHash(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * 0.1031);
  p3 += dot(p3, p3.yzx + 3.33);
  return fract((p3.x + p3.y) * p3.z);
}

float sfNoise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = p - i;
  f = f * f * (3.0 - 2.0 * f);
  return mix(
    mix(sfHash(i), sfHash(i + vec2(1.0, 0.0)), f.x),
    mix(sfHash(i + vec2(0.0, 1.0)), sfHash(i + vec2(1.0, 1.0)), f.x),
    f.y);
}

// periodic over n cells so the outline has no seam where atan wraps around
float sfRing(float t, float n, float seed) {
  float x = t * n;
  float i = floor(x);
  float f = x - i;
  f = f * f * (3.0 - 2.0 * f);
  return mix(sfHash(vec2(mod(i, n), seed)), sfHash(vec2(mod(i + 1.0, n), seed)), f);
}

// never below 0.72 so the splats tile the frame whatever the jitter
float sfRadius(vec2 d, vec2 seed) {
  float t = atan(d.y, d.x + 1e-5) / 6.28318531 + 0.5;
  float spike = sfRing(t, 19.0, seed.y);
  return 0.72 + 0.1 * sfRing(t, 5.0, seed.x) + 0.32 * spike * spike * spike;
}

// straight-alpha over, so translucent snow on transparent pixels keeps its color
vec4 sfOver(vec4 under, vec3 rgb, float a) {
  float alpha = a + under.a * (1.0 - a);
  return vec4((rgb * a + under.rgb * under.a * (1.0 - a)) / max(alpha, 1e-4), alpha);
}

vec4 transition(vec2 uv) {
  float scale = rows / ROW;
  float px = scale / 1080.0 * 1.5;
  vec2 q = vec2(uv.x * ratio, uv.y) * scale / min(ratio, 1.0);
  float row = floor(q.y / ROW);

  float reveal = 0.0;
  float wet = 0.0;
  float snow = 0.0;
  float shade = 1.0;
  float shadow = 0.0;
  float puff = 0.0;

  for (int j = -1; j <= 2; j++) {
    float r = row + float(j);
    float off = 0.5 * mod(r, 2.0);
    float col = floor(q.x - off);
    for (int i = -1; i <= 1; i++) {
      vec2 c = vec2(col + float(i), r);
      vec4 h = sfHash4(c + 17.0);
      float s = progress - (0.075 + 0.7 * h.x);
      if (s < -FLIGHT || (reveal >= 1.0 && s > STICK + FALL + DRY)) continue;
      vec2 center = vec2(c.x + off + 0.5, (r + 0.5) * ROW) + (h.yz - 0.5) * vec2(0.16, 0.12);
      vec2 d = q - center;
      // integer seeds: scaling the hash up would amplify its rounding
      vec2 seed = mod(vec2(dot(c, vec2(7.0, 23.0)), dot(c, vec2(19.0, 5.0))), 97.0);

      if (s < 0.0) {
        // thrown from behind the viewer: the ball rises from below and shrinks as it nears the picture
        float f = 1.0 - s / -FLIGHT;
        float e = 1.0 - (1.0 - f) * (1.0 - f);
        float br = 0.3 * (1.0 + 0.9 * (1.0 - e));
        vec2 bd = (d - vec2((h.w - 0.5) * 0.8, -1.1) * (1.0 - e)) / br;
        float bl = length(bd);
        // out of focus while close to the viewer
        float ball = smoothstep(0.0, 0.15, f) * (1.0 - smoothstep(1.0 - mix(0.6, px / br, e), 1.0, bl));
        shadow = max(shadow, e * e * (1.0 - smoothstep(0.3, 1.0, length(d - vec2(0.08, -0.1)) / (br * (1.0 + 0.6 * (1.0 - e))))));
        if (ball > snow) {
          snow = ball;
          vec3 n = vec3(bd, sqrt(max(1.0 - bl * bl, 0.0)));
          shade = 0.72 + 0.28 * max(dot(n, vec3(-0.45, 0.55, 0.7)), 0.0) + 0.06 * sfNoise(bd * 4.0 + seed);
        }
        continue;
      }

      float fs = max(s - STICK, 0.0);
      float creep = 0.12 * smoothstep(0.0, STICK, s);
      float drop = creep + 60.0 * fs * fs;
      float l = length(d);
      if (l > 1.15 + (s < STICK + FALL ? 0.12 + drop : 0.0)) continue;

      float grow = mix(0.4, 1.0, sqrt(min(s / 0.025, 1.0)));
      float rad = sfRadius(d, seed) * grow;
      reveal = max(reveal, 1.0 - smoothstep(-2.0 * px, 0.0, l - rad));
      wet = max(wet, (1.0 - smoothstep(-0.04, 0.03, l - rad)) * (1.0 - smoothstep(STICK + FALL * 0.5, STICK + FALL + DRY, s)));

      if (s < 0.12) {
        float ring = s / 0.12;
        float halo = l / (1.0 + 0.35 * sqrt(ring)) - rad;
        // fades out before the edge of the 4x3 search so no puff is ever cut straight
        float cloud = (1.0 - ring) * (1.0 - smoothstep(-0.3, 0.05, halo)) * (1.0 - smoothstep(1.0, 1.22, l));
        if (cloud > puff) puff = max(puff, cloud * smoothstep(0.3, 0.85, sfNoise(q * 16.0 + seed)));
      }

      if (s > STICK + FALL) continue;
      vec2 pd = d + vec2(0.0, drop);
      float pack = length(pd) - sfRadius(pd, seed) * grow;
      if (pack < 0.11) {
        float grain = 0.7 * sfNoise(pd * 5.0 + seed) + 0.3 * sfNoise(pd * 14.0 + seed.yx);
        // the loose rim of the burst sloughs off at once, leaving the packed core to cling
        pack += 0.26 * smoothstep(0.015, 0.06, s) * (0.3 + 1.4 * grain);
        shadow = max(shadow, (1.0 - fs / FALL) * (1.0 - smoothstep(-0.04, 0.08, pack - 0.03)));
        float a = (1.0 - smoothstep(-px, px, pack)) * smoothstep(fs / FALL * 1.1 - 0.03, fs / FALL * 1.1, grain);
        if (a > snow) {
          snow = a;
          vec2 dir = pd / max(length(pd), 1e-4);
          float rim = 1.0 - smoothstep(0.0, 0.25, -pack);
          shade = 0.94 + 0.06 * grain - rim * (0.1 + 0.1 * dot(dir, vec2(0.7, -0.7)));
        }
      }
    }
  }

  vec4 base = mix(getFromColor(uv), getToColor(uv), reveal);
  float w = wetness * wet * reveal;
  base.rgb = mix(base.rgb, base.rgb * base.rgb * 1.1, 0.3 * w) * (1.0 - 0.16 * w);
  base.rgb *= 1.0 - 0.3 * shadow * (1.0 - snow);
  base = sfOver(base, snowColor.rgb, 0.5 * puff * (1.0 - snow) * snowColor.a);
  return sfOver(base, snowColor.rgb * shade, snow * snowColor.a);
}
