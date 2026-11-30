// Radians relative to the study's original view. Positive Y raises the camera.
uniform vec2 uOrbit = vec2(0.0);

vec3 orbitEye(vec3 offset, float lowestElevation) {
    float radius = length(offset);
    float azimuth = atan(offset.x, offset.z) + uOrbit.x;
    float elevation = clamp(asin(clamp(offset.y / radius, -1.0, 1.0)) + uOrbit.y,
                            lowestElevation, 1.52);
    return radius * vec3(sin(azimuth)*cos(elevation), sin(elevation), cos(azimuth)*cos(elevation));
}

// Convert camera-space points and directions to a specimen's local frame.
vec3 specimenPoint(vec3 point) {
    float cy = cos(uOrbit.x), sy = sin(uOrbit.x);
    float cp = cos(uOrbit.y), sp = sin(uOrbit.y);
    vec3 tilted = vec3(point.x, cp*point.y + sp*point.z, -sp*point.y + cp*point.z);
    return vec3(cy*tilted.x + sy*tilted.z, tilted.y, -sy*tilted.x + cy*tilted.z);
}
