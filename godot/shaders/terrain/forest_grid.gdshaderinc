// Visit the 3x3 neighborhood at the ray origin, then only the newly exposed
// row or column. A single visitStand call site keeps mobile shaders smaller.
bool trees(vec3 o, vec3 v, float limit, out float t, out vec3 norm, out vec3 pigment,
           out int matId, out float occl) {
  t = limit;
  norm = vec3(0, 1, 0);
  pigment = vec3(0);
  matId = 1;
  occl = 1.;
  vec2 dir = vec2(v.x < 0. ? -1. : 1., v.z < 0. ? -1. : 1.) * max(abs(v.xz), vec2(.00001));
  vec2 id = floor(o.xz / FOREST_CELL), sg = sign(dir);
  vec2 next = ((id + step(vec2(0), sg)) * FOREST_CELL - o.xz) / dir;
  vec2 delta = FOREST_CELL / abs(dir);
  vec2 first = vec2(-1.), across = vec2(1., 0.);
  for (int j = 0; j <= FOREST_STEPS; j++) {
    int count = j == 0 ? 9 : 3;
    for (int k = 0; k < count; k++) {
      vec2 offset = first + across * float(k % 3) + vec2(0., float(k / 3));
      visitStand(o, v, id + offset, t, norm, pigment, matId, occl);
    }
    if (min(next.x, next.y) >= min(t, FOREST_RANGE)) break;
    if (next.x < next.y) {
      id.x += sg.x;
      next.x += delta.x;
      first = vec2(sg.x, -1.);
      across = vec2(0., 1.);
    } else {
      id.y += sg.y;
      next.y += delta.y;
      first = vec2(-1., sg.y);
      across = vec2(1., 0.);
    }
  }
  return t < limit;
}
