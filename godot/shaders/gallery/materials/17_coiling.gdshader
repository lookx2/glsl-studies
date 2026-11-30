shader_type canvas_item;

render_mode unshaded, blend_disabled;

// Source: materials/lib/17_coiling.glsl. See THIRD_PARTY_NOTICES.txt.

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

struct RopeCoilSpec {
    float turns;
    float squash, softness;
    float lean, stagger, wander, wobble, pulse, buckle, taper;
    float startLength, startSpread, startShift;
    float lift, liftLength, finish, strandHeight, strandGauge;
    float fillet, meniscus, seed;
};

struct RopeCoil {
    float d, turn, contact, stripe;
    float s, angle, plate, rope, load, squash, part, overlap;
    vec3 T, N;
    vec2 uv;
};

struct RopeCoil_Ctx {
    float R, g, T, w, lf, cmr, phiRef, kf, km, lift, lip;
    RopeCoilSpec s;
};

struct RopeCoil_Sec { float h, hc, rr, ab, at, g; };

const vec3 specimenEye = vec3(1.39, 1.1, 1.72), specimenTarget = vec3(0.0, 0.38, 0.0);

const float specimenRadius = 1.26, specimenFloor = -0.008;

const float specimenGloss = 62.0, specimenSpecular = 0.55;

uniform vec2 uResolution;

struct GalleryState {
    vec4 ropeCoil_cK0;
    vec4 ropeCoil_cK1;
    vec3 ropeCoil_cPE;
    vec3 ropeCoil_cTE;
    vec2 ropeCoil_cQE;
    vec4 galleryPixel;
    vec4 fragColor;
};

float fallstep(float lo, float hi, float x) { return 1. - smoothstep(lo, hi, x); }

RopeCoilSpec ropeCoilSpec() {
    return RopeCoilSpec(3.13,
                        1., .8,
                        -.02, .2, .5, .15, .05, 0., .08,
                        6., 1.3, .7,
                        .8, .3, 0., 1.6, .55,
                        .22, .3, 0.);
}

float ropeCoil_smin(float a, float b, float k) {
    if (k <= 1e-6) return min(a, b);
    float h = max(k - abs(a - b), 0.) / k;
    return min(a, b) - h * h * k * .25;
}

float ropeCoil_trap(vec2 p, float r1, float r2, float he) {
    vec2 k1 = vec2(r2, he), k2 = vec2(r2 - r1, 2. * he);
    p.x = abs(p.x);
    vec2 ca = vec2(p.x - min(p.x, p.y < 0. ? r1 : r2), abs(p.y) - he);
    vec2 cb = p - k1 + k2 * clamp(dot(k1 - p, k2) / max(dot(k2, k2), 1e-12), 0., 1.);
    float sg = (cb.x < 0. && ca.y < 0.) ? -1. : 1.;
    return sg * sqrt(min(dot(ca, ca), dot(cb, cb)));
}

float ropeCoil_rest(float t, RopeCoil_Ctx c) { return 1. - smoothstep(c.T - c.lf, c.T, t); }

float ropeCoil_load(float t, RopeCoil_Ctx c) {
    float x = c.T - c.lf - t;
    float n = x >= 0. ? floor(x) + 1. : 0.;
    return n + ropeCoil_rest(t + n, c);
}

float ropeCoil_phi(float W) { return 1. - exp(-.35 * W); }

float ropeCoil_gauge(float t, RopeCoil_Ctx c) {
    float tt = clamp(t, 0., c.T);
    return c.g * (1. - c.s.taper * tt / c.T) * (1. + c.s.pulse * sin(local_TAU * (2.3 * t + .37 * c.s.seed)));
}

float ropeCoil_patch(float t, RopeCoil_Ctx c) {
    float W = ropeCoil_load(t, c);
    float f = mix(min(W, 1.), ropeCoil_phi(W) / c.phiRef, c.s.softness);
    return min(c.s.squash * c.cmr * f, 1.25) * ropeCoil_gauge(t, c);
}

