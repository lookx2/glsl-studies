shader_type canvas_item;

render_mode unshaded, blend_disabled;

// Source: materials/lib/06_thinfilm.glsl. See THIRD_PARTY_NOTICES.txt.

#include "res://shaders/gallery_view.gdshaderinc"

const float local_PI = 3.14159265359;

const float local_TAU = 6.28318530718;

struct Fibre {
    vec3 p;
    vec3 t;
    float r;
    vec3 n;
    float depth;
    vec3 tint;
};

struct FibreLobes {
    vec3 R;
    vec3 TT;
    vec3 TRT;
};

const int SOAPFILM_MAX = 6;

const int SOAPFILM_HITS = 12;

const float SOAPFILM_CAUSTIC_MAX = 40.;

const float SOAPFILM_FAR = 1e4;

const vec3 SOAPFILM_CMF[16] = vec3[16](
    vec3(0.0013403, -0.0018440, 0.0188090),
    vec3(0.0186219, -0.0203736, 0.1554382),
    vec3(0.0357044, -0.0436914, 0.3714706),
    vec3(-0.0002627, -0.0181259, 0.3542494),
    vec3(-0.0464533, 0.0398033, 0.1769298),
    vec3(-0.0982306, 0.1251771, 0.0477178),
    vec3(-0.1364431, 0.2444673, -0.0089749),
    vec3(-0.0835323, 0.2948116, -0.0316863),
    vec3(0.0684274, 0.2485393, -0.0335970),
    vec3(0.2535542, 0.1459655, -0.0258438),
    vec3(0.3743944, 0.0353352, -0.0146618),
    vec3(0.3370869, -0.0221481, -0.0061251),
    vec3(0.1895257, -0.0214771, -0.0022593),
    vec3(0.0682722, -0.0068734, -0.0009272),
    vec3(0.0156683, -0.0002890, -0.0003820),
    vec3(0.0023263, 0.0007232, -0.0001573));

struct SoapFilmSpec {
    float ior, drainage, topRatio, drainPower, blackCap, blackNm, blackEdge;
    float swirl, swirlScale, striation, plumes, plumeCount, plumeReach;
    float borderNm, borderWidth, borderRadius, shell, meniscus, floorY, onFloor, seed;
};

struct SoapFilm {
    float d;
    float nm;
    vec3 normal;
    vec3 tangent;
    vec3 flow;
    float drain;
    float border;
    float black;
    float plume;
    int cell;
    int other;
};

const vec3 specimenEye = vec3(1.08, 0.86, 1.91), specimenTarget = vec3(0.0, 0.08, 0.0);

const float specimenRadius = 1.16, specimenFloor = -0.41;

const float specimenGloss = 75.0, specimenSpecular = 0.85;

uniform vec2 uResolution;

struct GalleryState {
    vec4 galleryPixel;
    vec4 fragColor;
};

float specimenDistance(vec3 p) {
    return min(length(p-vec3(-.37,.03,0.))-.44,length(p-vec3(.36,.11,.04))-.51);
}

float soapFilmSinc(float x) { return abs(x) < 1e-3 ? 1. - x * x / 6. : sin(x) / x; }

vec3 soapFilmReflectance(float nm, float cosi, float ior) {
    float ci = clamp(abs(cosi), 1e-4, 1.);
    float n = max(ior, 1.);
    float ct = sqrt(max(1. - (1. - ci * ci) / (n * n), 0.));
    float rs = (ci - n * ct) / (ci + n * ct), rp = (n * ci - ct) / (n * ci + ct);
    float s2 = rs * rs, p2 = rp * rp;
    float opd = 4. * local_PI * n * max(nm, 0.) * ct;
    vec3 R = vec3(0);
    for (int k = 0; k < 16; k++) {
        float lam = 400. + 20. * float(k);
        float delta = opd / lam;
        float c = cos(delta) * soapFilmSinc(.5 * delta * 20. / lam);
        float Rs = 2. * s2 * (1. - c) / max(1. + s2 * s2 - 2. * s2 * c, 1e-6);
        float Rp = 2. * p2 * (1. - c) / max(1. + p2 * p2 - 2. * p2 * c, 1e-6);
        R += SOAPFILM_CMF[k] * .5 * (Rs + Rp);
    }
    return clamp(R, 0., 1.);
}

SoapFilmSpec soapFilmSpec() {
    return SoapFilmSpec(1.33, 1., .14, .7, .085, 18., .008,
                        .9, 2.2, .3, .7, 9., .35,
                        1.5, .02, .01, .003, .03, 0., 1., 0.);
}

float soapFilmFall(float lo, float hi, float x) { return 1. - smoothstep(lo, max(hi, lo + 1e-4), x); }

