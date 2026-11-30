shader_type canvas_item;

render_mode unshaded, blend_disabled;

// Source: materials/lib/16_rosette.glsl. See THIRD_PARTY_NOTICES.txt.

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

struct SucculentRosetteSpec {
    float divergence, rotation;
    float leafLength, youngLength, width, widest, petiole, mucro, thickness, margin, keel, channel, cup;
    float elevYoung, elevOld, elevCurve;
    float stemRadius, stemHeight, stemLow, ground, bear, clearance;
    float vary, twist, dried, fillet, seed;
    float bloom, rub, pigment, sun, translucency, trackGap, support, apex;
};

struct Rosette {
    float d; float along; float leaf; float rim;
    float age; vec2 uv; float thick; float margin; float tip; float side;
    vec3 tAlong; vec3 tAcross; vec3 tNormal;
    float part; float dried; float gap; float height; float thickRel;
};

struct SucculentRosetteLeaf {
    vec3 P;
    vec2 dir;
    float phi, cphi, sphi;
    float croll, sroll;
    float L, R, rb, Lc, Lt, rt, mu;
    float TU, TL, rm, kappa, cup, sig;
    float age, dried, k;
    vec3 C; float Rb;
};

const float succulentRosette_bakePhi34[34] = float[34](1.28669, 1.07571, 0.96879, 0.88953, 0.80760, 0.72425, 0.66909, 0.62036, 0.55628, 0.51969, 0.45418, 0.40010, 0.35119, 0.31245, 0.26354, 0.20928, 0.16466, 0.12914, 0.09701, 0.04721, 0.01133, -0.03151, -0.07613, -0.09077, -0.13504, -0.16574, -0.13843, -0.11362, -0.03722, 0.00008, 0.00008, 0.00008, 0.00008, -0.04740);

const float succulentRosette_bakeDy34[34] = float[34](0.00001, 0.00001, 0.00001, 0.02940, 0.03938, 0.03557, 0.04761, 0.05180, 0.05611, 0.06042, 0.05982, 0.05801, 0.07646, 0.03964, 0.08326, 0.05218, 0.06127, 0.06432, 0.06215, 0.05892, 0.07750, 0.02462, 0.08229, 0.04702, 0.05313, 0.05111, 0.05237, 0.04254, 0.00001, 0.00001, 0.00001, 0.00001, 0.00001, 0.00001);

const float succulentRosette_bakePhi19[19] = float[19](1.28669, 0.98271, 0.82795, 0.70979, 0.59394, 0.47988, 0.39670, 0.32138, 0.23249, 0.16037, 0.08380, 0.00812, -0.06186, -0.12076, -0.14914, -0.08310, 0.00008, 0.00008, -0.04882);

const float succulentRosette_bakeDy19[19] = float[19](0.00001, 0.00001, 0.00001, 0.00001, 0.00001, 0.00001, 0.00001, 0.00001, 0.00001, 0.00001, 0.00796, 0.01829, 0.00001, 0.00001, 0.00001, 0.00001, 0.00001, 0.00001, 0.00001);

const vec4 succulentRosette_bakeSph34[34] = vec4[34](vec4(0.0112, 0.2681, 0.0020, 0.1293), vec4(-0.0357, 0.2830, -0.0351, 0.1492), vec4(0.0048, 0.2921, 0.0714, 0.1711), vec4(0.0526, 0.3262, -0.0729, 0.1880), vec4(-0.1058, 0.3375, 0.0243, 0.2021), vec4(0.1052, 0.3296, 0.0690, 0.2093), vec4(-0.0375, 0.3402, -0.1359, 0.2209), vec4(-0.0694, 0.3396, 0.1374, 0.2270), vec4(0.1599, 0.3385, -0.0559, 0.2358), vec4(-0.1735, 0.3439, -0.0662, 0.2546), vec4(0.0864, 0.3376, 0.1841, 0.2678), vec4(0.0683, 0.3240, -0.2009, 0.2707), vec4(-0.1960, 0.3330, 0.1052, 0.2788), vec4(0.2254, 0.2871, 0.0521, 0.2860), vec4(-0.1414, 0.3239, -0.2032, 0.3055), vec4(-0.0312, 0.2782, 0.2538, 0.3082), vec4(0.2012, 0.2757, -0.1743, 0.3179), vec4(-0.2749, 0.2676, -0.0117, 0.3262), vec4(0.1994, 0.2537, 0.1980, 0.3302), vec4(-0.0198, 0.2357, -0.2904, 0.3393), vec4(-0.1954, 0.2430, 0.2330, 0.3555), vec4(0.2994, 0.1724, -0.0466, 0.3482), vec4(-0.2537, 0.2149, -0.1837, 0.3601), vec4(0.0702, 0.1714, 0.3187, 0.3788), vec4(0.1684, 0.1604, -0.2900, 0.3898), vec4(-0.3196, 0.1434, 0.1096, 0.3918), vec4(0.3101, 0.1447, 0.1486, 0.4012), vec4(-0.1338, 0.1333, -0.3111, 0.3932), vec4(-0.1160, 0.1052, 0.3319, 0.4172), vec4(0.3029, 0.1051, -0.1540, 0.4003), vec4(-0.3400, 0.1002, -0.0925, 0.4188), vec4(0.1930, 0.0920, 0.2914, 0.4131), vec4(0.0501, 0.0694, -0.3270, 0.3669), vec4(-0.2447, 0.0315, 0.1949, 0.3073));

