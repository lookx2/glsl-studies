shader_type canvas_item;

render_mode unshaded, blend_disabled;

// Source: materials/lib/14_wax.glsl. See THIRD_PARTY_NOTICES.txt.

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

struct WaxRunoffSpec {
    float burn, poolDepth, wall, wallVar, rise, riseVar, curl;
    float spouts, passes, reach, width, thick, bead, meander;
    float puddle, puddleThick, wick, wickCurl, flame;
    vec3 extinction;
    float seed;
};

struct WaxRunoff {
    float d, drip, pool, age;
    float solid, liquid, wickD;
    float rim, wick, wickT, dripId, dripS, bead, puddle, thick;
    vec3 flow;
};

struct WaxRunoffFlame { vec3 base; float height, width, on; vec3 light; };

const float waxRunoffRingSlope = 2.33;

struct WaxRunoffState {
    float R, H, run, g;
    float yP, D, rise, wallW, men, yN, kEdge, kLip;
};

struct WaxRunoffPass { float on, yStart, yEnd, excess, tau, rhoE, hE, span; };

struct WaxRunoffFlowHit { float d, id, s, bead, h, age; vec3 flow; };

struct WaxRunoffPuddleHit { float d, h; vec3 flow; float age; };

struct WaxRunoffWick { vec3 w0, w1, w2, w3; float rw, rb; };

const vec3 specimenEye = vec3(1.24, 1.18, 1.69), specimenTarget = vec3(0.0, 0.56, 0.0);

const float specimenRadius = 1.13, specimenFloor = -0.014;

const float specimenGloss = 52.0, specimenSpecular = 0.36;

uniform vec2 uResolution;

struct GalleryState {
    vec4 galleryPixel;
    vec4 fragColor;
};

WaxRunoffSpec waxRunoffSpec() {
    return WaxRunoffSpec(.9, .16, .07, .6, .36, .7, .35,
                         5., 3., 1., .09, .08, .15, .05,
                         1.1, .045, .34, .9, 1.,
                         vec3(5., 9., 18.), 0.);
}

float smin(float a, float b, float k) { float h = max(k - abs(a - b), 0.) / k; return min(a, b) - h * h * k * .25; }

float sat(float x) { return clamp(x, 0., 1.); }

WaxRunoffState waxRunoffStateOf(float R, float H, float run, WaxRunoffSpec s) {
    WaxRunoffState st;
    st.R = R; st.H = H; st.run = max(run, 0.);
    float g = sat(st.run / .3);
    st.g = g * g * (3. - 2. * g);
    st.yP = H - s.burn * R * st.run;
    st.D = s.poolDepth * R * sat(st.run / .2);
    st.rise = min(s.rise * R * sat(st.run / .3), .92 * (H - st.yP));
    st.wallW = s.wall * R;
    st.men = .025 * R * st.g * step(1e-6, st.D);
    st.yN = st.yP - .012 * R * st.g;
    st.kEdge = mix(.04 * R, .55 * st.wallW, st.g);
    st.kLip = max(.5 * st.wallW * st.g, 1e-4);
    return st;
}

float smax(float a, float b, float k) { return -smin(-a, -b, k); }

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

float hash11(float p) { p = fract(p * .1031); p *= p + 33.33; p *= p + p; return fract(p); }

float waxRunoffRing(vec2 c, float seed) {
    float amp[5] = float[5](.35, .25, .2, .12, .08);
    vec2 zn = c;
    float v = 0.;
    for (int n = 0; n < 5; n++) {
        float ph = local_TAU * hash11(seed + float(n) * 1.37 + .21);
        v += amp[n] * (zn.x * cos(ph) + zn.y * sin(ph));
        zn = vec2(zn.x * c.x - zn.y * c.y, zn.x * c.y + zn.y * c.x);
    }
    return v;
}

float waxRunoffHash(float k, float j, float seed, float salt) {
    return hash12(vec2(k * 17.31 + seed * 7.13 + salt * 3.71 + 1.3, j * 11.17 + salt * 5.93 + 2.7));
}

float waxRunoffSpoutAngle(int k, float seed) {
    float slot = mod(2. * float(k), 6.) + (k >= 3 ? 1. : 0.);
    return local_TAU * (slot + .5 + .3 * (waxRunoffHash(float(k), 0., seed, 1.) - .5)) / 6. + seed * 2.39;
}

