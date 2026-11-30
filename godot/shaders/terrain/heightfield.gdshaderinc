// Concentrate texels around the three camera positions. The outer edges
// extend past FAR in every direction, including when the viewer turns around.
void fieldBounds(out vec2 center, out vec2 scale, out vec2 warp) {
  vec2 min_eye = min(min(EYE.xz, CLOSE.xz), REVERSE.xz);
  vec2 max_eye = max(max(EYE.xz, CLOSE.xz), REVERSE.xz);
  vec2 radius = (max_eye - min_eye) * .5;
  center = (min_eye + max_eye) * .5;
  scale = radius + 2. * UNIT;
#ifdef CLOSE_FIELD_SCALE
  // Allocate more texels near the low camera, keeping every camera's far plane inside the map.
  center = CLOSE.xz;
  radius = max(max_eye - center, center - min_eye);
  scale = vec2(CLOSE_FIELD_SCALE);
#endif
  warp = 1. + scale / (radius + FAR * 1.25);
}

vec2 fieldUV(vec2 p) {
  vec2 center, scale, warp;
  fieldBounds(center, scale, warp);
  vec2 d = p - center;
  return .5 + .5 * warp * d / (abs(d) + scale);
}

vec2 fieldPosition(vec2 uv) {
  vec2 center, scale, warp;
  fieldBounds(center, scale, warp);
  vec2 d = (uv * 2. - 1.) / warp;
  return center + scale * d / (1. - abs(d));
}

uniform highp sampler2D height_field : filter_linear, repeat_disable;

float height(vec2 p) {
  return texture(height_field, fieldUV(p)).r;
}

float traceShadow(vec3 p, vec3 sun) {
  float vis = 1., reach = UNIT * .015;
  for (int i = 0; i < 64; i++) {
    vec3 a = p + reach * sun;
#ifdef TERRAIN_DETAIL_SHADOW
    // A ray leaving a steep face starts below the size of a map cell.
    float gap = a.y - (reach < UNIT / 3.0 ? proceduralHeight(a.xz) : height(a.xz));
#else
    float gap = a.y - height(a.xz);
#endif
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