const vec4 succulentRosette_bakeSph19[19] = vec4[19](vec4(0.0112, 0.2681, 0.0020, 0.1293), vec4(-0.0486, 0.2875, -0.0472, 0.1622), vec4(0.0075, 0.2958, 0.1021, 0.1942), vec4(0.0789, 0.2968, -0.1075, 0.2199), vec4(-0.1602, 0.2919, 0.0352, 0.2418), vec4(0.1606, 0.2789, 0.1041, 0.2550), vec4(-0.0570, 0.2667, -0.2057, 0.2729), vec4(-0.1041, 0.2489, 0.2041, 0.2839), vec4(0.2334, 0.2285, -0.0825, 0.2978), vec4(-0.2525, 0.2121, -0.0977, 0.3242), vec4(0.1228, 0.1978, 0.2630, 0.3436), vec4(0.0954, 0.1806, -0.2852, 0.3493), vec4(-0.2756, 0.1360, 0.1496, 0.3617), vec4(0.3158, 0.1105, 0.0727, 0.3727), vec4(-0.1960, 0.0922, -0.2815, 0.3999), vec4(-0.0421, 0.0957, 0.3428, 0.4049), vec4(0.2629, 0.1042, -0.2272, 0.4120), vec4(-0.3328, 0.0753, -0.0170, 0.3713), vec4(0.2199, 0.0312, 0.2178, 0.3027));

struct SucculentRosetteLook {
    vec3 albedo;
    float rough;
    float bloom;
    float pigment;
    float rubbed;
    vec3 transTint;
};

const vec3 specimenEye = vec3(1.2, 1.64, 1.53), specimenTarget = vec3(0.0, 0.29, 0.0);

const float specimenRadius = 1.23, specimenFloor = -0.05;

const float specimenGloss = 38.0, specimenSpecular = 0.2;

uniform vec2 uResolution;

struct GalleryState {
    float succulentRosette_cachePhi[40];
    float succulentRosette_cacheDy[40];
    vec4 succulentRosette_cacheDir[40];
    vec4 succulentRosette_cacheSph[40];
    vec3 succulentRosette_cacheP[40];
    vec4 succulentRosette_cacheBox[40];
    vec2 succulentRosette_cacheBoxW[40];
    vec4 succulentRosette_cacheRot[40];
    vec4 succulentRosette_cacheKey;
    vec4 galleryPixel;
    vec4 fragColor;
};

SucculentRosetteSpec succulentRosetteSpec() {
    return SucculentRosetteSpec(137.508, 0.,
                                .56, .26, .23, .66, .06, .05, .095, .22, .45, .35, .75,
                                74., -25., .6,
                                .12, .22, .03, 0., 1., .006,
                                .5, 9., 1.3, .02, 3.,
                                1., .6, .8, .6, .8, 0., 2., .34);
}

float smin(float a, float b, float k) { float h = max(k - abs(a - b), 0.) / k; return min(a, b) - h * h * k * .25; }

vec2 succulentRosette_specKey(SucculentRosetteSpec s) {
    return vec2(s.divergence + s.rotation * 1.7 + s.leafLength * 31. + s.youngLength * 7. + s.width * 13. + s.widest * 5.
                + s.petiole * 11. + s.mucro * 3. + s.thickness * 41. + s.margin * 9. + s.cup * 17. + s.apex * 2.3,
                s.elevYoung * 1.3 + s.elevOld * 2.9 + s.elevCurve * 19. + s.stemRadius * 23. + s.stemHeight * 29.
                + s.stemLow * 37. + s.ground * 43. + s.bear * 3.1 + s.clearance * 97. + s.vary * 5.3 + s.twist * .7
                + s.dried * 6.1 + s.seed * 8.3);
}

bool succulentRosette_isBaked(int N, float curl, SucculentRosetteSpec s) {
    return s.support > 1.5 && (N == 34 || N == 19) && abs(curl - .69) < 1e-4
        && all(lessThan(abs(succulentRosette_specKey(s) - succulentRosette_specKey(succulentRosetteSpec())), vec2(1e-4)));
}

float hash11(float p) { p = fract(p * .1031); p *= p + 33.33; p *= p + p; return fract(p); }

float sat(float x) { return clamp(x, 0., 1.); }

float succulentRosette_contactPhi(float hp, float kappa, float L) {
    hp = max(hp, 0.);
    float s;
    if (hp < .5 * kappa * L * L) {
        float A = 2. * kappa * hp, A2 = A * A;
        s = -sqrt(max(.5 * (-A2 + sqrt(A2 * A2 + 4. * A2)), 0.));
    } else {
        s = clamp(-(hp + .5 * kappa * L * L) / max(L, 1e-4), -.99, .99);
        float c = sqrt(1. - s * s);
        float f = hp + L * s + .5 * kappa * L * L * c;
        float df = L - .5 * kappa * L * L * s / max(c, 1e-3);
        s = clamp(s - f / df, -.99, .99);
    }
    return asin(clamp(s, -.99, .99));
}