float waxRunoffSpoutOpen(int k, float seed) { return .26 + .1 * float(k) + .03 * waxRunoffHash(float(k), 0., seed, 2.); }

vec2 waxRunoffRimTop(vec3 p, WaxRunoffState st, WaxRunoffSpec s) {
    float r = length(p.xz), rm = max(r, .5 * st.R);
    vec2 c = p.xz / rm;
    float A = st.rise * s.riseVar / 1.65;
    vec2 c2 = vec2(c.x * c.x - c.y * c.y, 2. * c.x * c.y);
    vec2 c4 = vec2(c2.x * c2.x - c2.y * c2.y, 2. * c2.x * c2.y);
    float yr = st.yP + st.rise + A * (waxRunoffRing(c, s.seed + 5.) + .45 * waxRunoffRing(c2, s.seed + 9.)
                                      + .2 * waxRunoffRing(c4, s.seed + 13.));
    float gr = A * waxRunoffRingSlope * (1. + .45 * 2. + .2 * 4.) / rm;
    float fz = 9. / st.R, aC = .022 * st.R * st.g;
    yr += aC * 2. * (vnoise(p.xz * fz + 3.7 * s.seed) - .5);
    gr += aC * 3. * fz;
    float y = yr, G = gr;
    float wC = .12 * st.R + .9 * s.width * st.R, wS = 2.2 * wC;
    for (int k = 0; k < 6; k++) {
        if (float(k) >= s.spouts) break;
        float o = smoothstep(0., .06, st.run - waxRunoffSpoutOpen(k, s.seed));
        if (o <= 0.) continue;
        float th = waxRunoffSpoutAngle(k, s.seed);
        vec2 dir = vec2(cos(th), sin(th));
        float x = dot(p.xz, dir), z = dot(p.xz, vec2(-dir.y, dir.x));
        float lat = x > 0. ? abs(z) : r;
        if (lat < 4.5 * wS) {
            float l2 = lat * lat, iwC = 1. / wC, iwS = 1. / wS;
            float e1 = exp(-l2 * (iwC * iwC)), e2 = exp(-l2 * (iwS * iwS));
            float g = .7 * e1 + .3 * e2;
            float gp = .7 * max(2. * lat * (iwC * iwC) * e1, .858 * iwC * sqrt(sqrt(e1)))
                     + .3 * max(2. * lat * (iwS * iwS) * e2, .858 * iwS * sqrt(sqrt(e2)));
            float dy = max(y - st.yN, 0.);
            G = (1. - o * g) * G + o * dy * gp;
            y -= o * dy * g;
        }
    }
    return vec2(y, G);
}

float waxRunoffPoolRadius(vec2 c, WaxRunoffState st, WaxRunoffSpec s) {
    float w = st.wallW * (1. + s.wallVar * (.65 * waxRunoffRing(c, s.seed + 17.)
                                          + .35 * waxRunoffRing(vec2(c.x * c.x - c.y * c.y, 2. * c.x * c.y), s.seed + 19.)));
    return mix(.3 * st.R, st.R - w, st.g);
}

float waxRunoffCavity(vec3 p, WaxRunoffState st, WaxRunoffSpec s, out float rp0) {
    float r = length(p.xz);
    vec2 c = p.xz / max(r, .5 * st.R);
    rp0 = waxRunoffPoolRadius(c, st, s);
    float lift = sat((p.y - st.yP) / max(st.rise, .1 * st.R));
    float rpI = rp0 - s.curl * st.wallW * st.g * lift * lift;
    float yB = st.yP - st.D * (.78 + .22 * exp(-r * r / (.16 * st.R * st.R)));
    return smax(r - rpI, (yB - p.y) / 1.02, max(.8 * st.D, 1e-4));
}

float waxRunoffBody(vec3 p, WaxRunoffState st, WaxRunoffSpec s, out float rp0, out float dCav) {
    float r = length(p.xz);
    vec2 top = waxRunoffRimTop(p, st, s);
    float dTop = (p.y - top.x) / sqrt(1. + top.y * top.y);
    float lift = sat((p.y - st.yP) / max(st.rise, .1 * st.R));
    float body = smax(r - st.R + .3 * st.wallW * st.g * lift * lift, dTop, st.kEdge);
    body = max(body, -p.y);
    dCav = waxRunoffCavity(p, st, s, rp0);
    return smax(body, -dCav, st.kLip);
}