float ropeCoil_lift(float t, RopeCoil_Ctx c) {
    float q = clamp((t - c.T + c.lf) / c.lf, 0., 1.);
    return c.lift * q * q;
}

float ropeCoil_radius(float t, float cw, RopeCoil_Ctx c) {
    RopeCoilSpec s = c.s;
    float a = local_TAU * t;
    vec2 e = vec2(cos(a), sin(a));
    vec2 o = vec2(sin(local_TAU * .13 * t + 1.3 + s.seed), sin(local_TAU * .17 * t + 4.1 + 2.3 * s.seed));
    float r = c.R * (1. + s.lean * t)
            + s.stagger * cw * cos(local_PI * t)
            + s.wander * c.g * dot(o, e)
            + s.wobble * c.g * sin(local_TAU * .61 * t + 2.2 + 1.7 * s.seed)
            + s.startShift * c.g * (1. - smoothstep(-c.w, .35, t));
    float x = clamp((t - c.T + 1.05) / .75, 0., 1.);
    r += s.buckle * c.g * sin(local_TAU * 4. * t) * 16. * x * x * (1. - x) * (1. - x);
    return r;
}

RopeCoil_Sec ropeCoil_section(float t, RopeCoil_Ctx c) {
    float g = ropeCoil_gauge(t, c);
    float ab = ropeCoil_patch(t, c), at = ropeCoil_patch(t + 1., c);
    float hc = .5 * abs(ab - at);
    float P = 2. * (ab + at) + 2. * sqrt(4. * hc * hc + (ab - at) * (ab - at));
    float A0 = 2. * hc * (ab + at) - local_PI * g * g;
    float rr = max((-P + sqrt(max(P * P - 4. * local_PI * A0, 0.))) / (2. * local_PI), .25 * g);
    float h = rr + hc;
    if (t < 0.) {
        float x = clamp((t + c.w) / c.w, 0., 1.);
        float prof = x * x * (3. - 2. * x);
        float xw = min(x / .4, 1.);
        h *= prof;
        ab = sqrt(xw * (2. - xw)) * (ab + c.s.startSpread * g * (1. - x * x) * (1. - x * x));
        at = min(at + abs(c.s.startShift) * g * (1. - prof), ab);
    } else {
        at = min(at, ab);
    }
    if (ab > at) at = max(at, .45 * ab); else ab = max(ab, .45 * at);
    hc = min(.5 * abs(ab - at), .2 * h);
    if (ab > at) at = max(at, ab - 2. * hc); else ab = max(ab, at - 2. * hc);
    return RopeCoil_Sec(h, hc, h - hc, ab, at, g);
}

RopeCoil_Ctx ropeCoil_ctx(float radius, float pitch, float gauge, RopeCoilSpec s) {
    RopeCoil_Ctx c;
    c.s = s;
    c.g = max(gauge, 1e-4);
    c.R = max(radius, 3. * c.g);
    c.T = max(s.turns, .5);
    c.w = clamp(max(s.startLength, 4.) * c.g / (local_TAU * c.R), .01, .45);
    c.lf = clamp(s.liftLength, .05, .6);
    float q = clamp(.5 * pitch / c.g, .55, 1.);
    c.cmr = local_PI * (1. - q * q) / (4. * q);
    c.phiRef = ropeCoil_phi(.5 * (c.T + 1.));
    c.kf = max(s.fillet, 0.) * c.g;
    c.km = max(s.meniscus, 0.) * c.g;
    c.lift = max(s.lift, 0.) * c.g;
    float m = c.g * (abs(s.buckle) * 4. * local_TAU + abs(s.wobble) * .61 * local_TAU + abs(s.wander) * 1.42 * 1.17 * local_TAU
                     + abs(s.stagger) * 1.25 * local_PI) / (.5 * local_TAU * c.R);
    c.lip = inversesqrt(1. + m * m);
    return c;
}