vec4 succulentRosette_dims(int k, int N, SucculentRosetteSpec s) {
    float fk = float(k), a = N > 1 ? fk / float(N - 1) : 1.;
    float vr = sat(s.vary);
    float h1 = hash11(fk * 1.731 + s.seed * 7.13), h2 = hash11(fk * 2.917 + s.seed * 3.71 + 11.);
    float dried = sat(s.dried - float(N - 1 - k));
    float th = radians(s.rotation - fk * s.divergence + vr * 4. * (h1 - .5));
    float L = s.leafLength * mix(s.youngLength, 1., pow(a, .8)) * (1. - .1 * smoothstep(.85, 1., a));
    L *= (1. + .12 * vr * (h2 - .5)) * (1. - .12 * dried);
    return vec4(max(L, 1e-3), a, dried, th);
}

void succulentRosette_shape(inout SucculentRosetteLeaf f, float curl, SucculentRosetteSpec s) {
    float a = f.age;
    f.R = max(s.width * f.L, 1e-3);
    f.rb = clamp(s.petiole, .02, .9 * s.width) * f.L;
    f.Lc = clamp(s.widest, .3, .9) * f.L;
    float T = s.thickness * f.L * (1. + .35 * (1. - a)) * (1. - .55 * f.dried);
    f.rm = max(clamp(s.margin, .05, .5) * T, 1e-4);
    f.TU = .42 * T; f.TL = .58 * T;
    f.mu = sat(s.mucro) * f.L;
    f.rt = max(clamp(s.apex, .05, .7) * f.R, 1.6 * f.rm);
    f.Lt = max(f.L - f.mu - f.rt, f.Lc + (f.R - f.rt) * 1.08 + 1e-4);
    f.sig = .75 * f.R;
    float lift = sat(curl) * (.2 + .32 * (1. - a)) * (1. - .7 * f.dried);
    f.kappa = 2. * lift / f.L;
    f.cup = max(s.cup, 0.) * (.25 + .45 * (1. - a)) * (1. - 1.3 * f.dried);
}

SucculentRosetteLeaf succulentRosette_place(int k, int N, float curl, SucculentRosetteSpec s) {
    SucculentRosetteLeaf f;
    vec4 dm = succulentRosette_dims(k, N, s);
    float fk = float(k), a = dm.y;
    float h3 = hash11(fk * .613 + s.seed * 5.37 + 23.), h4 = hash11(fk * 4.21 + s.seed * 1.93 + 37.);
    float vr = sat(s.vary);
    f.k = fk; f.age = a;
    f.dried = dm.z;
    f.dir = vec2(cos(dm.w), sin(dm.w));
    f.L = dm.x;
    succulentRosette_shape(f, curl, s);
    float ins = sqrt(sat(a / .3));
    float rs = max(s.stemRadius, .01);
    f.P = vec3(rs * (.2 + .55 * ins) * f.dir.x,
               mix(s.stemHeight, min(s.stemLow, s.stemHeight), pow(a, .9)) - .25 * rs * (1. - ins),
               rs * (.2 + .55 * ins) * f.dir.y);
    float phi = radians(mix(s.elevYoung, s.elevOld, pow(a, max(s.elevCurve, .1))) + vr * 3. * (h3 - .5));
    phi -= .25 * f.dried;
    if (s.bear > .5) {
        float hp = f.P.y - s.ground - (1.25 * f.TL + f.rm) - s.clearance;
        phi = max(phi, succulentRosette_contactPhi(hp, f.kappa, f.L));
    }
    f.phi = clamp(phi, -1.2, 1.5);
    f.cphi = cos(f.phi); f.sphi = sin(f.phi);
    float roll = radians(s.twist) * vr * (h4 - .5) * 2.;
    f.croll = cos(roll); f.sroll = sin(roll);
    return f;
}

float succulentRosette_halfW(float u, SucculentRosetteLeaf f) {
    if (u < f.Lc) return mix(f.rb, f.R, sat(u / f.Lc));
    float t = sat((u - f.Lc) / max(f.L - f.Lc, 1e-4));
    return max(f.R * sqrt(max(1. - t * t, 0.)), mix(f.R, f.rt, sat((u - f.Lc) / max(f.Lt - f.Lc, 1e-4))) * step(u, f.Lt + f.rt));
}

vec2 succulentRosette_faces(SucculentRosetteLeaf f, float u, float inset) {
    float ramp = smoothstep(0., f.Lc, u);
    float rm = mix(max(f.rm, min(.45 * (f.TU + f.TL) * 1.25, .85 * f.rb)), f.rm, ramp);
    float sig = max(mix(f.rb * 1.05, f.sig, ramp), 2. * rm);
    float q = sat((inset - rm) / sig);
    float tn = sat(u / f.L), Tf = mix(1.25, .7, tn * tn * (3. - 2. * tn));
    float wr = 1. + .45 * f.dried;
    return vec2(max(f.TU * Tf - rm, 0.) * (1. - (1. - q) * (1. - q) * (1. - q)) * wr + rm,
                max(f.TL * Tf - rm, 0.) * q * (2. - q) * wr + rm);
}

float succulentRosette_topAt(vec2 xz, SucculentRosetteLeaf j) {
    vec2 d = xz - j.P.xz;
    float x = dot(d, j.dir), z = -d.x * j.dir.y + d.y * j.dir.x;
    float c = max(j.cphi, .2);
    float u = x / c, v = z / j.croll, w = 0., W = 0.;
    for (int i = 0; i < 2; i++) {
        W = succulentRosette_halfW(clamp(u, 0., j.L), j);
        float uc = clamp(u, 0., j.L), vc = clamp(v, -W, W);
        float tl = .5 * j.kappa * uc * uc + j.cup * vc * vc / j.R + succulentRosette_faces(j, uc, W - abs(vc)).x;
        w = -j.sroll * vc + j.croll * tl;
        u = (x + w * j.sphi) / c;
        v = (z - j.sroll * tl) / j.croll;
    }
    W = succulentRosette_halfW(clamp(u, 0., j.L), j);
    if (u < 0. || u > j.L || abs(v) > W) return -1e3;
    return j.P.y + u * j.sphi + w * j.cphi;
}