float sdBox(vec3 p, vec3 b) { vec3 q = abs(p) - b; return length(max(q, 0.)) + min(max(q.x, max(q.y, q.z)), 0.); }

float waxRunoffRoundCone(vec3 p, vec3 a, vec3 b, float r1, float r2) {
    vec3 ba = b - a;
    float l2 = dot(ba, ba), rr = r1 - r2, a2 = l2 - rr * rr;
    if (a2 <= 1e-10) return min(length(p - a) - r1, length(p - b) - r2);
    float il2 = 1. / l2;
    vec3 pa = p - a;
    float y = dot(pa, ba), z = y - l2;
    vec3 xv = pa * l2 - ba * y;
    float x2 = dot(xv, xv), y2 = y * y * l2, z2 = z * z * l2;
    float k = sign(rr) * rr * rr * x2;
    if (sign(z) * a2 * z2 > k) return sqrt(x2 + z2) * il2 - r2;
    if (sign(y) * a2 * y2 < k) return sqrt(x2 + y2) * il2 - r1;
    return (sqrt(x2 * a2 * il2) + y * rr) * il2 - r1;
}

float waxRunoffSegT(vec3 p, vec3 a, vec3 b) {
    vec3 ba = b - a;
    return clamp(dot(p - a, ba) / max(dot(ba, ba), 1e-10), 0., 1.);
}

vec2 waxRunoffAH(float u, float j, WaxRunoffSpec s, float R) {
    float sc = 1. - .18 * j;
    return vec2(s.width * R * sc * (.75 + .45 * u), s.thick * R * sc * (.45 + .7 * u * u));
}

vec2 waxRunoffCap(vec2 ah) {
    float h = max(ah.y, 1e-5);
    float rho = (ah.x * ah.x + h * h) / (2. * h);
    return vec2(rho, rho - h);
}

WaxRunoffPass waxRunoffPassOf(int k, int j, WaxRunoffState st, WaxRunoffSpec s) {
    WaxRunoffPass q;
    float fk = float(k), fj = float(j);
    q.tau = waxRunoffSpoutOpen(k, s.seed) + .02 + .1 * fj + .03 * waxRunoffHash(fk, fj, s.seed, 3.);
    float gt = sat((st.run - q.tau) / .25);
    float hl = waxRunoffHash(fk, fj, s.seed, 4.);
    float lmax = s.reach * st.H * (j == 0 ? mix(.35, 1.5, hl) : (j == 1 ? mix(.2, .95, hl) : mix(.15, .7, hl)));
    float L = lmax * (1. - (1. - gt) * (1. - gt));
    q.yStart = st.H - s.burn * st.R * q.tau - .012 * st.R;
    float yTop = st.yN;
    float bead = s.bead * st.R * (1. - .15 * fj);
    float foot = .7 * bead;
    float y0 = q.yStart - L;
    q.yEnd = max(y0, foot);
    q.excess = max(foot - y0, 0.);
    q.span = max(yTop - q.yEnd, 0.);
    q.on = sat(gt * 6.) * sat(q.span / (.25 * st.R)) * step(fj + .5, s.passes);
    q.on *= step(1e-6, s.width * s.thick);
    q.rhoE = min(bead * (1. - .45 * sat(q.excess / (.15 * st.R))), .12 * q.span) * q.on;
    q.hE = .95 * q.rhoE;
    return q;
}

float waxRunoffPassHeight(float y, float j, WaxRunoffPass q, WaxRunoffSpec s, float R) {
    if (q.on <= 0.) return 0.;
    float yEc = q.yEnd + .9 * q.rhoE;
    if (y < yEc) { float v = (yEc - y) / max(q.rhoE, 1e-5); return q.hE * sqrt(max(1. - v * v, 0.)); }
    float u = sat((q.yStart - y) / max(q.yStart - q.yEnd, 1e-5));
    return q.on * waxRunoffAH(u, j, s, R).y;
}

