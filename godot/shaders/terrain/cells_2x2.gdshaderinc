// Jittered Voronoi used by ejecta, lava and salt polygons.
vec3 cells2x2(vec2 p) {
  vec2 b = floor(p), f = fract(p);
  float a = 8., c = 9., k = 0.;
  for (int j = 0; j <= 1; j++)
    for (int i = 0; i <= 1; i++) {
      vec2 o = vec2(float(i), float(j)) - step(f, vec2(.5));
      vec2 id = b + o;
      float h = hash(id);
      vec2 v = o + .14 + .72 * vec2(h, hash(id + 37.)) - f;
      float d = dot(v, v);
      if (d < a) {
        c = a;
        a = d;
        k = h;
      } else
        c = min(c, d);
    }
  return vec3(sqrt(a), sqrt(c) - sqrt(a), k);
}
