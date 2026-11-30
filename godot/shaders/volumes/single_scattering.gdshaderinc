// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-volumes-examples-render

float extinction(vec3 p) {
    float weight = envelope(p);
    if (weight == 0.) return 0.;
    return max(0., density(p)) * weight;
}
float marchLight(vec3 p, Lamp lamp, int count) {
    float end = min(lamp.reach, volumeSpan(p, lamp.dir).y);
    if (end <= 0.)
        return 1.;
    float ds = end / float(count), tau = 0.;
    for (int j = 0; j < count; j++)
        tau += extinction(p + lamp.dir * ((float(j) + .5) * ds)) * ds;
    return exp(-tau);
}
float lightTransmission(vec3 p, Lamp lamp) {
    return marchLight(p, lamp, 12);
}
#ifdef VOLUME_LIGHT_PASS
void fragment() {
    vec3 p = voxelPosition(UV);
    float key = lightTransmission(p, lighting(p));
    float sky = marchLight(p, distant(vec3(-.23, .94, .27), vec3(1.)), 6);
    COLOR = vec4(key, sky, 0.0, 1.0);
}
#else
vec4 renderVolume(vec2 uv) {
    vec3 eye = studioEye(), f = normalize(vec3(0., -.04, 0.) - eye);
    vec3 right = normalize(cross(f, vec3(0, 1, 0))),
         rd = normalize(2.55 * f + uv.x * right + uv.y * cross(right, f));
    vec2 span = volumeSpan(eye, rd);
    float floorT = rd.y < -.0001 ? (-1. - eye.y) / rd.y : 1.e4;
    vec3 background = mix(skyLow, skyHigh, smoothstep(-.12, .47, rd.y));
    if (uComponent != 1 && floorT < 16.) {
        vec3 p = eye + floorT * rd;
        Lamp lamp = lighting(p);
        vec2 path = volumeSpan(p, lamp.dir);
        float enter = max(0., path.x);
        float shadow =
            path.y > enter
                ? lightTransmission(p + lamp.dir * (enter + .0001),
                                    Lamp(lamp.dir, max(0., lamp.reach - enter), lamp.irradiance))
                : 1.;
        vec3 floorColor = vec3(.15, .145, .14) * (.92 + .08 * grain(18. * p));
        vec3 floorLight = floorColor * (.22 + lamp.irradiance * max(lamp.dir.y, 0.) * .15 * shadow);
        background = mix(floorLight, background, smoothstep(3., 16., floorT));
    }
#ifdef VOLUME_BLOCKER
    float blocker = blockerT(eye, rd);
    if (blocker < floorT) {
        floorT = blocker;
        vec3 point = eye + rd * blocker;
        vec3 n = normalize(point - vec3(-.46, .37, .06));
        background = vec3(.042, .055, .061) * (.3 + max(0., dot(n, lighting(point).dir)));
    }
#endif
    float lo = max(0., span.x), hi = min(floorT, span.y), T = 1.;
    vec3 scatter = vec3(0.);
    if (hi > lo) {
        int count = 64;
        float ds = (hi - lo) / float(count);
        for (int i = 0; i < count; i++) {
            vec3 p = eye + rd * (lo + (float(i) + .5) * ds);
            float sigma = extinction(p);
            if (sigma <= .00001)
                continue;
            float stepT = segmentTransmission(sigma, ds);
            if (uComponent == 1) {
                T *= stepT;
                continue;
            }
            Lamp lamp = lighting(p);
            // A sky sample gives dense regions an optical-depth-dependent fill.
            vec2 transmission = readField(lightField, p).rg;
            float skyT = transmission.g;
            vec3 source = ambient * (.18 + .82 * skyT) +
                          lamp.irradiance *
                              (phaseHG(dot(rd, lamp.dir), anisotropy) * transmission.r);
            scatter += T * (1. - stepT) * albedo * source;
            T *= stepT;
        }
    }
    vec3 linear = scatter + T * background;
    return vec4(uComponent == 1 ? vec3(T) : pow(linear / (1. + linear), vec3(1. / 2.2)), 1.);
}

void fragment() {
    COLOR = renderVolume(volumeCoordinates(UV));
}
#endif