float waxRunoffMeanderPh(float y, float ph, WaxRunoffState st, WaxRunoffSpec s) {
    float f = 4.2 / st.H;
    float m = sin(y * f + ph) + .5 * sin(y * 2.3 * f + 2. * ph);
    return s.meander * st.R * m * sat((st.yN - y) / (.3 * st.R));
}

WaxRunoffFlowHit waxRunoffFlows(vec3 p, WaxRunoffState st, WaxRunoffSpec s) {
    WaxRunoffFlowHit o = WaxRunoffFlowHit(1e3, -1., 0., 0., 0., 1., vec3(0, -1, 0));
    if (s.width * s.thick <= 0.) return o;
    float R = st.R;
    for (int k = 0; k < 6; k++) {
        if (float(k) >= s.spouts) break;
        float oo = smoothstep(0., .06, st.run - waxRunoffSpoutOpen(k, s.seed));
        if (oo <= 0.) continue;
        float fk = float(k);
        float th = waxRunoffSpoutAngle(k, s.seed);
        vec2 dir = vec2(cos(th), sin(th)), per = vec2(-dir.y, dir.x);
        vec3 q = vec3(dot(p.xz, dir), p.y, dot(p.xz, per));
        float zx = 1.6 * s.meander * R + 1.2 * s.width * R + 2.2 * s.bead * R + .05 * R;
        float xo = R + 3. * s.thick * R + 2.2 * s.bead * R + .05 * R;
        vec3 bmin = vec3(R - .62 * R - st.wallW, -.05 * R, -zx), bmax = vec3(xo, st.yN + .4 * R, zx);
        float bd = sdBox(q - .5 * (bmin + bmax), .5 * (bmax - bmin));
        if (bd > .4 * R || bd >= o.d) { o.d = min(o.d, bd); continue; }
        float mPh = local_TAU * waxRunoffHash(fk, 0., s.seed, 6.);
        vec2 tC = waxRunoffCap(waxRunoffAH(0., 0., s, R) * oo);
        vec3 T1 = vec3(R - .7 * tC.y, st.yN - .7 * tC.y, 0.);
        float rT = tC.x;
        WaxRunoffPass prev0, prev1;
        prev0.on = 0.; prev1.on = 0.;
        for (int j = 0; j < 3; j++) {
            WaxRunoffPass ps = waxRunoffPassOf(k, j, st, s);
            float rhoMax = max(max(rT, ps.rhoE), max(waxRunoffCap(waxRunoffAH(0., float(j), s, R)).x,
                                                     waxRunoffCap(waxRunoffAH(1., float(j), s, R)).x));
            if (ps.on > 0. && max(ps.yEnd - q.y, q.y - st.yN) - 2. * rhoMax < o.d) {
                float fj = float(j);
                float side = j == 1 ? .5 : (j == 2 ? -.4 : 0.);
                float w0 = sat(1. - side * side), w1 = sat(1. - (side - .5) * (side - .5));
                float yTop = st.yN, span = ps.span;
                float yEc = ps.yEnd + .9 * ps.rhoE;
                float ageP = sat(1. - (st.run - ps.tau) * 1.6);
                vec3 prevPt = T1; float prevR = rT; float sAcc = 0.;
                for (int i = 0; i <= 5; i++) {
                    vec3 pt; float rr;
                    if (i < 5) {
                        float y = mix(yTop - .1 * span, yEc + 1.6 * ps.rhoE, float(i) / 4.);
                        float u = sat((ps.yStart - y) / max(ps.yStart - ps.yEnd, 1e-5));
                        vec2 ah = waxRunoffAH(u, fj, s, R) * ps.on;
                        vec2 cp = waxRunoffCap(ah);
                        float z = waxRunoffMeanderPh(y, mPh, st, s) + side * ah.x * sat((yTop - y) / (.4 * R));
                        float off = .85 * (w0 * waxRunoffPassHeight(y, 0., prev0, s, R) + w1 * waxRunoffPassHeight(y, 1., prev1, s, R));
                        pt = vec3(sqrt(max(R * R - z * z, 0.)) - cp.y + off, y, z);
                        rr = cp.x;
                    } else {
                        float z = waxRunoffMeanderPh(yEc, mPh, st, s) + side * s.width * R;
                        float off = .85 * (w0 * waxRunoffPassHeight(yEc, 0., prev0, s, R) + w1 * waxRunoffPassHeight(yEc, 1., prev1, s, R));
                        pt = vec3(sqrt(max(R * R - z * z, 0.)) - (ps.rhoE - ps.hE) + off, yEc, z);
                        rr = ps.rhoE;
                    }
                    float segL = length(pt - prevPt);
                    float r0 = clamp(prevR, rr - .95 * segL, rr + .95 * segL);
                    vec3 bl = max(max(min(prevPt, pt) - q, q - max(prevPt, pt)), 0.);
                    float dd = length(bl) - max(r0, rr) > o.d ? 1e3 : waxRunoffRoundCone(q, prevPt, pt, r0, rr);
                    if (dd < o.d - .003 * R) {
                        float tt = waxRunoffSegT(q, prevPt, pt);
                        vec3 tg = (pt - prevPt) / max(segL, 1e-6);
                        o.id = fk + .25 * fj;
                        o.s = sAcc + tt * segL;
                        o.bead = i == 5 ? smoothstep(.2, .8, tt) : 0.;
                        o.h = i == 5 ? ps.hE : mix(prevR, rr, tt) * .5;
                        o.age = ageP;
                        o.flow = normalize(vec3(tg.x * dir.x - tg.z * dir.y, tg.y, tg.x * dir.y + tg.z * dir.x));
                    }
                    o.d = min(o.d, dd);
                    sAcc += segL;
                    prevPt = pt; prevR = rr;
                }
            }
            if (j == 0) prev0 = ps; else if (j == 1) prev1 = ps;
        }
    }
    return o;
}

