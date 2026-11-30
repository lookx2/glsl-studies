// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-volumes-examples-components
// Series II. Each scene supplies coefficients per scene unit. Emission is
// radiance per unit length; it can remain nonzero in a transparent medium.

#ifdef RAYLEIGH_PHASE
// Bound the atmosphere about the planet rather than the studio origin.
vec2 mediumSpan(vec3 o, vec3 d) {
    vec3 q = o - planetCenter;
    float b = dot(q, d), radius = planetRadius + 1.15;
    float h = b * b - dot(q, q) + radius * radius;
    if (h <= 0.)
        return vec2(1., 0.);
    return -b + vec2(-1., 1.) * sqrt(h);
}
float mediumEnvelope(vec3 p) {
    return 1. - smoothstep(.90, 1.15, length(p - planetCenter) - planetRadius);
}
#else
#define mediumSpan volumeSpan
#define mediumEnvelope envelope
#endif
vec3 shadowTo(vec3 p, Lamp lamp, int samples) {
    float end = min(lamp.reach, mediumSpan(p, lamp.dir).y);
    if (end <= 0.)
        return vec3(1.);
    float ds = end / float(samples);
    vec3 tau = vec3(0.);
    for (int j = 0; j < samples; j++) {
        vec3 q = p + lamp.dir * ((float(j) + .5) * ds);
        tau += optics(q).extinction * mediumEnvelope(q) * ds;
    }
    return exp(-tau);
}
vec3 incident(vec3 p, vec3 viewRay, Medium m) {
    vec3 L = vec3(0.);
#ifdef CACHED_LIGHT
    vec3 cached = readField(lightField, p);
#endif
    for (int j = 0; j < sourceCount; j++) {
        Lamp lamp = sourceAt(p, j);
        float mu = dot(viewRay, lamp.dir);
#ifdef RAYLEIGH_PHASE
        float phase = 3. * (1. + mu * mu) / (16. * 3.14159265);
#else
        float phase = phaseHG(mu, m.g);
#endif
#ifdef TWO_LIGHTS
        vec3 trans = vec3(cached[j]); // Both media have achromatic extinction.
#elif defined(SECOND_ORDER)
        vec3 trans = vec3(cached.r);
#elif defined(CACHED_LIGHT)
        vec3 trans = cached;
#else
        vec3 trans = shadowTo(p, lamp, 12);
#endif
        L += lamp.irradiance * trans * phase;
    }
    return L;
}
#ifdef SECOND_ORDER
// Fourteen weighted axis and diagonal directions approximate the spherical integral.
// At each direction integrate the once-scattered light arriving from the cloud.
vec3 secondOrder(vec3 p, vec3 viewRay, float g) {
    // This cloud has grey extinction and a single distant sun.
    Lamp sun = sourceAt(p, 0);
    const vec3 cloudAlbedo = vec3(.98, .96, .92);
    vec3 total = vec3(0.);
    for (int axis = 0; axis < 14; axis++) {
        vec3 w = vec3(0.);
        float angularWeight;
        if (axis < 6) {
            w[axis / 2] = (axis % 2 == 0) ? 1. : -1.;
            angularWeight = 1. / 15.;
        } else {
            int corner = axis - 6;
            w = normalize(vec3((corner & 1) == 0 ? -1. : 1., (corner & 2) == 0 ? -1. : 1.,
                               (corner & 4) == 0 ? -1. : 1.));
            angularWeight = .075;
        }
        const int steps = 4;
        float ds = max(0., mediumSpan(p, w).y) / float(steps);
        float trans = 1.0;
        float incoming = 0.0;
        for (int k = 0; k < steps; k++) {
            vec3 q = p + w * ((float(k) + .5) * ds);
            vec2 field = readField(lightField, q).rg;
            float stepT = exp(-3.0 * field.g * ds);
            incoming += trans * (1.0 - stepT) * field.r;
            trans *= stepT;
        }
        vec3 firstScatter = cloudAlbedo * sun.irradiance * phaseHG(dot(w, sun.dir), g) * incoming;
        total += firstScatter * (12.5663706 * angularWeight) * phaseHG(dot(viewRay, w), g);
    }
    return total;
}
uniform sampler2D bounceField : filter_linear, repeat_disable;
#endif

