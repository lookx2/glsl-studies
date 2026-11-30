shader_type canvas_item;

render_mode unshaded, blend_disabled;

// Source: materials/lib/01_feather.glsl. See THIRD_PARTY_NOTICES.txt.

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

struct FeatherVaneSpec {
    float bow, arch, camber;
    float leadSide, leadWidth;
    vec2 trailAngle, leadAngle;
    float barbCurve, barbWidth, barbHeight, ventralRatio, sheet;
    float barbule, barbuleSpacing;
    vec2 barbuleAngle;
    float serration;
    float rachisWidth, rachisHeight, groove, calamus;
    float down, downLength;
    float splitStart, splitWidth, bunch, seed;
    float footprint;
    float support, inset, supportStart;
    float gapInset;
    float splitVary;
};

struct FeatherVane {
    float d, rachis, phase, fibre, edge;
    float barbId, barbU, barbS, across, along, origin;
    vec3 tangent, barbuleD, barbuleP;
    float vane, split, gap, calamus, side, dorsal, zip, ridge, valley, barbuleTex;
    float lod, barbuleLod, tip;
    float thick;
};

struct FeatherSplit { float psi, dpsi, slope, gExtra, gapD, split, gapNear, gapSide; };

struct FeatherBarb {
    vec3 p;
    vec3 t;
    vec3 n;
    vec3 pd;
    float a;
    float phi;
    float t0;
    float spacing;
    float zip;
    float shift;
    float split;
    float gapNear;
    float gapSide;
    float len;
    float tipLen;
    float residual;
};

const vec3 specimenEye = vec3(1.08, 2.31, 1.05), specimenTarget = vec3(0.0, 0.0, 0.0);

const float specimenRadius = 1.39, specimenFloor = -0.12;

const float specimenGloss = 42.0, specimenSpecular = 0.12;

uniform vec2 uResolution;

struct GalleryState {
    vec4 galleryPixel;
    vec4 fragColor;
};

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

float sdBox(vec3 p, vec3 b) { vec3 q = abs(p) - b; return length(max(q, 0.)) + min(max(q.x, max(q.y, q.z)), 0.); }

float fallstep(float lo, float hi, float x) { return 1. - smoothstep(lo, hi, x); }

FeatherVaneSpec featherVaneSpec() {
    return FeatherVaneSpec(.14, .02, .28,
                           -1., .45,
                           vec2(70., 48.), vec2(38., 26.),
                           .6, .2, .0014, 1.4, .0006,
                           1., .22,
                           vec2(35., 55.),
                           .45,
                           .0055, .009, .5, .2,
                           .9, .2,
                           .35, 3.2, 3.5, 0.,
                           0.,
                           0., 0., 0.,
                           0., 0.);
}

vec2 featherVane_outline(float t) {
    if (t <= 0. || t >= 1.) return vec2(0.);
    float r = min(t / .1, 1.), rr = 1. - (1. - r) * (1. - r), drr = t < .1 ? 2. * (1. - r) / .1 : 0.;
    float q = max((t - .58) / .42, 0.), qq = 1. - q * q, dqq = -2. * q / .42;
    return vec2(rr * qq, drr * qq + rr * dqq);
}

float featherVane_rachis(float xp, float py, float pz, float yR, float hl, FeatherVaneSpec s, out float wR, out float yc, out float cal) {
    float zV = -hl, zB = -hl * (1. + max(s.calamus, 0.)), vlen = hl - zV;
    float tz = clamp((pz - zV) / vlen, 0., 1.);
    cal = fallstep(zV - .04 * hl, zV + .02 * hl, pz);
    wR = s.rachisWidth * mix(1., .12, tz);
    float hR = s.rachisHeight * mix(1., .14, tz);
    float hMin = 1.15 * (max(s.sheet, 1e-4) + max(s.barbHeight, 0.) * max(1., s.ventralRatio));
    hR = max(hR, hMin); wR = max(wR, .5 * hMin);
    float rc = 1.15 * s.rachisWidth;
    float w = mix(wR, rc, cal), h = mix(hR, rc, cal), rr = mix(.45 * min(wR, hR), rc, cal);
    if (s.support > .5) {
        float tt = clamp((hl - pz) / (.07 * hl), 0., 1.), sc = mix(.25, 1., tt * (2. - tt));
        w *= sc; h *= sc; rr *= sc;
    }
    yc = yR - .2 * h * (1. - cal);
    vec2 v = vec2(xp, py - yc);
    vec2 qb = abs(v) - vec2(w, h) + rr;
    float dR = length(max(qb, 0.)) + min(max(qb.x, qb.y), 0.) - rr;
    float gr = s.groove * .5 * w * (1. - cal);
    if (gr > 1e-5) dR = max(dR, gr - length(v - vec2(0., -h - .25 * gr)));
    float zHollow = zB + .6 * (zV - zB);
    dR = max(dR, -max(length(v) - .62 * rc, pz - zHollow));
    return max(dR, max(pz - hl, zB - pz)) / 1.06;
}

