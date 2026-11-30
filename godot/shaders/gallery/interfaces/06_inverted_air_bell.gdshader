shader_type canvas_item;

render_mode unshaded, blend_disabled;

// Source: interfaces/lib/06_inverted_air_bell.glsl. See THIRD_PARTY_NOTICES.txt.

#include "res://shaders/gallery_view.gdshaderinc"

const float miss = 100.;

const float hitEps = .00022;

uniform float uLightAzimuth;

struct Media {
    vec3 field;
};

struct Vessel {
    float glass;
    float cavity;
    float wallGap;
};

const vec3 cameraSetup = vec3(0.77, 3.19, 2.02);

const float liquidIOR = 1.333, inclusionIOR = 1.0;

const vec3 liquidAbsorption = vec3(0.12, 0.03, 0.012);

const vec3 inclusionAbsorption = vec3(0.);

const bool dispersive = false;

uniform vec2 uResolution;

uniform sampler2D uReceiver : filter_linear, repeat_disable;

uniform bool uHasReceiver;

uniform int uDebug;

uniform bool uFastReflection;

struct GalleryState {
    vec4 galleryPixel;
    vec4 fragColor;
};

float ior(int id, int band) {
    if (id == 1)
        return dispersive ? (band == 0 ? 1.510 : (band == 1 ? 1.522 : 1.541)) : 1.515;
    return id == 2 ? liquidIOR : (id == 3 ? inclusionIOR : 1.);
}

vec3 absorption(int id) {
    return id == 1 ? vec3(.038, .010, .015)
                   : (id == 2 ? liquidAbsorption : (id == 3 ? inclusionAbsorption : vec3(0.)));
}

float fresnelPair(float ci, float eta, out float ct) {
    if (eta == 1.) {
        ct = ci;
        return 0.;
    }
    float sin2 = eta * eta * max(0., 1. - ci * ci);
    ct = sqrt(max(0., 1. - sin2));
    if (sin2 >= 1.)
        return 1.;
    float rs = (eta * ci - ct) / max(eta * ci + ct, 1.e-8);
    float rp = (ci - eta * ct) / max(ci + eta * ct, 1.e-8);
    return .5 * (rs * rs + rp * rp);
}

float wetSurface(float y, float level, float wallGap, float rise, float falloff) {
    return (y - level - rise * exp(-max(0., wallGap) / falloff)) /
           sqrt(1. + rise * rise / (falloff * falloff));
}

float capped(vec2 q) {
    return length(max(q, 0.)) + min(max(q.x, q.y), 0.);
}

float shellBand(vec3 p, float radius, float slope, float bottom, float top, float rounding) {
    float side = (length(p.xz) - (radius + p.y * slope)) / sqrt(1. + slope * slope);
    return capped(vec2(side, max(bottom - p.y, p.y - top)) + rounding) - rounding;
}

Vessel cup(vec3 p, float r, float slope, float h, float wall, float base) {
    float outer = shellBand(p, r, slope, .005, h, .023);
    float cavity = shellBand(p, r - wall, slope, base, h + .30, .016);
    return Vessel(max(outer, -cavity), cavity, r - wall + slope * p.y - length(p.xz));
}

Media filled(Vessel v, vec3 p, float level, float rise) {
    return Media(vec3(v.glass, max(v.cavity, wetSurface(p.y, level, v.wallGap, rise, .055)), miss));
}

Media regions(vec3 p) {
    Vessel tank = cup(p, .81, 0., 1.48, .046, .085);
    Media m = filled(tank, p, 1.14, .026);
    vec3 q = p - vec3(.04, .84, 0.);
    float dome = max(length(q) - .49, -q.y - .20);
    float inner = max(length(q) - .44, -q.y - .24);
    m.field.x = min(m.field.x, max(dome, -inner));
    m.field.y = max(m.field.y, -max(dome, -inner));
    float bellGap = sqrt(max(0., .44 * .44 - q.y * q.y)) - length(q.xz);
    m.field.z = max(inner, -wetSurface(p.y, .74, bellGap, .031, .042));
    return m;
}