#ifdef VOLUME_LIGHT_PASS
void fragment() {
    vec3 p = voxelPosition(UV);
    vec3 sun = shadowTo(p, sourceAt(p, 0), 12);
#ifdef TWO_LIGHTS
    COLOR = vec4(sun.r, shadowTo(p, sourceAt(p, 1), 12).r, 0.0, 1.0);
#elif defined(SECOND_ORDER)
    COLOR = vec4(sun.r, optics(p).extinction.r * mediumEnvelope(p) / 3.0, 0.0, 1.0);
#else
    COLOR = vec4(sun, 1.0);
#endif
}
#elif defined(VOLUME_BOUNCE_PASS)
void fragment() {
    vec3 p = voxelPosition(UV);
    vec3 bounce = secondOrder(p, normalize(p - studioEye()), .12);
    COLOR = vec4(bounce / (1.0 + bounce), 1.0);
}
#else
vec4 renderVolume(vec2 uv) {
    vec3 eye = studioEye(), f = normalize(vec3(0., -.04, 0.) - eye);
    vec3 right = normalize(cross(f, vec3(0, 1, 0)));
    vec3 rd = normalize(2.55 * f + uv.x * right + uv.y * cross(right, f));
    vec2 span = mediumSpan(eye, rd);
    float floorT = rd.y < -.0001 ? (-1. - eye.y) / rd.y : 1.e4;
#ifdef RAYLEIGH_PHASE
    floorT = 1.e4;
#elif defined(OPEN_SKY)
    floorT = 1.e4;
#endif
    vec3 sky = mix(skyLow, skyHigh, smoothstep(-.18, .52, rd.y)), background = sky;
    if (floorT < 12.) {
        vec3 q = eye + rd * floorT, irradiance = vec3(.13);
        for (int j = 0; j < sourceCount; j++) {
            Lamp lamp = sourceAt(q, j);
            vec2 path = mediumSpan(q, lamp.dir);
            float entry = max(0., path.x);
            vec3 trans = vec3(1.);
            if (path.y > entry && entry < lamp.reach)
                trans = shadowTo(q + entry * lamp.dir,
                                 Lamp(lamp.dir, lamp.reach - entry, lamp.irradiance),
                                 12);
            irradiance += lamp.irradiance * trans * max(lamp.dir.y, 0.);
        }
        background = mix(floorTint * irradiance / 3.14159265, sky, smoothstep(3., 12., floorT));
    }
#ifdef RAYLEIGH_PHASE
    vec3 relative = eye - planetCenter;
    float b = dot(relative, rd), h = b * b - dot(relative, relative) + planetRadius * planetRadius;
    if (h > 0.) {
        float planetT = -b - sqrt(h);
        if (planetT > 0. && planetT < floorT) {
            floorT = planetT;
            vec3 surface = eye + rd * planetT;
            Lamp sun = sourceAt(surface, 0);
            float cosine = max(0., dot(normalize(surface - planetCenter), sun.dir));
            background = vec3(.035, .040, .045) *
                         (.08 + sun.irradiance * shadowTo(surface, sun, 32) * cosine / 3.14159265);
        }
    }
#endif
    vec3 T = vec3(1.), direct = vec3(0.), glow = vec3(0.), bounce = vec3(0.);
    float lo = max(0., span.x), hi = min(span.y, floorT);
    if (hi > lo) {
        int count = 64;
        float ds = (hi - lo) / float(count);
        for (int i = 0; i < count; i++) {
            vec3 p = eye + rd * (lo + (float(i) + .5) * ds);
            Medium m = optics(p);
            float e = mediumEnvelope(p);
            vec3 sigma = m.extinction * e;
            vec3 weight = T * segmentWeight(sigma, ds) * e;
            glow += weight * m.emission;
            if ((uComponent == 0 || uComponent == 2) && any(greaterThan(m.scattering, vec3(.00001)))) {
                direct += weight * m.scattering * incident(p, rd, m);
            }
#ifdef SECOND_ORDER
            if (uComponent == 0 || uComponent == 4) {
                vec3 encoded = readField(bounceField, p);
                bounce += weight * m.scattering * encoded / max(1.0 - encoded, vec3(.001));
            }
#endif
            T *= exp(-sigma * ds);
        }
    }
    vec3 L = direct + glow + bounce + T * background;
    if (uComponent == 1) {
        return vec4(T, 1.);
    }
    if (uComponent == 2)
        L = direct;
    if (uComponent == 3)
        L = glow;
    if (uComponent == 4)
        L = bounce;
    return vec4(pow(L / (1. + L), vec3(1. / 2.2)), 1.);
}

void fragment() {
    COLOR = renderVolume(volumeCoordinates(UV));
}
#endif
