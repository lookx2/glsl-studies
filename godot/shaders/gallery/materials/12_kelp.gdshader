shader_type canvas_item;

render_mode unshaded, blend_disabled;

// Source: materials/lib/12_kelp.glsl. See THIRD_PARTY_NOTICES.txt.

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

struct KelpSpec {
    float mmPerUnit;
    int forks;
    float forkAngle, bendBack, sweep, jitter, stipe;
    float midribWidth, midribMM, laminaMM, marginMM;
    float ruffleMM, ruffleWave, cup, rest, wrinkleMM;
    float bladders; vec3 bladderSize; float bladderSink;
    float receptacles; vec3 receptacleSize; float warts;
    float tearDepth, holes, fray, curlMM;
    vec4 lift0, lift1;
    float seed;
};

struct KelpRibbon {
    float d; float vein; float edge; float bladder;
    float thick, body;
    vec2 uv;
    float midrib, margin, receptacle, tear, pore, bladderRim;
    vec3 tangent;
    float side, level;
};

const vec3 specimenEye = vec3(0.66, 2.19, 1.32), specimenTarget = vec3(0.0, 0.0, 0.0);

const float specimenRadius = 1.47, specimenFloor = -0.27;

const float specimenGloss = 46.0, specimenSpecular = 0.34;

uniform vec2 uResolution;

struct GalleryState {
    vec2 kelpTP[15];
    vec2 kelpTM[15];
    float kelpTH[15];
    float kelpTK[15];
    float kelpTL[15];
    float kelpTS0[15];
    int kelpTN;
    int kelpTForks;
    vec4 kelpTKey0;
    vec4 kelpTKey1;
    vec4 galleryPixel;
    vec4 fragColor;
};