vec2 succulentRosette_under(SucculentRosetteLeaf f, float u, float v) {
    float W = succulentRosette_halfW(u, f);
    float wl = .5 * f.kappa * u * u + f.cup * v * v / f.R - succulentRosette_faces(f, u, W - abs(v)).y;
    return vec2(f.croll * v + f.sroll * wl, -f.sroll * v + f.croll * wl);
}

float succulentRosette_needPhi(SucculentRosetteLeaf f, float u, float B, float Y0) {
    float D = Y0 - f.P.y, M = sqrt(u * u + B * B);
    return asin(clamp(D / max(M, 1e-5), -1., 1.)) - atan(B, u);
}

vec4 succulentRosette_sphere(SucculentRosetteLeaf f) {
    float T = f.TU + f.TL;
    float mr = .5 * f.kappa * f.L * f.L + abs(f.cup) * f.R;
    vec3 cl = vec3(.5 * f.L, 0., .5 * mr);
    float rad = length(vec3(.5 * f.L + f.rb, f.R, .5 * mr)) + 1.6 * T + f.rm + .002;
    vec2 vw = vec2(f.croll * cl.y + f.sroll * cl.z, -f.sroll * cl.y + f.croll * cl.z);
    float xr = cl.x * f.cphi - vw.y * f.sphi, yr = cl.x * f.sphi + vw.y * f.cphi;
    return vec4(f.P + vec3(xr * f.dir.x - vw.x * f.dir.y, yr, xr * f.dir.y + vw.x * f.dir.x), rad);
}

float succulentRosette_halfAngle(SucculentRosetteLeaf f, float phi) {
    float ri = max(length(f.P.xz), 1e-3), c = cos(clamp(phi + .35, -1.4, 1.4));
    return max(atan(f.R, ri + .8 * f.Lc * c), atan(f.rb + f.rm, ri));
}

SucculentRosetteLeaf succulentRosette_leaf(inout GalleryState invocation, int k, int N, float curl, SucculentRosetteSpec s) {
    SucculentRosetteLeaf f;
    vec4 cd = invocation.succulentRosette_cacheDir[k], rot = invocation.succulentRosette_cacheRot[k], sph = invocation.succulentRosette_cacheSph[k];
    f.k = float(k); f.age = N > 1 ? float(k) / float(N - 1) : 1.;
    f.dried = sat(s.dried - float(N - 1 - k));
    f.dir = cd.xy; f.L = cd.z;
    succulentRosette_shape(f, curl, s);
    f.P = invocation.succulentRosette_cacheP[k];
    f.cphi = rot.x; f.sphi = rot.y; f.croll = rot.z; f.sroll = rot.w;
    f.phi = invocation.succulentRosette_cachePhi[k];
    f.C = sph.xyz; f.Rb = sph.w;
    return f;
}

