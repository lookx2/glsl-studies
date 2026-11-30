// The quad shares one camera. Evaluate its terrain clearance once per vertex.
varying flat vec3 cameraEye;
varying flat vec3 cameraForward;
varying flat vec3 cameraRight;
varying flat vec3 cameraUp;

void vertex() {
  vec3 eye = EYE, look = LOOK;
  if (uView == 1) {
    eye = CLOSE;
    look = CLOOK;
  } else if (uView == 2) {
    eye = REVERSE;
    look = RLOOK;
  }
  if (length(uEye - uTarget) > .001) {
    eye = uEye;
    look = uTarget;
  }
#ifdef CAMERA_ABOVE_TERRAIN
  else {
    eye.y += proceduralHeight(eye.xz);
    look.y += proceduralHeight(look.xz);
  }
#elif defined(CAMERA_ON_HEIGHTFIELD)
  else {
    eye.y += height(eye.xz);
    look.y += height(look.xz);
  }
#elif defined(CAMERA_VALLEY_CLEARANCE)
  else {
    eye.y = max(eye.y, height(eye.xz) + 8.);
  }
#elif defined(CAMERA_ABOVE_WATER)
  else {
    eye.y += max(proceduralHeight(eye.xz), water(eye.xz));
    look.y += max(proceduralHeight(look.xz), water(look.xz));
  }
#endif
  vec3 forward = normalize(orbitEye(look - eye, -1.52));
  vec3 right = normalize(cross(abs(forward.y) > .999 ? vec3(0, 0, 1) : vec3(0, 1, 0), forward));
  cameraEye = eye + uSlide * right;
  cameraForward = forward;
  cameraRight = right;
  cameraUp = cross(forward, right);
}

vec3 terrainViewRay(vec2 canvasUV) {
  vec2 uv = (2. * (vec2(canvasUV.x, 1. - canvasUV.y) * uResolution) - uResolution) / uResolution.y;
  return normalize(cameraForward + .5 * (uv.x * cameraRight + uv.y * cameraUp));
}