float hash12(vec2 p) { vec3 q = fract(vec3(p.xyx) * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }

vec2 hash22(vec2 p) { vec3 q = fract(vec3(p.xyx) * vec3(.1031, .1030, .0973)); q += dot(q, q.yzx + 33.33); return fract((q.xx + q.yz) * q.zy); }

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

float smin(float a, float b, float k) { float h = max(k - abs(a - b), 0.) / k; return min(a, b) - h * h * k * .25; }

float sat(float x) { return clamp(x, 0., 1.); }

float fallstep(float lo, float hi, float x) { return 1. - smoothstep(lo, hi, x); }

KelpSpec kelpSpec() {
    return KelpSpec(100., 3, .8, .8, .1, .3, .45,
                    .16, 1.3, .45, .22,
                    1.1, 2.6, .05, 1., .015,
                    .85, vec3(.6, .33, .36), 1.,
                    .5, vec3(1.25, .62, .3), .12,
                    .85, 1., .7, .35,
                    vec4(0), vec4(0),
                    0.);
}

float hash11(float p) { p = fract(p * .1031); p *= p + 33.33; p *= p + p; return fract(p); }

float kelpHash(float i, float k, float seed) { return hash11(i * 17.13 + k * 3.71 + seed * 101.7 + 4.3); }

vec3 kelpLiftAt(vec2 c, vec4 L) {
    if (L.z <= 0. || L.w <= 0.) return vec3(0);
    vec2 d = c - L.xy;
    float u = 1. - dot(d, d) / (L.w * L.w);
    if (u <= 0.) return vec3(0);
    return vec3(L.z * u * u, -4. * L.z * u * d / (L.w * L.w));
}

vec4 kelpArc(vec2 p, vec2 P0, float h0, float k, float L) {
    if (abs(k) < .05) {
        vec2 T = vec2(sin(h0), cos(h0)), N = vec2(cos(h0), -sin(h0));
        vec2 r = p - P0;
        float s = clamp(dot(r, T), 0., L);
        vec2 d = r - T * s;
        return vec4(length(d), s + dot(d, T), dot(d, N), h0);
    }
    float sg = sign(k), ak = abs(k);
    vec2 C = P0 + vec2(cos(h0), -sin(h0)) / k;
    float hm = h0 + k * L * .5;
    vec2 Tm = vec2(sin(hm), cos(hm)), Um = -sg * vec2(cos(hm), -sin(hm));
    vec2 rel = p - C;
    float a = atan(dot(rel, Tm), dot(rel, Um) + 1e-9);
    float hf = .5 * ak * L;
    float s = .5 * L + clamp(a, -hf, hf) / ak;
    float h = h0 + k * s;
    vec2 N = vec2(cos(h), -sin(h));
    vec2 d = p - (C - N / k);
    return vec4(length(d), s + dot(d, vec2(sin(h), cos(h))), dot(d, N), h);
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

float kelpTaper(vec2 p, vec2 pa, vec2 pb, float ra, float rb) {
    vec2 segment = pb - pa;
    float span = length(segment);
    if (span == 0.) return length(p - pa) - max(ra, rb);
    vec2 direction = segment / span;
    vec2 offset = p - pa;
    vec2 local = vec2(dot(offset, vec2(-direction.y, direction.x)), dot(offset, direction));
    return taperedDiscDistance(local, span, ra, rb);
}

float kelpEllipsoid(vec3 p, vec3 r) {
    r = max(r, vec3(1e-5));
    float k0 = length(p / r), k1 = length(p / (r * r));
    return k0 * (k0 - 1.) / max(k1, 1e-6);
}

float kelpWidth(float s, float hw, float Lt, float stipeLen, float stipeW, float tear) {
    float g = smoothstep(stipeLen, stipeLen + .22 * Lt, s);
    float w = mix(stipeW, hw, g) * (1. - .14 * s / Lt);
    w *= 1. - .25 * tear * (1. - g) * vnoise(vec2(s * 8. / hw * .065, 3.1));
    return w;
}

void kelpBuildTree(inout GalleryState invocation, vec2 span, KelpSpec s) {
    float hw = max(span.x, 1e-3), Lt = 2. * max(span.y, 1e-3);
    int forks = min(clamp(s.forks, 0, 3), int(floor(log2(max(span.y / hw / 1.6, 1.)))));
    int nNodes = (1 << (forks + 1)) - 1;
    float fr[4] = float[4](.30, .25, .235, .215);
    float frSum = fr[0] + (forks > 0 ? fr[1] : 0.) + (forks > 1 ? fr[2] : 0.) + (forks > 2 ? fr[3] : 0.);
    for (int i = 0; i < 15; i++) {
        if (i >= nNodes) break;
        int lv = i == 0 ? 0 : (i < 3 ? 1 : (i < 7 ? 2 : 3));
        float jl = 1. + s.jitter * .35 * (kelpHash(float(i), 1., s.seed) - .5);
        float L = Lt * fr[lv] / frSum * jl;
        if (lv == forks) L *= 1.12;
        float K;
        if (i == 0) {
            invocation.kelpTP[0] = vec2(0., -span.y); invocation.kelpTH[0] = 0.; invocation.kelpTS0[0] = 0.;
            K = s.sweep;
        } else {
            int par = (i - 1) / 2;
            float side = (i % 2 == 1) ? -1. : 1.;
            float k = invocation.kelpTK[par], h0 = invocation.kelpTH[par], Lp = invocation.kelpTL[par];
            float he = h0 + k * Lp;
            vec2 pe = abs(k) < .05 ? invocation.kelpTP[par] + vec2(sin(h0), cos(h0)) * Lp
                                   : invocation.kelpTP[par] + (vec2(cos(h0), -sin(h0)) - vec2(cos(he), -sin(he))) / k;
            float fa = lv == 1 ? 1.4 : 1.;
            float bb = lv == 1 ? .5 : (lv == 2 ? .625 : .875);
            float half_ = .5 * s.forkAngle * fa * (1. + s.jitter * .5 * (kelpHash(float(i), 2., s.seed) - .5));
            invocation.kelpTP[i] = pe; invocation.kelpTH[i] = he + side * half_; invocation.kelpTS0[i] = invocation.kelpTS0[par] + Lp;
            K = s.sweep - side * half_ * s.bendBack * bb / L;
        }
        K = clamp(K, -2.8 / L, 2.8 / L);
        invocation.kelpTK[i] = K; invocation.kelpTL[i] = L;
        float h0 = invocation.kelpTH[i], hmid = h0 + K * .5 * L;
        invocation.kelpTM[i] = abs(K) < .05 ? invocation.kelpTP[i] + vec2(sin(h0), cos(h0)) * .5 * L
                                 : invocation.kelpTP[i] + (vec2(cos(h0), -sin(h0)) - vec2(cos(hmid), -sin(hmid))) / K;
    }
    invocation.kelpTN = nNodes; invocation.kelpTForks = forks;
}

KelpRibbon kelpRibbon(inout GalleryState invocation, vec3 p, vec2 span, float ruffle, float tear, KelpSpec s) {
    KelpRibbon R;
    float hw = max(span.x, 1e-3), Lt = 2. * max(span.y, 1e-3);
    ruffle = max(ruffle, 0.); tear = clamp(tear, 0., 1.);
    float mm = 1. / max(s.mmPerUnit, 1e-3);
    float tl = .5 * max(s.laminaMM, 0.) * mm;
    float tm = max(.5 * s.midribMM * mm, tl);
    float tmar = min(.5 * max(s.marginMM, 0.) * mm, tl);
    float rest = sat(s.rest);
    float mw = max(s.midribWidth, .02) * hw;
    float rufA = ruffle * max(s.ruffleMM, 0.) * mm;
    float rufL = max(s.ruffleWave, .2) * hw;
    float cupA = max(s.cup, 0.) * hw;
    float curlA = tear * max(s.curlMM, 0.) * mm;
    float wrA = max(s.wrinkleMM, 0.) * mm, wrL = .012 * hw / .065;
    vec3 bS = max(s.bladderSize, vec3(0)) * hw;
    vec3 rS = max(s.receptacleSize, vec3(0)) * hw;
    float wartA = max(s.warts, 0.) * mm;
    float kf = .12 * hw;
    float kb = .25 * hw;
    float kfb = .18 * hw, kfr = .2 * hw;
    float Lmid = (tm - tl) * .858 / mw;
    float Lruf = rufA * length(vec2(3.04 / hw, local_PI / rufL));
    float Lcurl = curlA * 3. / (.5 * hw);
    float Lwr = wrA * local_TAU / wrL;
    float Ls0 = s.lift0.z / max(s.lift0.w, 1e-3) * sat(1. - (length(p.xz - s.lift0.xy) - s.lift0.w - 2. * hw) / (4. * hw));
    float Ls1 = s.lift1.z / max(s.lift1.w, 1e-3) * sat(1. - (length(p.xz - s.lift1.xy) - s.lift1.w - 2. * hw) / (4. * hw));
    float Lsup = 1.15 * 1.54 * max(Ls0, Ls1);
    float Lv = max((1. + rest) * Lmid, Lruf + 2. * max(s.cup, 0.) + Lcurl) + (1. + rest) * Lwr + Lsup + .05;
    float K = 1.1 * sqrt(1. + Lv * Lv);
    float yLift = max(s.lift0.z, 0.) + max(s.lift1.z, 0.);
    float yTop = max(rufA + cupA + curlA + 2. * tm + 2. * wrA, max(bS.z, rS.z + wartA) * 1.05) + yLift + .002;
    float yBot = max(tl, max(bS.z, rS.z + wartA) * 1.05) + .002;
    float slab = max(p.y - yTop, -yBot - p.y);
    float planR = length(p.xz - vec2(0., -span.y)) - (Lt * 1.25 + 2. * hw);
    float far = max(slab, planR);
    vec4 key0 = vec4(span, s.forkAngle, s.bendBack), key1 = vec4(s.sweep, s.jitter, s.seed, float(s.forks));
    if (far <= .05 && (key0 != invocation.kelpTKey0 || key1 != invocation.kelpTKey1)) {
        kelpBuildTree(invocation, span, s);
        invocation.kelpTKey0 = key0; invocation.kelpTKey1 = key1;
    }
    int forks = invocation.kelpTForks, nNodes = invocation.kelpTN;
    float ub = 1e5;
    if (far <= .05) {
        float pb = 1e5;
        for (int i = 0; i < 15; i++) {
            if (i >= nNodes) break;
            float dm = length(p.xz - invocation.kelpTM[i]);
            pb = min(pb, dm - .5 * invocation.kelpTL[i]);
            ub = min(ub, dm);
        }
        far = max(far, pb - 1.6 * hw);
    }
    if (far > .05) {
        R.d = far; R.vein = 0.; R.edge = 1.; R.bladder = 0.; R.thick = 0.; R.body = 0.;
        R.uv = vec2(0); R.midrib = 0.; R.margin = 0.; R.receptacle = 0.; R.tear = 0.; R.pore = 0.;
        R.bladderRim = 1.; R.tangent = vec3(0, 0, 1); R.side = 1.; R.level = 0.;
        return R;
    }
    float stipeLen = sat(s.stipe) * .3 * Lt;
    float stipeW = max(1.25 * mw, .25 * hw);
    float dmin = 1e5, wsum = 0., sAcc = 0., vAcc = 0., wAcc = 0., lAcc = 0., yAcc = 0., gAcc = 0.;
    vec2 tAcc = vec2(0);
    float e = 1e5, cut = 1e5;
    float blad = 1e5, rec = 1e5, bRim = 1.;
    for (int i = 0; i < 15; i++) {
        if (i >= nNodes) break;
        float L = invocation.kelpTL[i];
        if (length(p.xz - invocation.kelpTM[i]) - .5 * L > min(ub, dmin) + 8. * kb) continue;
        vec4 a = kelpArc(p.xz, invocation.kelpTP[i], invocation.kelpTH[i], invocation.kelpTK[i], L);
        float sg = invocation.kelpTS0[i] + a.y;
        float wi = kelpWidth(sg, hw, Lt, stipeLen, stipeW, tear);
        float dist = a.x;
        vec2 Tn = vec2(sin(a.w), cos(a.w)), Nn = vec2(cos(a.w), -sin(a.w));
        vec2 foot = p.xz - a.z * Nn - (a.y - clamp(a.y, 0., L)) * Tn;
        vec3 l0 = kelpLiftAt(foot, s.lift0), l1 = kelpLiftAt(foot, s.lift1);
        float Yi = l0.x + l1.x, Gi = dot(l0.yz + l1.yz, Tn);
        if (dist < dmin) {
            float sc = exp((dist - dmin) / kb);
            wsum *= sc; sAcc *= sc; vAcc *= sc; wAcc *= sc; lAcc *= sc; tAcc *= sc; yAcc *= sc; gAcc *= sc;
            dmin = dist;
        }
        float wt = exp(-(dist - dmin) / kb);
        int lv = i == 0 ? 0 : (i < 3 ? 1 : (i < 7 ? 2 : 3));
        wsum += wt; sAcc += wt * sg; vAcc += wt * a.z; wAcc += wt * wi; lAcc += wt * float(lv);
        tAcc += wt * Tn; yAcc += wt * Yi; gAcc += wt * Gi;
        float ei = dist - wi;
        bool leaf = lv == forks;
        float fi = float(i);
        bool fertile = leaf && kelpHash(fi, 13., s.seed) < s.receptacles;
        if (ei < .1 + .5 * hw) {
            vec2 sv = vec2(a.y, a.z);
            if (tear > 0.) {
                float rag = .05 * hw * (vnoise(sv * (50. / hw * .065) + fi * 5.1) - .5);
                for (int j = 0; j < 4; j++) {
                    float fj = float(j);
                    float side = j < 2 ? 1. : -1.;
                    if (kelpHash(fi, 20. + fj, s.seed) > tear * .62) continue;
                    float st = L * (.12 + .4 * float(j % 2) + .3 * kelpHash(fi, 30. + fj, s.seed));
                    float wt0 = kelpWidth(invocation.kelpTS0[i] + st, hw, Lt, stipeLen, stipeW, tear);
                    float room = max(wt0 - 1.6 * mw, 0.);
                    float dep = room * s.tearDepth * (.5 + .5 * kelpHash(fi, 40. + fj, s.seed));
                    float open = tear * hw * (.22 + .3 * kelpHash(fi, 50. + fj, s.seed));
                    vec2 T = vec2(st + 1.3 * dep, side * (wt0 - dep));
                    vec2 O = vec2(st - .15 * open, side * (wt0 + .15 * hw));
                    open = min(open, .9 * length(O - T));
                    float nd = (kelpTaper(sv, T, O, .0006, open) + rag) / 1.5;
                    ei = max(ei, -nd); cut = min(cut, nd);
                }
                for (int j = 0; j < 2; j++) {
                    float fj = float(j);
                    if (kelpHash(fi, 60. + fj, s.seed) > .5 * tear * s.holes) continue;
                    float sh = L * (.15 + .7 * kelpHash(fi, 70. + fj, s.seed));
                    float wh = kelpWidth(invocation.kelpTS0[i] + sh, hw, Lt, stipeLen, stipeW, tear);
                    float vh = (kelpHash(fi, 80. + fj, s.seed) < .5 ? -1. : 1.) * wh * (.4 + .35 * kelpHash(fi, 90. + fj, s.seed));
                    float rh = hw * (.1 + .16 * kelpHash(fi, 100. + fj, s.seed));
                    float hd = (length(sv - vec2(sh, vh)) - rh + rag) / 1.5;
                    ei = max(ei, -hd); cut = min(cut, hd);
                }
                if (leaf && !fertile && s.fray > 0.) {
                    float fl = tear * s.fray * hw;
                    float amp = .55 * fl, fq = 4.2 / hw;
                    float nz = vnoise(vec2(a.z * fq, fi * 7.3 + s.seed));
                    float cutS = L - .35 * fl - amp * nz;
                    float slope = amp * fq * 1.9;
                    float fd = (cutS - a.y) / sqrt(1. + slope * slope);
                    ei = max(ei, -fd); cut = min(cut, fd);
                    for (int j = 0; j < 2; j++) {
                        float fj = float(j);
                        float vk = (fj - .5) * hw * (.7 + .5 * kelpHash(fi, 110. + fj, s.seed));
                        float dl = fl * (1.2 + 1.4 * kelpHash(fi, 120. + fj, s.seed));
                        float sd = kelpTaper(sv, vec2(L - .35 * fl - dl, vk), vec2(L + .3 * hw, vk * 1.4), .0005, .12 * fl + .0005) / 1.15;
                        ei = max(ei, -sd); cut = min(cut, sd);
                    }
                }
            }
            if (s.bladders > 0. && !fertile) {
                if (kelpHash(fi, 5., s.seed) < s.bladders && bS.x > 0. && bS.y > 0. && bS.z > 0.) {
                    float sb = L * (.5 + .25 * (kelpHash(fi, 6., s.seed) - .5));
                    float wb0 = kelpWidth(invocation.kelpTS0[i] + sb, hw, Lt, stipeLen, stipeW, 0.);
                    if (wb0 > .7 * hw) {
                        float vb = min(mw * 1.15 + bS.y, wb0 - bS.y - .08 * hw);
                        float lo = bS.z * max(sat(s.bladderSink), .05);
                        float cutY = mix(lo, tl * 1.2, rest);
                        for (int j = 0; j < 2; j++) {
                            float side = j == 0 ? 1. : -1.;
                            vec3 lp = vec3(a.y - sb - side * .04 * bS.x, p.y - Yi, a.z - side * vb);
                            vec3 r = vec3(bS.x, lp.y > 0. ? bS.z : lo, bS.y);
                            float db = max(kelpEllipsoid(lp, r), -lp.y - cutY);
                            if (db < blad * 1.25 + .001 * hw / .065) {
                                vec2 u = lp.xz / vec2(bS.x, bS.y);
                                float ru = length(u);
                                float base = smoothstep(.55, 1., ru) * fallstep(.0, .55, lp.y / bS.z) * smoothstep(.2, .6, ru);
                                if (base > 0.) {
                                    vec2 c = u / max(ru, 1e-4);
                                    c = vec2(c.x * c.x - c.y * c.y, 2. * c.x * c.y);
                                    c = vec2(c.x * c.x - c.y * c.y, 2. * c.x * c.y);
                                    c = vec2(c.x * c.x - c.y * c.y, 2. * c.x * c.y);
                                    db += .0009 * hw / .065 * base * (.5 + .5 * c.x);
                                }
                                db /= 1.25;
                                if (db < blad) { blad = db; bRim = ru; }
                            }
                        }
                    }
                }
            }
            if (fertile && rS.x > 0. && rS.y > 0. && rS.z > 0.) {
                vec3 lp = vec3(a.y - (L - .55 * rS.x), p.y - Yi, a.z);
                float cutY = mix(rS.z, tl * 1.2, rest);
                float dr = max(kelpEllipsoid(lp, rS.xzy), -lp.y - cutY);
                if (dr - wartA < rec * 1.5) {
                    dr -= wartA * (vnoise(lp * (100. * .065 / hw) + fi * 3.7) - .2);
                    rec = min(rec, dr / 1.5);
                }
            }
        }
        e = smin(e, ei, kf);
    }
    float sB = sAcc / wsum, vB = vAcc / wsum, wB = max(wAcc / wsum, 1e-4);
    float Yb = yAcc / wsum, py = p.y - Yb;
    vec2 tg = tAcc / max(length(tAcc), 1e-6);
    float dYds = gAcc / wsum;
    float dc = dmin;
    float q = sat(dc / wB);
    float tearM = fallstep(0., .3 * hw, cut);
    float t = mix(tl, tmar, smoothstep(.55, 1., q));
    t += (tm - tl) * exp(-(dc / mw) * (dc / mw));
    if (wrA > 0. && q > .12) {
        float wr = wrA * sin(local_TAU * dc / wrL + 2.5 * vnoise(vec2(sB * 9. / hw * .065, 1.7)))
                 * smoothstep(.12, .4, q) * (.25 + .75 * vnoise(vec2(sB * 30. / hw * .065, dc * 90. / hw * .065)));
        t += wr;
    }
    t *= 1. - .35 * tearM;
    float rq = smoothstep(.35, 1., q);
    float curlM = fallstep(0., .5 * hw, cut);
    float wf = sat(wB / hw);
    float rufTerm = 0.;
    if (rufA > 0. && rq > 0. && wf > 0.) {
        float sideS = clamp(vB / (.3 * wB), -1., 1.);
        float ph = local_TAU * sB / rufL + 1.7 * sideS + 1.3 * vnoise(vec2(sB * 3. / hw * .065, 5.));
        rufTerm = rufA * wf * wf * rq * rq * (.5 + .5 * sin(ph));
    }
    float ym = rest * (t - tl) + rufTerm + cupA * wf * q * q + curlA * curlM * curlM;
    float h = abs(py - ym) - t;
    float rr = .7 * tmar;
    vec2 cc = vec2(e + rr, h + rr);
    float sheet = (length(max(cc, 0.)) + min(max(cc.x, cc.y), 0.) - rr) / K;
    float d = smin(sheet, blad, kfb);
    d = max(d, -(blad + 2. * tl));
    float bm = smoothstep(-.5 * kfb, .5 * kfb, sheet - blad);
    d = smin(d, rec, kfr);
    float rm = smoothstep(-.5 * kfr, .5 * kfr, min(sheet, blad) - rec);
    float pore = 0.;
    float poreMask = smoothstep(.2, .35, q) * (1. - bm) * (1. - rm);
    if (poreMask > 0.) {
        vec2 pg = p.xz * (.065 / hw) / .0016;
        vec2 cid = floor(pg), cf = fract(pg) - .5 - .5 * (hash22(cid + s.seed) - .5);
        pore = fallstep(.08, .16, length(cf)) * step(.55, hash12(cid + 7.)) * poreMask;
    }
    R.d = d;
    R.vein = exp(-(dc / mw) * (dc / mw)) * (1. - bm);
    R.edge = q;
    R.bladder = bm * (1. - rm);
    R.midrib = R.vein;
    R.margin = smoothstep(.75, 1., q) * (1. - bm);
    R.receptacle = rm;
    R.tear = tearM * (1. - rm);
    R.pore = pore;
    R.bladderRim = bRim;
    R.uv = vec2(sB, vB);
    R.tangent = normalize(vec3(tg.x, dYds, tg.y));
    R.side = py >= ym ? 1. : -1.;
    R.level = lAcc / wsum;
    float tb = 2. * t;
    R.thick = mix(mix(tb, 2. * tl, bm), .5 * (2. * rS.z), rm);
    float bodyB = (1. + mix(max(sat(s.bladderSink), .05), 0., rest)) * bS.z * sqrt(max(1. - bRim * bRim, 0.));
    R.body = mix(mix(tb, max(bodyB, tb), bm), (2. - rest) * rS.z, rm);
    return R;
}

KelpRibbon kelpRibbon(inout GalleryState invocation, vec3 p, vec2 span, float ruffle, float tear) {
    KelpSpec s = kelpSpec();
    return kelpRibbon(invocation, p - vec3(0., .051 + .5 * s.laminaMM / s.mmPerUnit, 0.), span, ruffle, tear, s);
}

float specimenDistance(inout GalleryState invocation, vec3 p) { return kelpRibbon(invocation, p,vec2(.29,1.12),.64,.32).d; }

vec3 kelpTissueAlbedo(KelpRibbon k, KelpSpec s) {
    float mmT = k.thick * s.mmPerUnit;
    vec3 c = mix(vec3(.22, .165, .07), vec3(.39, .35, .15), exp(-1.4 * mmT));
    c = mix(c, vec3(.36, .32, .14), .55 * k.bladder);
    c = mix(c, vec3(.42, .34, .12), .7 * k.receptacle);
    c = mix(c, vec3(.58, .52, .36), .55 * k.tear);
    c = mix(c, c * 1.12 + .03, .5 * k.pore);
    return c;
}

vec3 specimenAlbedo(inout GalleryState invocation, vec3 p,vec3 n,vec3 v) {
    KelpRibbon blade=kelpRibbon(invocation, p,vec2(.29,1.12),.64,.32);
    return kelpTissueAlbedo(blade,kelpSpec());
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
    invocation.kelpTN = 0;
    invocation.kelpTForks = 0;
    invocation.kelpTKey0 = vec4(-1.);
    invocation.kelpTKey1 = vec4(-1.);
    invocation.galleryPixel = vec4(vec2(FRAGCOORD.x, uResolution.y - FRAGCOORD.y), 0., 1.);
    galleryMain(invocation);
    COLOR = invocation.fragColor;
}
