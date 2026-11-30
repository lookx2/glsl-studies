// Concentrate texels around the three camera positions. The outer edges
// extend past FAR in every direction, including when the viewer turns around.
void fieldBounds(out vec2 center, out vec2 scale, out vec2 warp) {
  vec2 min_eye = min(min(EYE.xz, CLOSE.xz), REVERSE.xz);
  vec2 max_eye = max(max(EYE.xz, CLOSE.xz), REVERSE.xz);
  vec2 radius = (max_eye - min_eye) * .5;
  center = (min_eye + max_eye) * .5;
  scale = radius + 2. * UNIT;
  warp = 1. + scale / (radius + FAR * 1.25);
}

vec2 fieldUV(vec2 p) {
  vec2 center, scale, warp;
  fieldBounds(center, scale, warp);
  vec2 d = p - center;
  return .5 + .5 * warp * d / (abs(d) + scale);
}

#ifdef BAKE_TERRAIN
vec2 fieldPosition(vec2 uv) {
  vec2 center, scale, warp;
  fieldBounds(center, scale, warp);
  vec2 d = (uv * 2. - 1.) / warp;
  return center + scale * d / (1. - abs(d));
}
#endif

uniform highp sampler2D height_field : filter_linear, repeat_disable;

float height(vec2 p) {
  return texture(height_field, fieldUV(p)).r;
}

float traceShadow(vec3 p, vec3 sun) {
  float vis = 1., reach = UNIT * .015;
  for (int i = 0; i < 64; i++) {
    vec3 a = p + reach * sun;
    float gap = a.y - height(a.xz);
    vis = min(vis, sat(.5 + gap / (UNIT * .003 + reach * .055)));
    if (vis < .001)
      break;
    reach += clamp(gap * .57, reach * .095 + UNIT * .004, reach * .25 + UNIT * .032);
  }
  return vis;
}

float terrainShadow(vec3 p, vec3 sun) {
  if (uLight == 0)
    return texture(height_field, fieldUV(p.xz)).g;
  return traceShadow(p, sun);
}

const int TERRAIN_STEPS = 96;
const int REFERENCE_STEPS = 160;

// Increase the minimum stride with distance so grazing rays reach the horizon
// within the budget. Each study refines the first surface crossing by bisection.
float terrainStride(float t, float gap, vec3 ray) {
  float stride = uReference ? UNIT * .015 + t * .047 : UNIT * .02 + t * .075;
  float slope = .2 + max(0., -ray.y) + .6 * SLOPE * length(ray.xz);
  return max(stride, min(gap / slope, FAR * .08));
}
