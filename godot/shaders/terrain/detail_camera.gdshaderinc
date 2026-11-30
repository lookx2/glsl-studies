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