int mediumAt(vec3 f) {
    return f.z < 0. ? 3 : (f.y < 0. ? 2 : (f.x < 0. ? 1 : 0));
}

float boundaryValue(vec3 p, int id) {
    return regions(p).field[id - 1];
}

vec3 boundaryNormal(vec3 p, int id) {
    vec2 e = vec2(.00024, 0.);
    vec3 g = vec3(boundaryValue(p + e.xyy, id) - boundaryValue(p - e.xyy, id),
                  boundaryValue(p + e.yxy, id) - boundaryValue(p - e.yxy, id),
                  boundaryValue(p + e.yyx, id) - boundaryValue(p - e.yyx, id));
    return g * inversesqrt(max(dot(g, g), 1.e-20));
}

bool crossing(vec3 o, vec3 d, int before, out float travel, out int after, out vec3 n) {
    vec3 q = o - vec3(0., .95, 0.);
    float b = dot(q, d), h = b * b - dot(q, q) + 1.72 * 1.72;
    if (h <= 0.)
        return false;
    float root = sqrt(h), end = -b + root;
    if (d.y < -.00001)
        end = min(end, -o.y / d.y);
    float t = max(0., -b - root), previous = t;
    for (int k = 0; k < 180 && t < end; k++) {
        vec3 f = regions(o + t * d).field;
        int id = mediumAt(f);
        if (id != before) {
            float lo = previous, hi = t;
            for (int j = 0; j < 6; j++) {
                float m = .5 * (lo + hi);
                if (mediumAt(regions(o + m * d).field) == before)
                    lo = m;
                else
                    hi = m;
            }
            travel = .5 * (lo + hi);
            after = id;
            n = boundaryNormal(o + travel * d, max(before, after));
            if (dot(n, d) > 0.)
                n = -n;
            return true;
        }
        previous = t;
        vec3 dist = abs(f);
        t += max(.00065, .82 * min(dist.x, min(dist.y, dist.z)));
    }
    return false;
}

vec3 chartSky(vec3 d) {
    vec3 base = mix(vec3(.014, .026, .044), vec3(.115, .195, .26), smoothstep(-.40, .64, d.y));
    float angle = atan(d.x, d.z);
    float key = 1. - smoothstep(.085, .16, abs(sin(.5 * (angle + 1.12))));
    float rim = 1. - smoothstep(.027, .057, abs(sin(.5 * (angle - 1.92))));
    float height = smoothstep(-.28, -.08, d.y) * (1. - smoothstep(.74, .94, d.y));
    float ceiling = smoothstep(.86, .99, d.y);
    return base + height * (key * vec3(4.4, 3.63, 2.60) + rim * vec3(2.65, 3.9, 5.1)) +
           ceiling * vec3(.7, .85, .96);
}

vec3 sunDirection() {
    float c = cos(uLightAzimuth), s = sin(uLightAzimuth);
    vec2 h = mat2(vec2(c, s), vec2(-s, c)) * vec2(-.44, .176);
    return normalize(vec3(h.x, .88, h.y));
}

vec3 studio(vec3 o, vec3 d) {
    if (d.y >= -.0001)
        return chartSky(d);
    vec3 p = o - d * (o.y / d.y);
    vec2 cell = abs(fract(p.xz * 1.1 + .5) - .5);
    float rule = 1. - smoothstep(.009, .025, min(cell.x, cell.y));
    float range = 1. - smoothstep(1.7, 4.1, length(p.xz));
    float sweep = exp(-.28 * dot(p.xz - vec2(-1., -.9), p.xz - vec2(-1., -.9)));
    vec3 stone = mix(vec3(.027, .049, .070), vec3(.16, .24, .27), sweep);
    stone += vec3(.15, .14, .105) * range * rule;
    float t;
    int other;
    vec3 n;
    bool shade = crossing(p + vec3(0, .001, 0), sunDirection(), 0, t, other, n);
    vec3 illum = vec3(.23, .31, .40) + (shade ? 0. : 1.) * vec3(1.22, 1.10, .91);
    vec2 uv = p.xz / 5.6 + .5;
    if (uHasReceiver && all(greaterThan(uv, vec2(0))) && all(lessThan(uv, vec2(1))))
        illum += vec3(1.22, 1.10, .91) * texture(uReceiver, uv).rgb;
    return mix(stone * illum, chartSky(d), smoothstep(3., 14., length(p.xz)));
}

