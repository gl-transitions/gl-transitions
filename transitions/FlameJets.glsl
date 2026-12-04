// Author: gre
// License: MIT
// Description: A row of six flame jets along the bottom of the frame fires in a chase from the middle pair outward; each jet roars up as a white-hot column with ragged tongues breaking off its top, and the heat plume widening behind it shimmers open onto the incoming image until the plumes meet
// Tags: fire, flame, pyro, celebration, festival, heat, reveal
// Preview: 0.4

// @range(0.3, 1.2) How high the flame jets shoot, as a fraction of the frame height
uniform float height; // = 0.85
// @range(0.0, 2.0) How much the heat shimmers the picture around the jets
uniform float shimmer; // = 1.0
// @color Color of the flames, which burn white-hot at their core and darker at their tips
uniform vec4 flame; // = vec4(1.0, 0.42, 0.08, 1.0)

const float JETS = 6.0;
const float LIFE = 0.55;

float hash(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * 0.1031);
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.x + p3.y) * p3.z);
}

float noise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = p - i;
  f = f * f * (3.0 - 2.0 * f);
  return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
             mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
  return 0.55 * noise(p) + 0.3 * noise(p * 2.1 + 3.7) + 0.15 * noise(p * 4.3 + 8.1);
}

vec2 mirror(vec2 v) {
  return 1.0 - abs(1.0 - mod(v, 2.0));
}

vec3 fireColor(float k) {
  vec3 tip = flame.rgb * vec3(0.8, 0.35, 0.3);
  vec3 core = mix(flame.rgb, vec3(1.0, 0.97, 0.85), 0.9);
  return mix(mix(tip, flame.rgb, smoothstep(0.1, 0.5, k)), core, smoothstep(0.6, 1.0, k));
}

vec4 transition(vec2 uv) {
  float t = progress;
  float W = ratio;
  vec2 p = vec2(uv.x * W, uv.y);
  float gap = W / JETS;
  // narrow frames keep six jets: thin them so they do not merge into a wall
  float thin = clamp(W / 1.6, 0.45, 1.0);
  float n = fbm(vec2(p.x * 5.0 / thin, p.y * 2.5 - t * 12.0));
  float n2 = fbm(vec2(p.x * 11.0 / thin + 4.0, p.y * 5.0 - t * 22.0));
  float n3 = noise(vec2(p.x * 24.0 / thin, p.y * 12.0 - t * 40.0));
  float edge = fbm(p * 7.0 - vec2(0.0, t * 1.5)) - 0.5;

  float fire = 0.0;
  float reveal = 0.0;
  float rim = 0.0;
  float glow = 0.0;
  for (float i = 0.0; i < JETS; i += 1.0) {
    float k = floor(abs(i - 0.5 * (JETS - 1.0)));
    float a = (t - 0.02 - k * 0.2) / LIFE;
    float x0 = gap * (i + 0.5);
    float dxw = p.x - x0;

    // once the gas is cut the column lifts off its nozzle and burns out as it rises
    float top = height * smoothstep(0.0, 0.2, a) + 0.8 * max(a - 0.3, 0.0);
    float bot = 3.0 * max(a - 0.5, 0.0) * max(a - 0.5, 0.0) - 0.02;
    float along = clamp((p.y - bot) / max(top - bot, 1e-3), 0.0, 1.0);
    float wdt = thin * (0.02 + 0.13 * sqrt(along) + 0.05 * smoothstep(0.3, 0.9, a) * along);
    float dx = max(abs(dxw + (n - 0.5) * 0.25 * thin * along) / wdt + (n3 - 0.5) * 0.5, 0.0);
    // noise eats the column more the higher it goes, tearing its top into tongues
    float d = (1.0 - dx * dx) * (1.0 - 0.5 * along) + (n2 - 0.5) * 1.2 * along - 0.25 * along;
    float span = smoothstep(bot - 0.02, bot + 0.08, p.y) * (1.0 - smoothstep(top * 0.85, top * 1.1, p.y + (n - 0.5) * 0.3));
    float on = smoothstep(0.0, 0.05, a);
    // a dying jet frays into tongues rather than fading out as a flat sheet
    float die = smoothstep(0.45, 1.0, a);
    d -= die * die * (1.4 + 0.4 * n2);
    fire = max(fire, smoothstep(0.0, 0.6, d) * span * on * (1.1 - 0.7 * along + 0.3 * (1.0 - dx)) * (1.0 - 0.5 * die));

    // the heat plume rises behind the column and widens as it ages
    float plumeTop = top + 0.3 * smoothstep(0.1, 0.6, a) + 0.6 * max(a - 0.4, 0.0);
    float spread = gap * 3.4 * (0.03 + 0.5 * smoothstep(0.1, 0.9, a)) * (0.55 + 0.9 * uv.y);
    float burnt = 1.0 - smoothstep(0.75, 1.0, abs(dxw) / spread + 1.3 * edge);
    burnt *= 1.0 - smoothstep(plumeTop - 0.15, plumeTop, p.y + 0.4 * edge);
    burnt *= smoothstep(0.03, 0.15, a);
    reveal = max(reveal, burnt);
    rim = max(rim, burnt * (1.0 - burnt) * 4.0 * (1.0 - smoothstep(0.5, 1.1, a)));
    glow += on * (1.0 - die) * exp(-length(vec2(dxw, max(p.y - top * 0.6, 0.0))) * 3.5 / thin);
  }
  float settle = smoothstep(0.88, 1.0, t);
  reveal = max(reveal, settle);
  float live = 1.0 - settle;

  vec2 off = shimmer * live * (0.003 * min(glow, 1.0) + 0.016 * rim) * vec2(n2 - 0.5, n - 0.5) * smoothstep(0.0, 0.08, t);
  vec2 q = mirror(uv + off);
  vec4 base = mix(getFromColor(q), getToColor(q), reveal);
  vec3 c = base.rgb * (1.0 + 0.3 * glow * live * flame.rgb);
  float fa = smoothstep(0.0, 0.6, fire) * live * flame.a * base.a;
  // the flame both covers the picture and lights it, so the core blooms to white
  vec3 fc = fireColor(fire * (0.55 + 0.6 * n3));
  c = c * (1.0 - 0.6 * fa) + fc * fa;
  return vec4(clamp(c, 0.0, 1.0), base.a);
}