float featherVane_zip(float t0, FeatherVaneSpec s) {
    float dlen = max(s.downLength, 1e-3);
    return 1. - clamp(s.down, 0., 1.) * fallstep(.3 * dlen, dlen, t0);
}

float hash11(float p) { p = fract(p * .1031); p *= p + 33.33; p *= p + p; return fract(p); }

FeatherSplit featherVane_splitEx(float phi, float a, float gp, bool trail, float sideW, float hl, float pitch, float split, FeatherVaneSpec s, bool needGap) {
    float zV = -hl, vlen = 2. * hl;
    FeatherSplit w;
    w.psi = phi; w.dpsi = 1.; w.slope = 1.; w.gExtra = 0.; w.gapD = -1e3; w.split = 0.; w.gapNear = 0.; w.gapSide = 0.;
    if (a < 1e-6 || (!needGap && (split <= 0. || s.splitWidth <= 0.))) return w;
    float R = max(s.bunch, .5);
    float vy = clamp(s.splitVary, 0., 1.);
    float gmaxHi = split * max(s.splitWidth, 0.) * (1. + .35 * vy);
    float farPhi = .5 * gmaxHi + max(R, 1.5);
    int j0 = trail ? 0 : 3, j1 = trail ? 3 : 5;
    for (int j = 0; j < 5; j++) {
        if (j < j0 || j >= j1) continue;
        float fj = float(j);
        float hj = hash11(s.seed * 13.17 + fj * 7.31 + 1.7);
        float tj = trail ? .30 + .2 * fj + .08 * (hj - .5) : .40 + .28 * (fj - 3.) + .08 * (hj - .5);
        float phj = floor((zV + tj * vlen) / pitch) + .5;
        float dl = phi - phj, ad = abs(dl);
        if (!needGap && ad >= farPhi) continue;
        float Wj = sideW * featherVane_outline(tj).x;
        float a0 = clamp(s.splitStart, 0., .95) * (.75 + .5 * hash11(hj * 91.7)) * Wj;
        if (!needGap && a <= a0) continue;
        float gmax = split * max(s.splitWidth, 0.) * (.45 + .55 * hash11(hj * 37.3 + 1.));
        float dv = vy * (hash11(hj * 53.1 + 2.) - .25);
        float ex = 1.3 + dv;
        gmax *= 1. + vy * (hash11(hj * 71.9 + 3.) - .5) * .7;
        float span0 = max(Wj - a0, 1e-4);
        float xr = clamp((a - a0) / span0, 0., 1.);
        float G = xr > 0. ? gmax * pow(xr, ex) : 0.;
        if (ad <= .5 * G) {
            w.psi -= dl; w.dpsi = 0.; w.slope -= 1.;
            w.split = max(w.split, min(G, 1.));
        } else {
            float x = min((ad - .5 * G) / R, 1.);
            w.psi -= sign(dl) * .5 * G * (1. - x) * (1. - x);
            w.dpsi = max(w.dpsi, 1. + G * (1. - x) / R);
            w.slope += G * (1. - x) / R;
            w.split = max(w.split, min(G, 1.) * (1. - x));
        }
        float near = smoothstep(.02, .3, G) * (1. - clamp((ad - .5 * G) / 1.5, 0., 1.));
        if (near > w.gapNear) { w.gapNear = near; w.gapSide = dl < 0. ? 1. : -1.; }
        if (needGap) {
            float Ga = (xr > 0. && xr < 1.) ? (G * ex / xr) / span0 : 0.;
            w.gExtra += .5 * Ga;
            float gw = max(s.gapInset, 0.) * clamp(G / 1.5, 0., 1.);
            w.gapD = max(w.gapD, ((.5 * G - ad) / gp - .0002 + gw) / (1. + .5 * Ga / gp + max(s.gapInset, 0.) * Ga / 1.5));
        }
    }
    return w;
}