float waxRunoffMeander(float y, float k, WaxRunoffState st, WaxRunoffSpec s) {
    return waxRunoffMeanderPh(y, local_TAU * waxRunoffHash(k, 0., s.seed, 6.), st, s);
}

WaxRunoffPuddleHit waxRunoffPuddle(vec3 p, WaxRunoffState st, WaxRunoffSpec s) {
    WaxRunoffPuddleHit o = WaxRunoffPuddleHit(1e3, 0., vec3(1, 0, 0), 1.);
    float R = st.R, T0 = s.puddleThick * R;
    if (s.puddle * T0 <= 0.) return o;
    float tMax = 6. * T0;
    if (p.y > tMax + .3 * R) { o.d = p.y - tMax; return o; }
    float r = length(p.xz);
    if (r > 3.2 * R) { o.d = max(r - 3.1 * R, p.y - tMax); return o; }
    float Hs = 0., G = 0., eMin = 1e3, ageMin = 1.;
    vec2 fl = vec2(0);
    for (int k = 0; k < 6; k++) {
        if (float(k) >= s.spouts) break;
        if (st.run < waxRunoffSpoutOpen(k, s.seed)) continue;
        float th = waxRunoffSpoutAngle(k, s.seed);
        vec2 dir = vec2(cos(th), sin(th)), per = vec2(-dir.y, dir.x);
        vec2 q = vec2(dot(p.xz, dir), dot(p.xz, per));
        float zb = waxRunoffMeander(0., float(k), st, s);
        for (int j = 0; j < 3; j++) {
            WaxRunoffPass ps = waxRunoffPassOf(k, j, st, s);
            if (ps.on <= 0. || ps.excess <= 0.) continue;
            float fj = float(j);
            float S = .6 * s.puddle * R * sqrt(sat(ps.excess / (.5 * st.H))) * (1. - .22 * fj);
            float h1 = waxRunoffHash(float(k), fj, s.seed, 8.), h2 = waxRunoffHash(float(k), fj, s.seed, 9.);
            float side = j == 1 ? .5 : (j == 2 ? -.4 : 0.);
            vec2 c0 = vec2(R + .3 * S, zb + side * s.width * R);
            float sg = h1 < .5 ? -1. : 1.;
            float e = length(q - c0) - .62 * S;
            e = smin(e, length(q - c0 - vec2(-.2 * S, sg * (.45 + .2 * h2) * S)) - .4 * S, .45 * S + 1e-5);
            float T = T0 * (.75 + .25 * sat(S / R)) * (j == 0 ? 1. : .5);
            float W = 3.5 * T;
            float x = sat(-e / W);
            float fz = 5. / R;
            Hs += T * (1. - (1. - x) * (1. - x)) + .1 * T * x * (vnoise(q * fz + 7.3 * float(k) + 3.1 * fj) - .5);
            G += (2. * T / W * (1. - x) + .1 * T * x * 1.9 * fz) * sat(1. - e / (3. * W));
            eMin = min(eMin, e);
            if (e < 0.) { ageMin = min(ageMin, sat(1. - (st.run - ps.tau) * 1.6)); fl += (q - c0).x * dir + (q - c0).y * per; }
        }
    }
    if (eMin > 1e2) return o;
    o.d = max(max((p.y - Hs) / sqrt(1. + G * G), eMin), -p.y - .2 * R);
    o.h = Hs;
    o.age = ageMin;
    o.flow = dot(fl, fl) > 1e-12 ? normalize(vec3(fl.x, 0., fl.y)) : vec3(p.xz / max(r, 1e-5), 0.).xzy;
    return o;
}