vec3 reflectedPath(vec3 o, vec3 d, int medium, int band) {
    vec3 throughput = vec3(1.), result = vec3(0.);
    for (int j = 0; j < 12; j++) {
        float t;
        int next;
        vec3 n;
        if (!crossing(o, d, medium, t, next, n)) {
            if (medium == 0)
                result += throughput * studio(o, d);
            break;
        }
        throughput *= exp(-absorption(medium) * t);
        float ct, eta = ior(medium, band) / ior(next, band);
        float F = fresnelPair(clamp(-dot(d, n), 0., 1.), eta, ct);
        vec3 p = o + t * d;
        if (F >= 1.) {
            d = reflect(d, n);
            o = p + n * .00075;
        } else {
            result += throughput * F * chartSky(reflect(d, n));
            throughput *= 1. - F;
            d = refract(d, n, eta);
            medium = next;
            o = p - n * .00075;
        }
    }
    return result;
}

vec3 cameraPath(vec3 o, vec3 d, int band, out int count) {
    int medium = 0;
    vec3 weight = vec3(1.), radiance = vec3(0.);
    count = 0;
    for (int i = 0; i < 18; i++) {
        float t;
        int next;
        vec3 n;
        if (!crossing(o, d, medium, t, next, n)) {
            if (medium == 0 && uDebug != 2)
                radiance += weight * studio(o, d);
            break;
        }
        count++;
        weight *= exp(-absorption(medium) * t);
        float ct, eta = ior(medium, band) / ior(next, band);
        float F = fresnelPair(clamp(-dot(d, n), 0., 1.), eta, ct);
        vec3 p = o + t * d;
        if (F >= 1.) {
            d = reflect(d, n);
            o = p + .00075 * n;
        } else {
            vec3 r = reflect(d, n);
            if (F > 0.) {
                vec3 reflected =
                    uFastReflection ? chartSky(r) : reflectedPath(p + .00075 * n, r, medium, band);
                radiance += weight * F * reflected;
            }
            weight *= 1. - F;
            d = refract(d, n, eta);
            medium = next;
            o = p - .00075 * n;
        }
    }
    return radiance;
}

void galleryMain(inout GalleryState invocation) {
    vec3 eye = vec3(1.82, cameraSetup.z, 3.30), f = normalize(vec3(0., cameraSetup.x, 0.) - eye);
    vec3 right = normalize(cross(f, vec3(0, 1, 0)));
    vec2 uv = (2. * invocation.galleryPixel.xy - uResolution) / uResolution.y;
    vec3 d = normalize(uv.x * right + uv.y * cross(right, f) + cameraSetup.y * f);
    if (uOrbit != vec2(0.)) {
        eye = galleryEye(eye, vec3(0.,cameraSetup.x,0.));
        f = normalize(vec3(0.,cameraSetup.x,0.)-eye);
        right = normalize(cross(f,vec3(0,1,0)));
        d = normalize(uv.x*right + uv.y*cross(right,f) + cameraSetup.y*f);
    }
    int count;
    vec3 L = cameraPath(eye, d, 1, count);
    if (dispersive) {
        int nr, nb;
        L.r = cameraPath(eye, d, 0, nr).r;
        L.b = cameraPath(eye, d, 2, nb).b;
    }
    if (uDebug == 1) {
        invocation.fragColor = vec4(vec3(float(count) / 18.), 1.);
        return;
    }
    invocation.fragColor = vec4(pow(L / (1. + L), vec3(1. / 2.2)), 1.);
}

void fragment() {
    GalleryState invocation;
    invocation.galleryPixel = vec4(vec2(FRAGCOORD.x, uResolution.y - FRAGCOORD.y), 0., 1.);
    galleryMain(invocation);
    COLOR = invocation.fragColor;
}