FeatherSplit featherVane_split(float phi, float a, float gp, bool trail, float sideW, float hl, float pitch, float split, FeatherVaneSpec s) {
    return featherVane_splitEx(phi, a, gp, trail, sideW, hl, pitch, split, s, true);
}

FeatherVane featherVane(vec3 p, vec2 span, float pitch, float split, FeatherVaneSpec s) {
    FeatherVane o;
    float hw = max(span.x, 1e-3), hl = max(span.y, 1e-3);
    pitch = max(pitch, 1e-4);
    split = clamp(split, 0., 1.);
    float zV = -hl, zB = -hl * (1. + max(s.calamus, 0.)), vlen = hl - zV;
    float xc = s.bow * (p.z * p.z - .5 * hl * hl), xcd = 2. * s.bow * p.z;
    float cosb = inversesqrt(1. + xcd * xcd);
    float xp = (p.x - xc) * cosb, a = abs(xp), sx = xp >= 0. ? 1. : -1.;
    float zn = clamp(p.z / hl, -1., 1.);
    float yR = s.arch * (1. - zn * zn), yRd = abs(p.z) < hl ? -2. * s.arch * zn / hl : 0.;
    float yLo = -s.camber * hw * hw - .02 - 2. * s.rachisWidth, yHi = max(s.arch, 0.) + .02;
    vec3 bc = vec3(xp, p.y - .5 * (yLo + yHi), p.z - .5 * (hl + .9 * hw + zB));
    vec3 bh = vec3(hw * 1.05 + .02, .5 * (yHi - yLo), .5 * (hl + .9 * hw - zB) + .02);
    float dBox = sdBox(bc, bh) * cosb;
    o.tangent = vec3(0, 0, 1); o.barbuleD = o.tangent; o.barbuleP = o.tangent;
    o.rachis = 0.; o.phase = 0.; o.fibre = .5; o.edge = 0.; o.barbId = 0.; o.barbU = 0.; o.barbS = 0.;
    o.across = a; o.along = 0.; o.origin = 0.; o.vane = 0.; o.split = 0.; o.gap = 0.; o.calamus = 0.;
    o.side = 0.; o.dorsal = 1.; o.zip = 1.; o.ridge = 0.; o.valley = 0.; o.barbuleTex = 0.; o.lod = 1.; o.barbuleLod = 1.; o.tip = 0.; o.thick = 0.;
    if (dBox > .15) { o.d = dBox; return o; }
    float tz = clamp((p.z - zV) / vlen, 0., 1.);
    float wR, yc, cal;
    float dR = featherVane_rachis(xp, p.y, p.z, yR, hl, s, wR, yc, cal);
    bool trail = xp * s.leadSide < 0.;
    vec2 angT = clamp(s.trailAngle, 5., 89.), angL = clamp(s.leadAngle, 5., 89.);
    vec2 cotT = 1. / tan(radians(angT)), cotL = 1. / tan(radians(angL));
    vec2 cotS = trail ? cotT : cotL;
    float wBand = max(.8 * wR, 1e-4), kb = smoothstep(0., wBand, a);
    vec2 cotE = mix(.5 * (cotT + cotL), cotS, kb);
    float cot0 = cotE.x, cot1 = cotE.y;
    float ct = mix(cot0, cot1, tz), dct = (p.z > zV && p.z < hl) ? (cot1 - cot0) / vlen : 0.;
    float curve = max(s.barbCurve, 0.);
    float g = a * ct + curve * a * a, gz = a * dct;
    float ga = ct + 2. * curve * a + 1.5 * (1. - kb) * .5 * max(abs(cotT.x - cotL.x), abs(cotT.y - cotL.y));
    float z0 = p.z - g;
    float phi = z0 / pitch;
    float gp = sqrt(ga * ga + (1. - gz) * (1. - gz)) / pitch;
    float sideW = hw * (trail ? 1. : clamp(s.leadWidth, 0., 1.));
    float t0 = (z0 - zV) / vlen;
    vec2 ol = featherVane_outline(t0);
    float W = sideW * ol.x, dW = sideW * ol.y / vlen;
    float otherW = hw * (trail ? clamp(s.leadWidth, 0., 1.) : 1.) * ol.x;
    W = mix(.5 * (W + otherW), W, kb);
    dW = mix(max(abs(dW), hw * ol.y / vlen), abs(dW), kb);
    FeatherSplit sw = featherVane_split(phi, a, gp, trail, sideW, hl, pitch, split, s);
    float psi = sw.psi, dpsi = sw.dpsi, gExtra = sw.gExtra, gapD = sw.gapD, splitM = sw.split;
    float R = max(s.bunch, .5);
    float zip = featherVane_zip(t0, s);
    float wander = .3 * (1. - zip);
    psi += wander * sin(a * 55. + 1.7 * phi);
    dpsi *= 1. + 1.7 * wander;
    gExtra += wander * 55.;
    float gpsi = gp * max(dpsi, 1.) + gExtra;
    float S = 1. / max(gp, 1e-3);
    float id = floor(psi + .5), f = psi - id, f1 = psi - floor(psi);
    float wb = clamp(s.barbWidth, .05, .49);
    float xb = f / wb, b = xb * xb < 1. ? (1. - xb * xb) * (1. - xb * xb) : 0.;
    float bSlope = 1.54 / wb;
    float bs = a / max(W, 1e-4);
    float bsp = max(s.barbuleSpacing, .02) * pitch;
    float fp = max(s.footprint, 0.);
    float lodB = fp > 0. ? smoothstep(2.5, 8., S / fp) : 1.;
    float lodBb = fp > 0. ? smoothstep(2., 4., bsp / fp) : 1.;
    float serr = clamp(s.serration, 0., 1.);
    float kRag = serr * (1.6 + 3. * (1. - zip)) * S;
    float ragged = kb * kRag * vnoise(vec2(psi * 1.1, trail ? 3.7 : 11.3));
    float tipLen = (.3 + 2.7 * serr + 4. * serr * (1. - zip)) * S;
    float tp = smoothstep(0., tipLen, W - ragged - a);
    float tipT = mix(1., .45, smoothstep(.55, 1., bs)) * tp * mix(.35, 1., lodB);
    float H = max(s.barbHeight, 0.) * tipT, vr = max(s.ventralRatio, 0.);
    float valley = smoothstep(.85 * wb, 1.25 * wb + .05, abs(f));
    float cad = 1. / tan(radians(clamp(s.barbuleAngle.x, 10., 85.)));
    float cap = 1. / tan(radians(clamp(s.barbuleAngle.y, 10., 85.)));
    float la = sqrt(1. + ga * ga), l = a * la;
    float hd = (l - f1 * S * cad) / bsp, hp = (l - (1. - f1) * S * cap) / bsp + .5;
    float rd_ = .5 - .5 * cos(local_TAU * hd), rp_ = .5 - .5 * cos(local_TAU * hp);
    float A = clamp(s.barbule, 0., 2.) * .018 * pitch * zip * tipT * lodBb;
    float wD = fallstep(.4, .8, f1), wP = smoothstep(.2, .6, f1);
    float tTop = wD * rd_ + (1. - wD) * wP * rp_, tBot = wP * rp_ + (1. - wP) * wD * rd_;
    float mTop = A * valley * tTop, mBot = A * valley * tBot;
    float mSlope = A * local_PI * (la + 2. * curve * a + max(cad, cap) * 1.2) / bsp;
    float m = yR - s.camber * a * a + .0025 * splitM + .006 * (1. - zip) * smoothstep(0., .03, a) * sin(a * 38. + 2.3 * phi);
    float sy = p.y - m;
    float H0 = max(s.barbHeight, 0.);
    float sheetH = s.support > .5 ? max(s.sheet, 1e-4) : mix(-.85 * H0, max(s.sheet, 1e-4), zip * tp);
    float uTop = sheetH + H * b + mTop, uBot = sheetH + H * vr * b + mBot;
    float mg = sqrt(yRd * yRd + 4. * s.camber * s.camber * a * a) + .0025 * (gpsi / R + 30.) + .006 * (1. - zip) * (38. + 33. + 2.3 * gpsi);
    float tSlope = 1.5 * (H0 * (1. + vr) + .85 * H0 + max(s.sheet, 1e-4)) / max(tipLen, 1e-4) * (1. + 1.65 * kRag * gpsi + abs(dW) * la);
    float ug = H0 * max(1., vr) * bSlope * gpsi + mSlope + tSlope * fallstep(0., 1.5 * tipLen, W - ragged - a);
    float dSlab = max(sy - uTop, -sy - uBot) / sqrt(1. + (mg + ug) * (mg + ug));
    float zS = zV + clamp(s.supportStart, 0., .9) * vlen;
    float gz0 = sqrt(ga * ga + (1. - gz) * (1. - gz));
    float sOn = s.support > .5 ? 1. : 0., sRamp = .12 * vlen;
    float sGrow = smoothstep(zS, zS + sRamp, z0);
    float sWave = sOn * kb * .012 * vnoise(vec2(psi * .23, trail ? 5.1 : 9.7));
    float e = a - W + ragged + sWave + .002 + max(s.inset, 0.) + sOn * W * (1. - sGrow);
    float Le = 1. + abs(dW) * gz0 * (1. + sOn) + 1.65 * kRag * gpsi + sOn * W * 1.5 / sRamp * gz0 + sOn * .012 * .23 * 1.65 * gpsi;
    float dDom = max(zS - z0, z0 - hl) / gz0;
    float dVane = max(max(max(dSlab, e / Le), gapD), dDom);
    o.d = min(dR, dVane);
    o.rachis = 1. - smoothstep(-.0002, .0002, dR - dVane);
    o.calamus = cal * o.rachis;
    o.phase = psi;
    o.fibre = abs(f);
    o.edge = smoothstep(.4, .97, bs);
    o.barbId = id + (trail ? 0. : 5000.);
    o.barbU = f;
    o.barbS = clamp(bs, 0., 1.);
    o.across = a;
    o.along = clamp((p.z - zB) / (hl - zB), 0., 1.);
    o.origin = z0;
    o.vane = 1. - o.rachis;
    o.split = splitM;
    o.gap = smoothstep(-.002, 0., gapD);
    o.side = trail ? 1. : -1.;
    o.dorsal = step(0., p.y - mix(m, yc, o.rachis));
    o.zip = zip;
    o.ridge = b;
    o.valley = valley;
    o.lod = lodB; o.barbuleLod = lodBb; o.tip = 1. - tp; o.thick = uTop + uBot;
    o.barbuleTex = valley * (o.dorsal > .5 ? tTop : tBot);
    float dzda = ga / max(1. - gz, .05);
    vec3 T = normalize(vec3(sx + xcd * dzda, -2. * s.camber * a + yRd * dzda, dzda));
    vec3 Pd = vec3(-T.z, 0., T.x) * (T.x >= 0. ? 1. : -1.);
    Pd /= max(length(Pd), 1e-4);
    float aD = radians(s.barbuleAngle.x), aP = radians(s.barbuleAngle.y);
    o.barbuleD = normalize(cos(aD) * T + sin(aD) * Pd);
    o.barbuleP = normalize(cos(aP) * T - sin(aP) * Pd);
    o.tangent = o.rachis > .5 ? normalize(vec3(xcd, yRd, 1.)) : T;
    return o;
}

FeatherVane featherVane(vec3 p, vec2 span, float pitch, float split) {
    return featherVane(p, span, pitch, split, featherVaneSpec());
}

float specimenDistance(vec3 p) {
    return featherVane(p, vec2(.32,1.), .017, .85).d;
}

vec3 specimenAlbedo(vec3 p, vec3 n, vec3 v) {
    FeatherVane b=featherVane(p,vec2(.32,1.),.017,.85);
    float bar=smoothstep(.45,.65,sin(24.*b.origin+1.4*b.across));
    vec3 blue=mix(vec3(.012,.023,.04),vec3(.065,.22,.46),bar);
    return mix(blue*(.68+.42*b.ridge),vec3(.40,.32,.22),b.rachis);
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
