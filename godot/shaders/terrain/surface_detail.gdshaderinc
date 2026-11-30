float detailSurface(vec2 p) {
#ifdef TERRAIN_WATER
  return max(proceduralHeight(p), water(p));
#else
  return proceduralHeight(p);
#endif
}

// Recover the sub-texel position of steep faces around a mapped ray hit.
float refineSurfaceHit(vec3 eye, vec3 ray, float distance) {
  vec2 uv = fieldUV(eye.xz + ray.xz * distance);
  vec2 cell = fieldPosition(uv + 1.0 / vec2(textureSize(height_field, 0))) - fieldPosition(uv);
  float radius = min(0.4 * UNIT, 2.0 * length(cell));
  float first = max(0.0, distance - radius);
  float last = distance + radius;
  vec3 front = eye + ray * first;
  vec3 back = eye + ray * last;
  if (front.y <= detailSurface(front.xz) || back.y > detailSurface(back.xz)) return distance;
  for (int i = 0; i < 7; i++) {
    float mid = (first + last) * 0.5;
    vec3 p = eye + ray * mid;
    if (p.y > detailSurface(p.xz)) first = mid;
    else last = mid;
  }
  return (first + last) * 0.5;
}

vec3 detailedNormal(vec2 q, float e) {
  vec2 dx = vec2(e, 0.);
  float hx = proceduralHeight(q + dx) - proceduralHeight(q - dx);
  float hz = proceduralHeight(q + dx.yx) - proceduralHeight(q - dx.yx);
  return normalize(vec3(-hx, 2. * e, -hz));
}

float detailedShadow(vec3 p, vec3 sun, float distance, float normalY) {
  float mapped = terrainShadow(p, sun);
  float detail = (1.0 - smoothstep(15.0 * UNIT, 22.0 * UNIT, distance)) * smoothstep(.015, .10, 1.0 - normalY);
  if (detail <= 0.0) return mapped;
  return mix(mapped, traceShadow(p, sun), detail);
}