void succulentRosette_prepare(inout GalleryState invocation, int N, float curl, SucculentRosetteSpec s) {
    vec2 sk = succulentRosette_specKey(s);
    vec4 key = vec4(float(N) + 64. * s.support, curl, sk);
    if (key == invocation.succulentRosette_cacheKey) return;
    invocation.succulentRosette_cacheKey = key;
    bool baked = s.support > 1.5 && (N == 34 || N == 19) && abs(curl - .69) < 1e-4
                 && all(lessThan(abs(sk - succulentRosette_specKey(succulentRosetteSpec())), vec2(1e-4)));
    for (int k = 40 - 1; k >= 0; k--) {
        if (k >= N) continue;
        SucculentRosetteLeaf f = succulentRosette_place(k, N, curl, s);
        float phi = f.phi, y0 = f.P.y;
        float ha = succulentRosette_halfAngle(f, phi);
        if (baked) {
            phi = N == 34 ? succulentRosette_bakePhi34[k] : succulentRosette_bakePhi19[k];
            f.P.y += N == 34 ? succulentRosette_bakeDy34[k] : succulentRosette_bakeDy19[k];
        } else if (s.support > .5) {
            for (int it = 0; it < 2; it++) {
                float need = -2., raise = 0.;
                float cp = cos(phi), sp = sin(phi);
                vec4 smp[14];
                for (int m = 0; m < 14; m++) {
                    vec2 sm = m < 2 ? vec2(.35 + .35 * float(m), 0.)
                            : m < 4 ? vec2(.55, m == 2 ? .97 : -.97)
                            : m < 6 ? vec2(m == 4 ? .06 : .2, 0.)
                            : m < 8 ? vec2(.1, m == 6 ? .6 : -.6)
                            : vec2(.1 + .07 * float((m - 8) / 2), m % 2 == 0 ? .97 : -.97);
                    float u = f.L * sm.x, v = sm.y * succulentRosette_halfW(u, f);
                    vec2 zw = succulentRosette_under(f, u, v);
                    smp[m] = vec4(f.P.xz + f.dir * (u * cp - zw.y * sp) + vec2(-f.dir.y, f.dir.x) * zw.x, u, zw.y);
                }
                for (int jj = 1; jj <= 30; jj++) {
                    int kj = k + jj;
                    if (kj >= N) break;
                    vec4 cd = invocation.succulentRosette_cacheDir[kj];
                    if (dot(f.dir, cd.xy) < cos(min(ha + cd.w + .04, 3.14))) continue;
                    float yTop = invocation.succulentRosette_cacheBox[kj].w;
                    SucculentRosetteLeaf j = succulentRosette_leaf(invocation, kj, N, curl, s);
                    for (int m = 0; m < 14; m++) {
                        vec4 sm = smp[m];
                        float ys = f.P.y + sm.z * sp + sm.w * cp, mg = m < 4 ? s.clearance : s.clearance + 1.5 * f.rm;
                        if (ys - mg >= yTop) continue;
                        vec2 dd = sm.xy - j.P.xz;
                        float xj = dot(dd, j.dir), zj = -dd.x * j.dir.y + dd.y * j.dir.x;
                        if (abs(zj) > 1.1 * j.R + .3 * abs(j.sroll) * j.L || xj < -j.rb - .05 || xj > j.L + .05) continue;
                        float Y = succulentRosette_topAt(sm.xy, j);
                        if (Y + mg <= ys) continue;
                        if (m < 4) need = max(need, succulentRosette_needPhi(f, sm.z, sm.w, Y + mg));
                        else raise = max(raise, Y + mg - ys);
                    }
                }
                f.P.y = min(f.P.y + max(raise, 0.), max(s.stemHeight, y0));
                if (need <= phi + 1e-4 && raise <= 1e-5) break;
                phi = clamp(max(phi, need), -1.2, 1.5);
            }
        }
        invocation.succulentRosette_cachePhi[k] = phi;
        invocation.succulentRosette_cacheDy[k] = f.P.y - y0;
        f.phi = phi; f.cphi = cos(phi); f.sphi = sin(phi);
        invocation.succulentRosette_cacheDir[k] = vec4(f.dir, f.L, succulentRosette_halfAngle(f, phi));
        invocation.succulentRosette_cacheSph[k] = succulentRosette_sphere(f);
        {
            float wr = 1. + .45 * f.dried, rmB = max(f.rm, min(.45 * (f.TU + f.TL) * 1.25, .85 * f.rb));
            float mHi = .5 * f.kappa * f.L * f.L + max(f.cup, 0.) * f.R, mLo = min(f.cup, 0.) * f.R;
            vec4 bx = vec4(-f.rb - .002, f.L + .002, f.R + .002, 0.);
            vec2 bw = vec2(mLo - 1.25 * f.TL * wr - rmB - .002, mHi + 1.25 * f.TU * wr + rmB + .002);
            bx.w = f.P.y + max(bx.x * f.sphi, bx.y * f.sphi) + f.cphi * (abs(f.sroll) * bx.z + f.croll * bw.y);
            invocation.succulentRosette_cacheBox[k] = bx;
            invocation.succulentRosette_cacheBoxW[k] = bw;
        }
        invocation.succulentRosette_cacheP[k] = f.P;
        invocation.succulentRosette_cacheRot[k] = vec4(f.cphi, f.sphi, f.croll, f.sroll);
    }
}

float succulentRosette_extent(SucculentRosetteSpec s) {
    return s.leafLength * 1.15 + s.stemRadius + .05;
}

SucculentRosetteLeaf succulentRosette_leafBaked(int k, int N, float curl, SucculentRosetteSpec s) {
    SucculentRosetteLeaf f = succulentRosette_place(k, N, curl, s);
    f.phi = N == 34 ? succulentRosette_bakePhi34[k] : succulentRosette_bakePhi19[k];
    f.cphi = cos(f.phi); f.sphi = sin(f.phi);
    f.P.y += N == 34 ? succulentRosette_bakeDy34[k] : succulentRosette_bakeDy19[k];
    vec4 sph = N == 34 ? succulentRosette_bakeSph34[k] : succulentRosette_bakeSph19[k];
    f.C = sph.xyz; f.Rb = sph.w;
    return f;
}

vec3 succulentRosette_local(vec3 q, SucculentRosetteLeaf f) {
    q -= f.P;
    float x = q.x * f.dir.x + q.z * f.dir.y, z = -q.x * f.dir.y + q.z * f.dir.x;
    float u = x * f.cphi + q.y * f.sphi, w = -x * f.sphi + q.y * f.cphi;
    return vec3(u, f.croll * z - f.sroll * w, f.sroll * z + f.croll * w);
}

float taperedDiscDistance(vec2 p, float span, float startRadius, float endRadius) {
    float rise = endRadius - startRadius;
    if (span <= abs(rise)) {
        return rise > 0. ? length(p - vec2(0., span)) - endRadius : length(p) - startRadius;
    }
    float tangentLength = sqrt((span - rise) * (span + rise));
    float centerY = clamp(p.y + abs(p.x) * rise / tangentLength, 0., span);
    return length(vec2(p.x, p.y - centerY)) - mix(startRadius, endRadius, centerY / span);
}

float succulentRosette_ucap(vec2 p, float r1, float r2, float h) {
    return taperedDiscDistance(p, h, r1, r2);
}