vec3 ropeCoil_bez(vec3 a, vec3 b, vec3 cc, vec3 d, float u) {
    float v = 1. - u;
    return v * v * v * a + 3. * v * v * u * b + 3. * v * u * u * cc + u * u * u * d;
}

RopeCoil ropeCoil(inout GalleryState invocation, vec3 p, float radius, float pitch, float gauge, RopeCoilSpec s) {
    RopeCoil_Ctx c = ropeCoil_ctx(radius, pitch, gauge, s);
    RopeCoil res;
    res.turn = 0.; res.contact = 0.; res.stripe = .5; res.s = 0.; res.angle = 0.; res.plate = 0.; res.rope = 0.;
    res.load = 0.; res.squash = 1.; res.part = 0.; res.overlap = 0.; res.T = vec3(1, 0, 0); res.N = vec3(0, 1, 0);
    res.uv = vec2(0);
    float gmax = c.g * (1. + abs(s.pulse));
    float wmax = gmax * (1.6 + max(s.startSpread, 0.));
    float yMax = 2. * gmax * (c.T + 1.) + c.lift;
    float offs = c.R * abs(s.lean) * c.T + (abs(s.stagger) * 1.25 + abs(s.wander) * 1.42 + abs(s.wobble)
               + abs(s.startShift) + abs(s.buckle)) * gmax;
    float rOut = c.R * (1. + max(s.lean, 0.) * c.T) + offs + wmax + c.km;
    float r = length(p.xz);
    float strandTop = yMax + max(s.strandHeight, 0.) * (1. - clamp(s.finish, 0., 1.)) + c.R;
    float outer = max(max(r - rOut, -p.y - c.km), p.y - strandTop - c.g);
    if (outer > .6 * c.R) { res.d = outer; return res; }
    vec4 ck0 = vec4(radius, pitch, gauge, s.turns + s.taper * 13. + s.pulse * 7. + s.squash * 19. + s.softness * 23.);
    vec4 ck1 = vec4(s.lean + s.stagger * 5. + s.wander * 11. + s.wobble * 17.,
                    s.startLength + s.startSpread * 3. + s.startShift * 7. + s.buckle * 13.,
                    s.lift + s.liftLength * 5., s.seed);
    vec3 PE, TE;
    float qEh, qEg;
    if (ck0 == invocation.ropeCoil_cK0 && ck1 == invocation.ropeCoil_cK1) {
        PE = invocation.ropeCoil_cPE; TE = invocation.ropeCoil_cTE; qEh = invocation.ropeCoil_cQE.x; qEg = invocation.ropeCoil_cQE.y;
    } else {
        float accE = 0.;
        float tE0 = c.T - floor(c.T + c.w);
        for (int j = 0; j < 12; j++) {
            float t = tE0 + float(j);
            if (t > c.T - .5) break;
            RopeCoil_Sec q = ropeCoil_section(t, c);
            accE += 2. * q.h;
        }
        RopeCoil_Sec qE = ropeCoil_section(c.T, c);
        float aE = local_TAU * c.T, caE = cos(aE), saE = sin(aE);
        float RE = ropeCoil_radius(c.T, ropeCoil_patch(c.T, c), c);
        float RE2 = ropeCoil_radius(c.T - .01, ropeCoil_patch(c.T - .01, c), c);
        float dRE = (RE - RE2) / .01;
        PE = vec3(RE * caE, accE + ropeCoil_lift(c.T, c) + qE.h, RE * saE);
        TE = normalize(vec3(dRE * caE - RE * local_TAU * saE, 2. * c.lift / c.lf, dRE * saE + RE * local_TAU * caE));
        qEh = qE.h; qEg = qE.g;
        invocation.ropeCoil_cK0 = ck0; invocation.ropeCoil_cK1 = ck1;
        invocation.ropeCoil_cPE = PE; invocation.ropeCoil_cTE = TE; invocation.ropeCoil_cQE = vec2(qEh, qEg);
    }
    float d = 1e5, best = 1e5, dPrev = 1e5;
    float plate = 0., rope = 0., overlap = 0.;
    float yTop = PE.y + qEh + gmax;
    float bv = p.y - yTop;
    if (bv < .3 * c.R) {
        float th = atan(p.z, p.x + 1e-9) / local_TAU;
        float t0 = th + ceil(-c.w - th);
        float acc = 0.;
        for (int k = 0; k < 12; k++) {
            float t = t0 + float(k);
            if (t > c.T + .5) break;
            float tc = min(t, c.T);
            RopeCoil_Sec q = ropeCoil_section(tc, c);
            float yb = acc + ropeCoil_lift(tc, c);
            float Rc = ropeCoil_radius(tc, q.ab, c);
            vec2 uv = vec2(r - Rc, p.y - yb - q.h);
            float dk = (ropeCoil_trap(uv, q.ab, q.at, q.hc) - q.rr) * c.lip;
            if (t > c.T) dk = max(dk, length(p - PE) - (q.ab + q.rr + q.hc));
            if (t > c.T - .25) dk = max(dk, dot(p - PE, TE));
            acc = yb + 2. * q.h;
            float W = ropeCoil_load(tc, c);
            float kk = c.kf * (.55 + .15 * min(W, 5.));
            if (k > 0) {
                overlap = max(overlap, min(-dk, -dPrev));
                rope = max(rope, fallstep(0., 1.2 * kk + 1e-5, max(dk, dPrev)));
            }
            d = ropeCoil_smin(d, dk, kk);
            if (dk < best) {
                best = dk;
                res.turn = tc;
                res.angle = atan(uv.y, uv.x);
                res.uv = uv;
                res.load = W;
                res.squash = q.h / max(q.g, 1e-5);
                res.part = t < 0. ? 1. : 0.;
                float a = local_TAU * tc;
                res.T = normalize(vec3(-sin(a), 0., cos(a)));
                res.N = vec3(cos(a), 0., sin(a));
                res.s = local_TAU * c.R * (tc + c.w);
                plate = yb < .5 * c.g ? fallstep(0., 1.2 * c.km + 1e-5, max(dk, p.y)) : 0.;
            }
            dPrev = dk;
        }
        if (c.km > 1e-6) d = max(ropeCoil_smin(d, p.y, c.km), d - c.km);
        d = mix(d, bv, smoothstep(.1 * c.R, .3 * c.R, bv));
    } else {
        d = bv;
    }
    float fin = clamp(s.finish, 0., 1.);
    vec3 P0 = PE, P1 = PE + TE * .55 * c.R;
    vec3 P3a = vec3(0., PE.y + .55 * c.R, 0.);
    vec3 P3b = PE + TE * .6 * c.R - vec3(0., .9 * c.lift + .4 * c.g, 0.);
    vec3 P3 = mix(P3a, P3b, fin);
    vec3 P2 = mix(P3a - vec3(0., .45 * c.R, 0.), P3b + vec3(0., .25 * c.R, 0.) - TE * .15 * c.R, fin);
    float gE = qEg, gS = max(s.strandGauge, .05) * c.g;
    float rEnd = mix(gS, .22 * gE, fin);
    vec3 bLo = min(min(P0, P1), min(P2, P3)), bHi = max(max(P0, P1), max(P2, P3));
    vec3 bq = max(max(bLo - p, p - bHi), 0.);
    float bezLB = length(bq) - max(gE, rEnd);
    float dT = 1e5, ub = 1., sT = 0.;
    vec3 Bq = P3, tanT = vec3(0, 1, 0);
    if (bezLB < d + c.kf || bezLB < best) {
        ub = 0.;
        float db = 1e9;
        for (int i = 0; i <= 6; i++) {
            float u = float(i) / 6.;
            vec3 w = ropeCoil_bez(P0, P1, P2, P3, u) - p;
            float e = dot(w, w);
            if (e < db) { db = e; ub = u; }
        }
        for (int i = 0; i < 4; i++) {
            float u = ub, v = 1. - u;
            vec3 B = ropeCoil_bez(P0, P1, P2, P3, u) - p;
            vec3 dB = 3. * (v * v * (P1 - P0) + 2. * v * u * (P2 - P1) + u * u * (P3 - P2));
            vec3 ddB = 6. * (v * (P2 - 2. * P1 + P0) + u * (P3 - 2. * P2 + P1));
            float f1 = dot(B, dB), f2 = dot(dB, dB) + dot(B, ddB);
            ub = clamp(u - f1 / max(f2, .25 * dot(dB, dB) + 1e-9), 0., 1.);
        }
        Bq = ropeCoil_bez(P0, P1, P2, P3, ub);
        float rad = mix(gE, rEnd, fin > .5 ? pow(ub, 1.5) : smoothstep(0., 1., ub));
        dT = length(p - Bq) - rad;
        tanT = normalize(3. * ((1. - ub) * (1. - ub) * (P1 - P0) + 2. * (1. - ub) * ub * (P2 - P1) + ub * ub * (P3 - P2)) + 1e-6);
    }
    float strandL = max(s.strandHeight, 0.) * (1. - fin);
    if (strandL > 1e-4) {
        float hy = clamp(p.y - P3.y, 0., strandL);
        float dS = length(vec2(length(p.xz - P3.xz), p.y - P3.y - hy)) - gS * (1. + .3 * hy / strandL);
        if (dS < dT) { dT = dS; tanT = vec3(0, 1, 0); sT = 1.; }
    }
    float dAll = dT < d + c.kf ? ropeCoil_smin(d, dT, c.kf * smoothstep(0., .25, ub)) : d;
    if (dT < best) {
        res.part = 2.;
        res.turn = c.T + ub;
        res.T = tanT;
        vec3 w = p - Bq;
        res.N = normalize(w - tanT * dot(w, tanT) + 1e-7);
        res.angle = atan(w.y, length(w.xz) * sign(dot(w.xz, PE.xz) + 1e-7));
        res.load = 0.;
        res.squash = 1.;
        res.s = local_TAU * c.R * (c.T + c.w) + ub * length(P3 - P0) * 1.2 + sT * (p.y - P3.y);
        res.uv = vec2(length(w), 0.);
        plate = 0.;
    }
    res.d = mix(dAll, outer, smoothstep(.2 * c.R, .6 * c.R, outer));
    res.plate = plate;
    res.rope = rope;
    res.overlap = max(overlap, 0.);
    res.contact = max(plate, rope);
    res.stripe = .5 + .5 * cos(7. * res.angle + 1.6 * sin(local_TAU * res.s / (12. * c.g)));
    return res;
}

RopeCoil ropeCoil(inout GalleryState invocation, vec3 p, float radius, float pitch, float gauge) {
    return ropeCoil(invocation, p, radius, pitch, gauge, ropeCoilSpec());
}

float specimenDistance(inout GalleryState invocation, vec3 p) { return ropeCoil(invocation, p,.52,.115,.081).d; }

vec3 specimenAlbedo(inout GalleryState invocation, vec3 p,vec3 n,vec3 v) {
    RopeCoil coil=ropeCoil(invocation, p,.52,.115,.081);
    return mix(vec3(.43,.14,.022),vec3(.94,.48,.097),clamp(.35+.4*coil.stripe+.2*n.y,0.,1.));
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
    invocation.ropeCoil_cK0 = vec4(-1.);
    invocation.ropeCoil_cK1 = vec4(-1.);
    invocation.galleryPixel = vec4(vec2(FRAGCOORD.x, uResolution.y - FRAGCOORD.y), 0., 1.);
    galleryMain(invocation);
    COLOR = invocation.fragColor;
}