float waxRunoffSolid(vec3 p, float radius, float height, float run, WaxRunoffSpec s) {
    WaxRunoffState st = waxRunoffStateOf(radius, height, run, s);
    float far = max(length(p.xz) - 3.2 * radius, p.y - height - .3 * radius);
    if (far > .5 * radius) return far;
    float rp0, dCav;
    float body = waxRunoffBody(p, st, s, rp0, dCav);
    float d = smin(body, waxRunoffFlows(p, st, s).d, .5 * s.width * radius + 1e-5);
    return smin(d, waxRunoffPuddle(p, st, s).d, .6 * s.puddleThick * radius + 1e-5);
}

float specimenDistance(vec3 p) { return waxRunoffSolid(p,.36,1.15,.82,waxRunoffSpec()); }

WaxRunoffWick waxRunoffWickOf(WaxRunoffState st, WaxRunoffSpec s) {
    WaxRunoffWick w;
    float R = st.R, Lw = max(s.wick * R, .02 * R);
    float curl = s.wickCurl * smoothstep(0., .2, st.run);
    float ph = local_TAU * waxRunoffHash(0., 0., s.seed, 11.) + 2.1;
    vec3 d = vec3(cos(ph), 0., sin(ph));
    float a1 = .35 * curl, a2 = 1.1 * curl;
    w.w0 = vec3(0., st.yP - st.D - .15 * R, 0.);
    w.w1 = vec3(0., st.yP + .3 * Lw, 0.);
    w.w2 = w.w1 + .38 * Lw * (sin(a1) * d + vec3(0., cos(a1), 0.));
    w.w3 = w.w2 + .32 * Lw * (sin(a2) * d + vec3(0., cos(a2), 0.));
    w.rw = .028 * R;
    w.rb = w.rw * (1. + .75 * sat(st.run * 5.));
    return w;
}

float waxRunoffWickDist(vec3 p, WaxRunoffWick w, out float wt) {
    float d0 = waxRunoffRoundCone(p, w.w0, w.w1, w.rw, w.rw);
    float d1 = waxRunoffRoundCone(p, w.w1, w.w2, w.rw, w.rw);
    float d2 = waxRunoffRoundCone(p, w.w2, w.w3, w.rw, .9 * w.rw);
    float d3 = length(p - w.w3) - w.rb;
    float l1 = length(w.w2 - w.w1), l2 = length(w.w3 - w.w2), lt = .3 / .38 * l1 + l1 + l2;
    float a0 = (waxRunoffSegT(p, w.w0, w.w1) - 1.) * length(w.w1 - w.w0) + .3 / .38 * l1;
    float a1 = .3 / .38 * l1 + waxRunoffSegT(p, w.w1, w.w2) * l1;
    float a2 = .3 / .38 * l1 + l1 + waxRunoffSegT(p, w.w2, w.w3) * l2;
    float d = d0; wt = a0;
    if (d1 < d) { d = d1; wt = a1; }
    if (d2 < d) { d = d2; wt = a2; }
    if (d3 < d) { d = d3; wt = lt; }
    wt /= max(lt, 1e-5);
    return d;
}