float succulentRosette_body(vec3 l, SucculentRosetteLeaf f, SucculentRosetteSpec s,
                            out float d2o, out float zo, out float hU, out float hL, out float rmo) {
    float u = l.x, v = l.y;
    float dA = succulentRosette_ucap(vec2(v, u), f.rb, f.R, f.Lc);
    float dB = succulentRosette_ucap(vec2(v, u - f.Lc), f.R, f.rt, f.Lt - f.Lc);
    float d2 = min(dA, dB);
    if (f.mu > 1e-4) {
        float u0 = f.Lt + .4 * f.rt, r0 = min(.6 * f.rt, 2.4 * f.rm), r1 = 1.15 * f.rm;
        float hm = max(f.L - r1 - u0, (r0 - r1) * 1.05 + 1e-4);
        float dM = succulentRosette_ucap(vec2(v, u - u0), r0, r1, hm);
        d2 = smin(d2, dM, .3 * f.mu + 1e-4);
    }
    d2o = d2;
    float ramp = smoothstep(0., f.Lc, u);
    float rmB = max(f.rm, min(.45 * (f.TU + f.TL) * 1.25, .85 * f.rb));
    float rm = mix(rmB, f.rm, ramp);
    float e = d2 + rm;
    float sig = max(mix(f.rb * 1.05, f.sig, ramp), 2. * rm);
    float q = sat(-e / sig);
    float tn = sat(u / f.L);
    float Tf = mix(1.25, .7, tn * tn * (3. - 2. * tn));
    float shU = 1. - (1. - q) * (1. - q) * (1. - q);
    float shL = mix(q * (2. - q), q, sat(s.keel));
    float wr = 0.;
    if (f.dried > 0.) wr = .45 * f.dried * sin(u * 6.2832 * 9. / f.L + 1.7 * sin(v * 9. / f.R));
    float cU = max(f.TU * Tf - rm, 0.), cL = max(f.TL * Tf - rm, 0.);
    hU = cU * shU * (1. + wr);
    hL = cL * shL * (1. - .6 * wr);
    float ch = sat(s.channel) * f.TU * Tf * exp(-(v * v) / (.03 * f.R * f.R + 1e-8)) * (1. - .6 * tn);
    hU = max(hU - ch * q, 0.);
    float uc = clamp(u, 0., f.L), vc = clamp(v, -f.R, f.R);
    float m = .5 * f.kappa * uc * uc + f.cup * vc * vc / f.R;
    float z = l.z - m;
    zo = z;
    float zz = max(z - hU, -z - hL);
    float dC = length(max(vec2(e, zz), 0.)) + min(max(e, zz), 0.) - rm;
    rmo = rm;
    float gm = length(vec2(f.kappa * uc, 2. * f.cup * vc / f.R));
    float tmax = max(f.TU, f.TL) * 1.25;
    float gh = 1.35 * (3. * cU + 2. * cL) / sig
             + 1.5 * tmax / f.L + 1.5 * (rmB - f.rm) / max(f.Lc, 1e-3)
             + sat(s.channel) * f.TU * 2.4 / max(.17 * f.R, 1e-4)
             + f.dried * .45 * tmax * (6.2832 * 9. / f.L + 15. / f.R);
    float G = gm + gh;
    return dC * 2. / (G + sqrt(G * G + 4.));
}

float succulentRosette_stem(vec3 q, SucculentRosetteSpec s) {
    float rs = max(s.stemRadius, .01);
    float top = s.stemHeight, bot = s.ground - .12;
    float r = rs * (1.05 - .2 * sat((q.y - bot) / max(top - bot, 1e-3)));
    float rr = .45 * r;
    vec2 w = vec2(length(q.xz) - (r - rr), q.y - (top - rr));
    float d = length(max(w, 0.)) + min(max(w.x, w.y), 0.) - rr;
    return max(d, bot - q.y);
}

float succulentRosette_scan(inout GalleryState invocation, vec3 q, float curl, int N, SucculentRosetteSpec s, bool baked,
                            out int bestK, out float dStem, out float second) {
    dStem = succulentRosette_stem(q, s);
    float best = 1e3;
    second = 1e3;
    bestK = -1;
    bool track = s.trackGap > .5;
    for (int k = 40 - 1; k >= 0; k--) {
        if (k >= N) continue;
        float thr = track ? second : min(best, dStem + s.fillet);
        if (baked) {
            vec4 sb = N == 34 ? succulentRosette_bakeSph34[k] : succulentRosette_bakeSph19[k];
            if (length(q - sb.xyz) - sb.w >= thr) continue;
            SucculentRosetteLeaf fb = succulentRosette_leafBaked(k, N, curl, s);
            float e1, e2, e3, e4, e5;
            float db = succulentRosette_body(succulentRosette_local(q, fb), fb, s, e1, e2, e3, e4, e5);
            if (db < best) { second = best; best = db; bestK = k; }
            else if (db < second) second = db;
            continue;
        }
        vec4 cd = invocation.succulentRosette_cacheDir[k], rot = invocation.succulentRosette_cacheRot[k], bx = invocation.succulentRosette_cacheBox[k];
        vec2 bw = invocation.succulentRosette_cacheBoxW[k];
        vec3 r = q - invocation.succulentRosette_cacheP[k];
        float x = r.x * cd.x + r.z * cd.y, z = -r.x * cd.y + r.z * cd.x;
        float u = x * rot.x + r.y * rot.y, w0 = -x * rot.y + r.y * rot.x;
        vec3 l = vec3(u, rot.z * z - rot.w * w0, rot.w * z + rot.z * w0);
        vec3 bq = abs(l - vec3(.5 * (bx.x + bx.y), 0., .5 * (bw.x + bw.y))) - vec3(.5 * (bx.y - bx.x), bx.z, .5 * (bw.y - bw.x));
        float lb = length(max(bq, 0.)) + min(max(bq.x, max(bq.y, bq.z)), 0.);
        if (lb >= thr) continue;
        float d1, d2, d3, d4, d5;
        float d = succulentRosette_body(l, succulentRosette_leaf(invocation, k, N, curl, s), s, d1, d2, d3, d4, d5);
        if (d < best) { second = best; best = d; bestK = k; }
        else if (d < second) second = d;
    }
    return best;
}

