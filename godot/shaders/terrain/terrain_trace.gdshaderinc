// Mip zero encloses 4x4 interpolation cells. Higher mips store maxima,
// so a ray can skip a block only while the entire segment is above it.
uniform highp sampler2D height_bounds : filter_nearest_mipmap, repeat_disable;

float surfaceGap(vec2 uv, float y, vec4 corners) {
  return y - mix(mix(corners.x, corners.y, uv.x), mix(corners.z, corners.w, uv.x), uv.y);
}

// Along a ray, a bilinear patch in world space is quadratic. Check the
// interior minimum as well as the endpoints so a narrow crest can't be skipped.
bool cellHit(ivec2 cell, vec2 uv0, vec2 uv1, float y0, float y1, out float fraction) {
  vec4 h = vec4(texelFetch(height_field, cell, 0).r,
                texelFetch(height_field, cell + ivec2(1, 0), 0).r,
                texelFetch(height_field, cell + ivec2(0, 1), 0).r,
                texelFetch(height_field, cell + ivec2(1, 1), 0).r);
  fraction = 0.;
  float start = surfaceGap(uv0, y0, h);
  if (start <= 0.) return true;
  float end = surfaceGap(uv1, y1, h);
  vec2 delta = uv1 - uv0;
  float a = -(h.x - h.y - h.z + h.w) * delta.x * delta.y;
  float b = end - start - a;
  float nearest = a > 0. ? clamp(-b / (2. * a), 0., 1.) : 1.;
  if ((a * nearest + b) * nearest + start > 0.) return false;
  float lo = 0., hi = nearest;
  for (int i = 0; i < (uReference ? 14 : 10); i++) {
    float m = .5 * (lo + hi);
    if ((a * m + b) * m + start > 0.) lo = m;
    else hi = m;
  }
  fraction = hi;
  return true;
}

#ifdef TERRAIN_WATER
float waterDistance(vec3 eye, vec3 ray) {
#ifdef TERRAIN_SWELL
  // Only the basalt coast displaces the water surface. Search its thin slab
  // using an upper bound on the rate at which the ray can approach a wave.
  const float crest = .055 + .028;
  float start = 0., end = FAR;
  if (abs(ray.y) > 1e-7) {
    vec2 crossings = (vec2(-crest, crest) - eye.y) / ray.y;
    start = max(0., min(crossings.x, crossings.y));
    end = min(FAR, max(crossings.x, crossings.y));
  } else if (eye.y > crest) return FAR + 1.;
  if (eye.y <= water(eye.xz)) return 0.;
  float rate = .055 * abs(dot(ray.xz, vec2(.78, .36))) +
               .028 * abs(dot(ray.xz, vec2(1.45, -.62))) - ray.y;
  if (rate <= 0.) return FAR + 1.;
  for (int i = 0; i < 192 && start <= end; i++) {
    vec3 p = eye + ray * start;
    float gap = p.y - water(p.xz);
    if (gap < .0005) return start;
    start += gap / rate;
  }
  return FAR + 1.;
#else
  float level = water(eye.xz);
  float gap = eye.y - level;
  if (gap <= 0.) return 0.;
  float rate = water(eye.xz + ray.xz) - level - ray.y;
  return rate > 0. ? gap / rate : FAR + 1.;
#endif
}
#endif

float groundDistance(vec3 eye, vec3 ray, float limit, out int steps) {
  ivec2 size = textureSize(height_field, 0);
  vec2 texel = 1. / vec2(size);
  ivec2 last = size - ivec2(2);
  ivec2 direction = ivec2(step(vec2(0.), ray.xz));
  vec2 inv = vec2(abs(ray.x) > 1e-9 ? 1. / ray.x : 0., abs(ray.z) > 1e-9 ? 1. / ray.z : 0.);
  vec2 domain0 = fieldPosition(.5 * texel);
  vec2 domain1 = fieldPosition(1. - .5 * texel);
  steps = 0;
  if ((inv.x == 0. && (eye.x < domain0.x || eye.x > domain1.x)) ||
      (inv.y == 0. && (eye.z < domain0.y || eye.z > domain1.y))) return FAR + 1.;
  vec2 enter = (mix(domain1, domain0, vec2(direction)) - eye.xz) * inv;
  float t = max(0., max(enter.x, enter.y));
  vec2 leave = (mix(domain0, domain1, vec2(direction)) - eye.xz) * inv;
  if (inv.x != 0.) limit = min(limit, leave.x);
  if (inv.y != 0.) limit = min(limit, leave.y);
  ivec2 cell = ivec2(floor(fieldUV(eye.xz + ray.xz * t) * vec2(size) - .5));
  cell = clamp(cell, ivec2(0), last);
  int level = 6;
  // Each axis is monotone. Even a ray crossing every cell and every level
  // visits fewer than four times the texture width in this 4-way hierarchy.
  for (int i = 0; i < 4 * size.x && t <= limit; i++) {
    steps = i;
    int width = 1 << level;
    ivec2 block = cell / width;
    ivec2 base = block * width;
    ivec2 upper = min(base + ivec2(width), last + ivec2(1));
    ivec2 exit_corner = base + direction * (upper - base);
    vec2 edge = fieldPosition((vec2(exit_corner) + .5) * texel);
    vec2 exit_t = (edge - eye.xz) * inv;
    if (inv.x == 0.) exit_t.x = 1e20;
    if (inv.y == 0.) exit_t.y = 1e20;
    float end = clamp(min(exit_t.x, exit_t.y), t, limit);
    float y0 = eye.y + t * ray.y, y1 = eye.y + end * ray.y;
    if (level > 0) {
      float peak = texelFetch(height_bounds, block, level - 2).r;
      if (min(y0, y1) <= peak) {
        level -= 2;
        continue;
      }
    } else {
      vec2 opposite = fieldPosition((vec2(base + upper - exit_corner) + .5) * texel);
      vec2 lower = min(edge, opposite), extent = abs(edge - opposite);
      vec2 uv0 = clamp((eye.xz + t * ray.xz - lower) / extent, 0., 1.);
      vec2 uv1 = clamp((eye.xz + end * ray.xz - lower) / extent, 0., 1.);
      float fraction;
      if (cellHit(cell, uv0, uv1, y0, y1, fraction)) {
        return mix(t, end, fraction);
      }
    }
    if (end >= limit) break;
    // Advance through the face actually crossed. Re-classifying that axis
    // from rounded world coordinates can put a grazing ray back in the same cell.
    ivec2 next = ivec2(floor(fieldUV(eye.xz + end * ray.xz) * vec2(size) - .5));
    next = clamp(next, base, upper - ivec2(1));
    if (exit_t.x <= exit_t.y) next.x = direction.x == 1 ? upper.x : base.x - 1;
    if (exit_t.y <= exit_t.x) next.y = direction.y == 1 ? upper.y : base.y - 1;
    if (any(lessThan(next, ivec2(0))) || any(greaterThan(next, last))) break;
    if (any(notEqual(next / 64, cell / 64))) level = 6;
    else if (any(notEqual(next / 16, cell / 16))) level = 4;
    else if (any(notEqual(next / 4, cell / 4))) level = 2;
    cell = next;
    t = end;
  }
  return FAR + 1.;
}

bool terrainHit(vec3 eye, vec3 ray, out float distance, out int steps) {
  float water_t = FAR + 1.;
#ifdef TERRAIN_WATER
  water_t = waterDistance(eye, ray);
#endif
  distance = min(water_t, groundDistance(eye, ray, min(water_t, FAR), steps));
  return distance <= FAR;
}