float hash12(vec2 p) { vec3 q = fract(vec3(p.xyx) * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }

float hash13(vec3 q) { q = fract(q * .1031); q += dot(q, q.zyx + 31.32); return fract((q.x + q.y) * q.z); }

float vnoise(vec2 p) {
    vec2 i = floor(p), f = p - i; f = f * f * (3. - 2. * f);
    return mix(mix(hash12(i), hash12(i + vec2(float(1), float(0))), f.x),
               mix(hash12(i + vec2(float(0), float(1))), hash12(i + vec2(float(1), float(1))), f.x), f.y);
}

float vnoise(vec3 p) {
    vec3 i = floor(p), f = p - i; f = f * f * (3. - 2. * f);
    return mix(mix(mix(hash13(i), hash13(i + vec3(1, 0, 0)), f.x),
                   mix(hash13(i + vec3(0, 1, 0)), hash13(i + vec3(1, 1, 0)), f.x), f.y),
               mix(mix(hash13(i + vec3(0, 0, 1)), hash13(i + vec3(1, 0, 1)), f.x),
                   mix(hash13(i + vec3(0, 1, 1)), hash13(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

vec3 noisePlaneSample(vec4 corners, vec2 weight, vec2 slope) {
    vec2 rows = mix(corners.xz, corners.yw, weight.x);
    float value = mix(rows.x, rows.y, weight.y);
    vec2 rowDifferences = corners.yw - corners.xz;
    float dx = mix(rowDifferences.x, rowDifferences.y, weight.y) * slope.x;
    return vec3(value, dx, (rows.y - rows.x) * slope.y);
}

vec3 noised(vec2 p) {
    vec2 base = floor(p);
    vec2 t = p - base;
    vec2 weight = t * t * t * (10. + t * (6. * t - 15.));
    vec2 bell = t * (1. - t);
    vec4 samples = vec4(hash12(base), hash12(base + vec2(float(1), float(0))),
                        hash12(base + vec2(float(0), float(1))), hash12(base + vec2(float(1), float(1))));
    return noisePlaneSample(samples, weight, 30. * bell * bell);
}

vec4 noised(vec3 p) {
    vec3 base = floor(p);
    vec3 t = p - base;
    vec3 weight = t * t * t * (10. + t * (6. * t - 15.));
    vec3 bell = t * (1. - t);
    vec3 slope = 30. * bell * bell;
    vec4 bottom = vec4(hash13(base), hash13(base + vec3(1, 0, 0)),
                       hash13(base + vec3(0, 1, 0)), hash13(base + vec3(1, 1, 0)));
    vec4 top = vec4(hash13(base + vec3(0, 0, 1)), hash13(base + vec3(1, 0, 1)),
                    hash13(base + vec3(0, 1, 1)), hash13(base + vec3(1, 1, 1)));
    vec3 lower = noisePlaneSample(bottom, weight.xy, slope.xy);
    vec3 upper = noisePlaneSample(top, weight.xy, slope.xy);
    return vec4(mix(lower, upper, weight.z), (upper.x - lower.x) * slope.z);
}

float soapFilmProfile(float s, SoapFilmSpec sp) {
    float top = clamp(sp.topRatio, 0., 1.), g = max(sp.drainPower, .05);
    float P = top + (1. - top) * (1. + g) * pow(clamp(s, 0., 1.), g);
    return mix(1., P, clamp(sp.drainage, 0., 1.));
}

float soapFilmThickness(vec3 q, vec3 nrm, float drain, float bd, float rad, float thickness,
                        SoapFilmSpec s, float salt, out float black, out float plume) {
    vec3 off = vec3(17.3, 5.1, 11.7) * (salt + s.seed);
    float sc = max(s.swirlScale, .05);
    vec3 w = q * sc + off, w0 = w;
    for (int k = 0; k < 3; k++) {
        vec4 nd = noised(w * .9);
        vec4 nd2 = noised(w * 2.1 + 3.7);
        vec3 u = cross(nrm, nd.yzw + .45 * nd2.yzw);
        w -= u * s.swirl * .22;
    }
    vec3 disp = w - w0;
    float sAdv = drain - disp.y / (2. * sc) * clamp(s.drainage + .25, 0., 1.);
    float nm = thickness * soapFilmProfile(sAdv, s);
    float st = vnoise(w * vec3(1.6, 6.5, 1.6)) * .65 + vnoise(w * vec3(3.1, 13., 3.1)) * .35;
    nm *= 1. + s.striation * (st - .5) * 1.4;
    float env = soapFilmFall(0., max(s.plumeReach, 0.) * rad, bd) * step(1e-6, s.plumeReach);
    float pc = max(s.plumeCount, .5);
    float fing = smoothstep(.52, .78, vnoise(vec3(q.x * pc, q.y * pc * .22 - .6 * s.seed, q.z * pc) + off.yzx));
    plume = clamp(s.plumes, 0., 1.) * env * fing;
    nm *= 1. - .65 * plume;
    nm *= 1. + max(s.borderNm, 0.) * exp(-bd / max(s.borderWidth, 1e-5)) * step(1e-6, s.borderWidth);
    float cap = max(s.blackCap, 0.) * clamp(s.drainage, 0., 1.);
    float e = max(s.blackEdge, 1e-4);
    float spots = smoothstep(.74, .78, vnoise(w0 * 5.3 + 9.1)) * soapFilmFall(cap, cap + .09, sAdv);
    black = step(1e-6, cap) * max(soapFilmFall(cap - e, cap + e, sAdv), spots);
    nm = mix(nm, max(s.blackNm, 0.), black);
    return max(nm, 0.);
}

SoapFilm soapFilmMake(float d, vec3 nrm, vec3 q, float drain, float bd, float rad,
                      float thickness, SoapFilmSpec s, float salt, int cell, int other) {
    SoapFilm f;
    f.d = d; f.normal = nrm; f.drain = drain; f.cell = cell; f.other = other;
    vec3 t = cross(vec3(0, 1, 0), nrm);
    float tl = length(t);
    f.tangent = tl > 1e-4 ? t / tl : normalize(cross(vec3(0, 0, 1), nrm));
    f.flow = cross(f.tangent, nrm);
    f.border = soapFilmFall(0., s.borderRadius, bd) * step(1e-6, s.borderRadius);
    f.nm = soapFilmThickness(q, nrm, drain, bd, rad, thickness, s, salt, f.black, f.plume);
    return f;
}

SoapFilm soapFilm(vec3 p, float radius, float thickness, SoapFilmSpec s) {
    float r = max(radius, 1e-4);
    float l = length(p);
    vec3 n = l > 1e-6 ? p / l : vec3(0, 1, 0);
    return soapFilmMake(l - r, n, n, .5 - .5 * n.y, SOAPFILM_FAR, r, thickness, s, 0., 0, -1);
}

SoapFilm soapFilm(vec3 p, float radius, float thickness) { return soapFilm(p, radius, thickness, soapFilmSpec()); }

vec3 bubblePoint(vec3 p) {
    vec3 a=p-vec3(-.37,.03,0.), b=p-vec3(.36,.11,.04);
    return length(a)-.44 < length(b)-.51 ? a/.44 : b/.51;
}

vec3 specimenAlbedo(vec3 p,vec3 n,vec3 v) {
    SoapFilm b=soapFilm(bubblePoint(p),1.,470.);
    vec3 light=soapFilmReflectance(b.nm,max(.02,dot(n,v)),1.33);
    float rim=pow(1.-max(0.,dot(n,v)),2.);
    return vec3(.065,.081,.089)+light*(1.9+2.6*rim);
}

void galleryMain(inout GalleryState invocation) {
    vec3 target = specimenTarget, ro = specimenEye;
    ro = galleryEye(ro, target); vec3 forward = normalize(target-ro);
    vec3 right = normalize(cross(forward,vec3(0.,1.,0.))), up = cross(right,forward);
    vec2 uv = (2.*invocation.galleryPixel.xy-uResolution)/min(uResolution.y,.84*uResolution.x);
    vec3 rd = normalize(2.15*forward+right*uv.x+up*uv.y);
    vec3 origin = ro-target;
    float along = dot(origin,rd);
    float disc = along*along-dot(origin,origin)+specimenRadius*specimenRadius;
    float t = max(0.,-along-sqrt(max(disc,0.))), limit = -along+sqrt(max(disc,0.));
    float floorT = rd.y < -.0001 ? (specimenFloor-ro.y)/rd.y : 100.;
    limit = min(limit,floorT);
    vec3 col = mix(vec3(.045,.055,.061),vec3(.15,.16,.17),clamp(.5+.5*rd.y,0.,1.));
    if (floorT>0. && floorT<100.) {
        vec2 q = (ro+floorT*rd-target).xz;
        col = mix(vec3(.11,.103,.092),vec3(.24,.23,.21),1.-exp(-dot(q,q)));
    }
    if (disc>0.) {
        for (int i=0;i<120;i++) {
            if (t>limit) break;
            vec3 p=ro+t*rd;
            float d=specimenDistance(p);
            float eps=max(.00018,.14*t/uResolution.y);
            if (d<eps) {
                vec2 e=vec2(max(.0003,eps),0.);
                vec3 n=normalize(vec3(specimenDistance(p+e.xyy)-specimenDistance(p-e.xyy),
                                      specimenDistance(p+e.yxy)-specimenDistance(p-e.yxy),
                                      specimenDistance(p+e.yyx)-specimenDistance(p-e.yyx)));
                vec3 light=normalize(vec3(-.65,.90,.58)), eye=-rd;
                vec3 albedo=specimenAlbedo(p,n,eye);
                float diffuse=max(0.,dot(n,light));
                float spec=pow(max(0.,dot(n,normalize(light+eye))),specimenGloss);
                col=albedo*(.38+.30*max(0.,n.y)+.84*diffuse)+specimenSpecular*spec;
                break;
            }
            t+=max(.7*d,.6*eps);
        }
    }
    invocation.fragColor=vec4(pow(max(col,vec3(0.))/(.88+max(col,vec3(0.))),vec3(1./2.2)),1.);
}

void fragment() {
    GalleryState invocation;
    invocation.galleryPixel = vec4(vec2(FRAGCOORD.x, uResolution.y - FRAGCOORD.y), 0., 1.);
    galleryMain(invocation);
    COLOR = invocation.fragColor;
}