float succulentRosetteDist(inout GalleryState invocation, vec3 p, float spread, float curl, int leaves, SucculentRosetteSpec s) {
    float sp = max(spread, 1e-3);
    vec3 q = p / sp;
    int N = clamp(leaves, 1, 40);
    float ext = succulentRosette_extent(s);
    float top = s.stemHeight + s.leafLength * 1.1;
    float bnd = max(length(q.xz) - ext, max(s.ground - .15 - q.y, q.y - top));
    if (bnd > .1) return bnd * sp;
    bool baked = succulentRosette_isBaked(N, curl, s);
    if (!baked) succulentRosette_prepare(invocation, N, curl, s);
    int bk; float ds, sec;
    float dl = succulentRosette_scan(invocation, q, curl, N, s, baked, bk, ds, sec);
    return smin(dl, ds, max(s.fillet, 1e-4)) * sp;
}

float specimenDistance(inout GalleryState invocation, vec3 p) { return succulentRosetteDist(invocation, p,.83,.69,34,succulentRosetteSpec()); }

Rosette succulentRosette(inout GalleryState invocation, vec3 p, float spread, float curl, int leaves, SucculentRosetteSpec s) {
    float sp = max(spread, 1e-3);
    vec3 q = p / sp;
    int N = clamp(leaves, 1, 40);
    Rosette r;
    r.along = 0.; r.leaf = 0.; r.rim = 0.; r.age = 0.; r.uv = vec2(0); r.thick = 0.; r.margin = 0.;
    r.tip = 0.; r.side = 0.; r.tAlong = vec3(0, 1, 0); r.tAcross = vec3(1, 0, 0); r.tNormal = vec3(0, 0, 1);
    r.part = 1.; r.dried = 0.; r.gap = 1e3; r.height = (q.y - s.ground) * sp; r.thickRel = 0.;
    float ext = succulentRosette_extent(s);
    float top = s.stemHeight + s.leafLength * 1.1;
    float bnd = max(length(q.xz) - ext, max(s.ground - .15 - q.y, q.y - top));
    if (bnd > .1) { r.d = bnd * sp; return r; }
    bool baked = succulentRosette_isBaked(N, curl, s);
    if (!baked) succulentRosette_prepare(invocation, N, curl, s);
    int bk; float ds, sec;
    float dl = succulentRosette_scan(invocation, q, curl, N, s, baked, bk, ds, sec);
    r.d = smin(dl, ds, max(s.fillet, 1e-4)) * sp;
    if (s.trackGap > .5) r.gap = sec * sp;
    if (bk < 0 || ds < dl - .25 * s.fillet) return r;
    SucculentRosetteLeaf f;
    if (baked) f = succulentRosette_leafBaked(bk, N, curl, s);
    else f = succulentRosette_leaf(invocation, bk, N, curl, s);
    vec3 l = succulentRosette_local(q, f);
    float d2, z, hU, hL, rmL;
    succulentRosette_body(l, f, s, d2, z, hU, hL, rmL);
    r.part = 0.;
    r.leaf = f.k; r.age = f.age; r.dried = f.dried;
    r.along = sat(l.x / f.L);
    r.rim = abs(l.y) / f.R;
    r.uv = l.xy / f.L;
    r.thick = (hU + hL + 2. * rmL) * sp;
    r.thickRel = (hU + hL + 2. * rmL) / max(s.thickness * s.leafLength, 1e-5);
    r.margin = max(-d2, 0.) * sp;
    r.tip = exp(-length(vec2(l.x - f.L, l.y)) / (.18 * f.L));
    r.side = clamp(z / max(.5 * (hU + hL) + f.rm, 1e-4), -1., 1.);
    float uc = clamp(l.x, 0., f.L), vc = clamp(l.y, -f.R, f.R);
    vec3 tu = normalize(vec3(1., 0., f.kappa * uc)), tv = normalize(vec3(0., 1., 2. * f.cup * vc / f.R));
    vec3 tn = normalize(cross(tu, tv));
    vec3 X = vec3(f.dir.x * f.cphi, f.sphi, f.dir.y * f.cphi);
    vec3 W0 = vec3(-f.dir.x * f.sphi, f.cphi, -f.dir.y * f.sphi);
    vec3 V0 = vec3(-f.dir.y, 0., f.dir.x);
    vec3 Vr = f.croll * V0 + f.sroll * W0, Wr = -f.sroll * V0 + f.croll * W0;
    r.tAlong = normalize(tu.x * X + tu.y * Vr + tu.z * Wr);
    r.tAcross = normalize(tv.x * X + tv.y * Vr + tv.z * Wr);
    r.tNormal = normalize(tn.x * X + tn.y * Vr + tn.z * Wr);
    return r;
}

Rosette succulentRosette(inout GalleryState invocation, vec3 p, float spread, float curl, int leaves) {
    return succulentRosette(invocation, p, spread, curl, leaves, succulentRosetteSpec());
}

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