WaxRunoff waxRunoff(vec3 p, float radius, float height, float run, WaxRunoffSpec s) {
    WaxRunoffState st = waxRunoffStateOf(radius, height, run, s);
    float R = radius;
    WaxRunoff o;
    float rr = length(p.xz);
    float far = max(rr - 3.2 * R, p.y - height - (s.wick + .3) * R);
    if (far > .5 * R) {
        o.d = far; o.solid = far; o.liquid = 1e3; o.wickD = 1e3;
        o.drip = 0.; o.pool = 0.; o.age = 1.; o.rim = 0.; o.wick = 0.; o.wickT = 0.;
        o.dripId = -1.; o.dripS = 0.; o.bead = 0.; o.puddle = 0.; o.thick = R; o.flow = vec3(0, -1, 0);
        return o;
    }
    float rp0, dCav;
    float body = waxRunoffBody(p, st, s, rp0, dCav);
    WaxRunoffFlowHit fh = waxRunoffFlows(p, st, s);
    WaxRunoffPuddleHit ph = waxRunoffPuddle(p, st, s);
    float kf = .8 * s.width * R + 1e-5;
    float solid = smin(body, fh.d, kf);
    solid = smin(solid, ph.d, .6 * s.puddleThick * R + 1e-5);
    float liq = 1e3;
    if (st.D > 1e-5) {
        float yL = st.yP + st.men * exp(-max(rp0 - rr, 0.) / (.05 * R)) + .6 * st.men * exp(-rr / (.06 * R));
        liq = max(dCav - .006 * R, (p.y - yL) / 1.12);
        float wC = .12 * R + .9 * s.width * R;
        for (int k = 0; k < 6; k++) {
            if (float(k) >= s.spouts) break;
            float oo = smoothstep(0., .06, st.run - waxRunoffSpoutOpen(k, s.seed));
            if (oo <= 0.) continue;
            float th = waxRunoffSpoutAngle(k, s.seed);
            vec2 dir = vec2(cos(th), sin(th));
            float x = dot(p.xz, dir), z = dot(p.xz, vec2(-dir.y, dir.x));
            float sheet = smax(x - R + .4 * st.kEdge, (p.y - yL) / 1.12, .03 * R);
            sheet = max(sheet, max(abs(z) - .5 * wC * oo, max(rp0 - .15 * R - x, st.yN - p.y)));
            liq = min(liq, sheet);
        }
    }
    float wt;
    WaxRunoffWick wk = waxRunoffWickOf(st, s);
    float dw = waxRunoffWickDist(p, wk, wt);
    o.solid = solid; o.liquid = liq; o.wickD = dw;
    o.d = min(solid, min(liq, dw));
    float onW = step(dw, min(solid, liq) + 1e-6);
    float onL = (1. - onW) * step(liq, solid);
    float onS = (1. - onW) * (1. - onL);
    float mDrip = onS * smoothstep(-.3 * kf, .3 * kf, body - fh.d) * smoothstep(-.3 * kf, .3 * kf, ph.d - fh.d);
    float mPud = onS * smoothstep(-.3 * kf, .3 * kf, min(body, fh.d) - ph.d);
    o.wick = onW;
    o.wickT = wt;
    o.pool = onL;
    o.drip = mDrip * fh.h;
    o.dripId = mDrip > .5 ? fh.id : -1.;
    o.dripS = fh.s;
    o.bead = mDrip * fh.bead;
    o.puddle = mPud;
    o.rim = onS * (1. - mDrip) * (1. - mPud) * smoothstep(st.yP - .06 * R, st.yP + .02 * R, p.y) * step(.5 * R, rr) * st.g;
    o.age = onL > .5 ? 0. : mix(mix(1., fh.age, mDrip), ph.age, mPud);
    o.thick = mix(mix(mix(R, st.wallW, o.rim), 2. * fh.h, mDrip), max(ph.h, .3 * s.puddleThick * R), mPud);
    o.flow = mPud > .5 ? ph.flow : (mDrip > .5 ? fh.flow : vec3(0, -1, 0));
    return o;
}

WaxRunoff waxRunoff(vec3 p, float radius, float height, float run) {
    return waxRunoff(p, radius, height, run, waxRunoffSpec());
}

vec3 specimenAlbedo(vec3 p,vec3 n,vec3 v) {
    WaxRunoff wax=waxRunoff(p,.36,1.15,.82);
    vec3 amber=mix(vec3(.67,.32,.085),vec3(.98,.71,.31),clamp(.3+.53*p.y+.2*wax.drip,0.,1.));
    return mix(amber,vec3(.07,.042,.025),wax.wick);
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
