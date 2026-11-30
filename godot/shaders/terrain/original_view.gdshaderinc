varying flat vec3 cameraEye;
varying flat vec3 cameraForward;
varying flat vec3 cameraRight;
varying flat vec3 cameraUp;
uniform vec2 uOrbit;

// Yaw around world Y and pitch around the camera right axis. Rotating the
// horizontal and vertical components avoids an inverse trig round trip that
// can shift fine surface texture in a turned close-up.
vec3 originalView(vec3 eye, vec3 look) {
  vec3 offset = look - eye;
  if (uOrbit == vec2(0.)) return normalize(offset);
  float horizontal = length(offset.xz), radius = length(offset);
  vec2 heading = horizontal > 0. ? offset.xz / horizontal : vec2(0., 1.);
  float cy = cos(uOrbit.x), sy = sin(uOrbit.x);
  heading = vec2(cy * heading.x + sy * heading.y, cy * heading.y - sy * heading.x);
  float cp = cos(uOrbit.y), sp = sin(uOrbit.y);
  float h = horizontal * cp - offset.y * sp;
  float y = horizontal * sp + offset.y * cp;
  if (h < radius * cos(1.52)) {
    h = radius * cos(1.52);
    y = sign(y) * radius * sin(1.52);
  }
  vec3 target = eye + vec3(heading.x * h, y, heading.y * h);
  return normalize(target - eye);
}