float fallstep(float lo, float hi, float x) { return 1. - smoothstep(lo, hi, x); }

mat2 rot2(float a) { float c = cos(a), s = sin(a); return mat2(vec2(c, s), vec2(-s, c)); }

float succulentRosette_print(vec2 uv, float k, float seed) {
    vec2 c = vec2(.55 + .2 * hash11(k * 3.1 + seed), (hash11(k * 5.3 + seed + 2.) - .5) * .25);
    vec2 d = (uv - c) * vec2(1., 1.35);
    d = rot2(hash11(k + seed * 1.3) * 3.) * d;
    float r = length(d);
    float spot = fallstep(.06, .12, r) * (.75 + .25 * vnoise(d * 40.));
    float ph = r * 700. + 3. * d.x;
    float ridges = .5 + .5 * sin(ph) * sat(1.2 - .6 * fwidth(ph));
    return spot * mix(.6, 1., ridges);
}

SucculentRosetteLook succulentRosetteLook(Rosette r, vec3 p, SucculentRosetteSpec s) {
    SucculentRosetteLook o;
    float a = r.age;
    if (r.part > .5) {
        float ring = .5 + .5 * sin(r.height * 260.);
        o.albedo = mix(vec3(.40, .35, .26), vec3(.52, .47, .36), ring) * (.85 + .3 * vnoise(p * 90.));
        o.rough = .85; o.bloom = 0.; o.pigment = 0.; o.rubbed = 0.; o.transTint = vec3(0);
        return o;
    }
    float thickN = r.thickRel;
    float y = 1. - a;
    vec3 tissue = mix(vec3(.30, .46, .44), vec3(.50, .64, .60), y * y);
    tissue = mix(tissue, vec3(.50, .44, .52), .3 * sat(s.sun) * a * a * step(0., r.side));
    tissue = mix(tissue, vec3(.66, .74, .66), fallstep(.0, .35, r.along) * .5);
    float thin = fallstep(.28, .75, thickN);
    float edge = max(smoothstep(.72, 1., r.rim), sat(r.tip * 1.3));
    float pig = sat(s.pigment) * sat(thin * (.55 + .45 * edge) * (.35 + .65 * sat(r.tip * 1.4)) * (.45 + .55 * mix(a, 1., sat(s.sun) * a)) * 1.6);
    pig = max(pig, sat(s.pigment) * sat(s.sun) * a * a * .35 * smoothstep(.4, 1., r.along));
    vec3 red = mix(vec3(.80, .36, .40), vec3(.62, .17, .22), sat(r.tip * 1.5));
    tissue = mix(tissue, red, pig);
    float bl = sat(s.bloom) * (.66 + .34 * y) * (1. - .3 * sat(s.sun) * a);
    float high = smoothstep(.75, 1.05, r.rim) * .5 + smoothstep(.75, 1., r.along) * .3;
    float prints = 0.;
    if (a > .55 && hash11(r.leaf * 7.7 + s.seed) > .45 && r.side > 0.) prints = succulentRosette_print(r.uv, r.leaf, s.seed);
    float rub = sat(s.rub) * sat(a * 1.3 - .25) * sat(high * .8 + prints + .35 * smoothstep(.6, .8, vnoise(p * 30.)) * a);
    bl *= 1. - .85 * rub;
    bl *= mix(.85, 1., step(0., r.side));
    vec3 farina = vec3(.78, .85, .88);
    vec3 col = mix(tissue * (1. - .12 * rub), farina, (.58 + .17 * y) * bl * (1. - .45 * pig));
    col *= .93 + .1 * vnoise(p * 140.);
    col = mix(col, vec3(.55, .44, .31) * (.8 + .25 * vnoise(p * 70.)), r.dried);
    o.albedo = col;
    o.rough = mix(mix(.42, .88, bl), .8, r.dried);
    o.bloom = bl; o.pigment = pig; o.rubbed = rub;
    float tr = sat(s.translucency) * exp(-4. * thickN) * (1. - r.dried);
    o.transTint = tr * mix(vec3(.50, .72, .38), vec3(.95, .32, .30), pig);
    return o;
}

vec3 specimenAlbedo(inout GalleryState invocation, vec3 p,vec3 n,vec3 v) {
    Rosette leaf=succulentRosette(invocation, p,.83,.69,34);
    return succulentRosetteLook(leaf,p,succulentRosetteSpec()).albedo;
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
            float d=specimenDistance(invocation, p);
            float eps=max(.00018,.14*t/uResolution.y);
            if (d<eps) {
                vec2 e=vec2(max(.0003,eps),0.);
                vec3 n=normalize(vec3(specimenDistance(invocation, p+e.xyy)-specimenDistance(invocation, p-e.xyy),
                                      specimenDistance(invocation, p+e.yxy)-specimenDistance(invocation, p-e.yxy),
                                      specimenDistance(invocation, p+e.yyx)-specimenDistance(invocation, p-e.yyx)));
                vec3 light=normalize(vec3(-.65,.90,.58)), eye=-rd;
                vec3 albedo=specimenAlbedo(invocation, p,n,eye);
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
    invocation.succulentRosette_cacheKey = vec4(-1.);
    invocation.galleryPixel = vec4(vec2(FRAGCOORD.x, uResolution.y - FRAGCOORD.y), 0., 1.);
    galleryMain(invocation);
    COLOR = invocation.fragColor;
}
