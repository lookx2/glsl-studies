shader_type canvas_item;

render_mode unshaded, blend_disabled;

// Source: materials/lib/11_honeycomb.glsl. See THIRD_PARTY_NOTICES.txt.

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

struct PaperCellSpec {
    float glue;
    float freeRatio;
    float thick;
    float glueFilm;
    float bend;
    float fillet;
    float pull;
    vec2 ends;
    float decay;
    float strips;
    float periods;
    float cutPhase;
    float height;
    float cutVar;
    float burr;
    float buckle;
    float lean;
    float seed;
};

struct PaperCell {
    float d;
    float h;
    float fibre;
    float joint;
    float strip;
    float cell;
    float s;
    float v;
    float glue;
    float glueLine;
    float plies;
    float edge;
    vec3 tangent;
    vec3 normal;
    float side;
    float open;
    float row;
    float sd;
};

struct PaperCellLay { float g, gf, t, tg, S, A0, N, e0, e1, lam, den, off, r, sL, sR; };

struct PaperCellHit { float d; float s; float sd; vec2 tan; };

const vec3 specimenEye = vec3(1.19, 1.11, 1.57), specimenTarget = vec3(0.0, 0.1, 0.0);

const float specimenRadius = 1.18, specimenFloor = -0.06;

const float specimenGloss = 24.0, specimenSpecular = 0.1;

uniform vec2 uResolution;

struct GalleryState {
    vec4 galleryPixel;
    vec4 fragColor;
};

PaperCellSpec paperCellSpec() {
    return PaperCellSpec(.055, 1., .0028, .3, .14, 1.6,
                         .6667, vec2(.5), 4.,
                         12., 7., .25, .23,
                         .0015, .2, .1, .02, 0.);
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

float smin(float a, float b, float k) { float h = max(k - abs(a - b), 0.) / k; return min(a, b) - h * h * k * .25; }

float sdBox(vec3 p, vec3 b) { vec3 q = abs(p) - b; return length(max(q, 0.)) + min(max(q.x, max(q.y, q.z)), 0.); }

float fallstep(float lo, float hi, float x) { return 1. - smoothstep(lo, hi, x); }

float paperCellProf(PaperCellLay L, float m) {
    return 1. - (L.e0 * exp(-m / L.lam) + L.e1 * exp(-(L.N - m) / L.lam)) / L.den;
}

float paperCellInt(PaperCellLay L, float m) {
    return m - L.lam * (L.e0 * (1. - exp(-m / L.lam)) + L.e1 * (exp(-(L.N - m) / L.lam) - exp(-L.N / L.lam))) / L.den;
}

float paperCellZ(PaperCellLay L, float m) {
    float mc = clamp(m, 0., L.N);
    return m * (L.t + L.tg) + L.A0 * paperCellInt(L, mc) - L.off;
}

PaperCellLay paperCellLayout(PaperCellSpec sp) {
    PaperCellLay L;
    L.g = max(sp.glue, 1e-4);
    L.gf = L.g * max(sp.freeRatio, .05);
    L.t = max(sp.thick, 1e-5);
    L.tg = L.t * max(sp.glueFilm, 0.);
    L.S = 2. * L.g + 2. * L.gf;
    L.A0 = L.gf * sin(clamp(sp.pull, 0., 1.) * 1.5707963);
    L.N = max(floor(sp.strips + .5), 1.);
    L.e0 = clamp(sp.ends.x, 0., 1.);
    L.e1 = clamp(sp.ends.y, 0., 1.);
    L.lam = max(sp.decay, 1.);
    L.den = 1. + exp(-L.N / L.lam);
    L.off = 0.;
    L.off = .5 * (paperCellZ(L, L.N) - L.t - L.tg);
    L.r = clamp(sp.bend, 0., .45) * L.g;
    float c = sp.cutPhase * L.S, hl = .5 * max(sp.periods, .25) * L.S;
    L.sL = c - hl;
    L.sR = c + hl;
    return L;
}

vec2 hash22(vec2 p) { vec3 q = fract(vec3(p.xyx) * vec3(.1031, .1030, .0973)); q += dot(q, q.yzx + 33.33); return fract((q.xx + q.yz) * q.zy); }

float paperCellPitch(PaperCellLay L, float m) {
    float a = L.A0 * max(paperCellProf(L, m), 0.);
    return 2. * L.g + 2. * sqrt(max(L.gf * L.gf - a * a, 0.));
}

float paperCellCross(vec2 a, vec2 b) { return a.x * b.y - a.y * b.x; }

float paperCellXofS(PaperCellLay L, float s, float phi, float Pb, float Pt) {
    float sl = s - phi * L.S + .5 * L.g;
    float j = floor(sl / L.S), u = sl - j * L.S;
    float xb0 = (j + phi) * Pb, xt0 = (j + phi + .5) * Pt, xb1 = (j + 1. + phi) * Pb;
    float a = xb0 - .5 * L.g, b = xb0 + .5 * L.g, c = xt0 - .5 * L.g, d = xt0 + .5 * L.g, e = xb1 - .5 * L.g;
    float g1 = L.g, g2 = L.g + L.gf, g3 = 2. * L.g + L.gf;
    if (u < g1) return a + u;
    if (u < g2) return mix(b, c, (u - g1) / L.gf);
    if (u < g3) return c + (u - g2);
    return mix(d, e, (u - g3) / L.gf);
}

PaperCellHit paperCellStrip(vec2 q, float y, float k, PaperCellLay L, PaperCellSpec sp, float H, float th) {
    PaperCellHit R;
    R.d = 1e5; R.s = 0.; R.sd = 1.; R.tan = vec2(float(1), float(0));
    float phi = .5 * mod(k, 2.);
    float Pb = paperCellPitch(L, k), Pt = paperCellPitch(L, k + 1.);
    float zB = paperCellZ(L, k), zT = paperCellZ(L, k + 1.) - L.t - L.tg;
    float Ak = max(zT - zB, 0.);
    float hg = .5 * L.g, sOff = phi * L.S;
    float jA = floor((L.sL - sOff) / L.S + .5), jB = ceil((L.sR - sOff) / L.S - 1.5);
    float j0 = clamp(floor(q.x / Pb - phi), min(jA, jB), max(jA, jB));
    vec2 V[10];
    float Sv[10];
    for (int f = 0; f < 5; f++) {
        float ff = float(f);
        bool bot = (f & 1) == 1;
        float cx = (j0 + phi - .5 + .5 * ff) * (bot ? Pb : Pt);
        float cz = bot ? zB : zT;
        float sc = (j0 - .5 + .5 * ff) * L.S + sOff;
        V[2 * f] = vec2(cx - hg, cz);
        V[2 * f + 1] = vec2(cx + hg, cz);
        Sv[2 * f] = sc - hg;
        Sv[2 * f + 1] = sc + hg;
    }
    V[0].x += hg; Sv[0] += hg;
    V[9].x -= hg; Sv[9] -= hg;
    vec2 D[9];
    float Ln[9], tl[10], rr[10];
    for (int i = 0; i < 9; i++) {
        vec2 e = V[i + 1] - V[i];
        Ln[i] = max(length(e), 1e-7);
        D[i] = e / Ln[i];
    }
    tl[0] = 0.; tl[9] = 0.; rr[0] = 0.; rr[9] = 0.;
    for (int i = 1; i < 9; i += 2) {
        float th = abs(V[i + 1].y - V[i].y) / max(Ln[i] + (V[i + 1].x - V[i].x), 1e-7);
        float t = min(L.r * th, .45 * min(L.g, Ln[i]));
        float rad = th > 1e-4 ? t / th : 0.;
        tl[i] = t; tl[i + 1] = t; rr[i] = rad; rr[i + 1] = rad;
    }
    float amp = clamp(sp.buckle, 0., .3) * Ak;
    for (int i = 0; i < 9; i++) {
        float mat = (i & 1) == 1 ? (Sv[i + 1] - Sv[i]) / Ln[i] : 1.;
        vec2 A = V[i] + D[i] * tl[i], B = V[i + 1] - D[i] * tl[i + 1];
        float sa = Sv[i] + tl[i] * mat, sb = Sv[i + 1] - tl[i + 1] * mat;
        if (sb <= L.sL || sa >= L.sR) continue;
        float ds = max(sb - sa, 1e-7);
        float ua = clamp((L.sL - sa) / ds, 0., 1.), ub = clamp((L.sR - sa) / ds, 0., 1.);
        vec2 BA = B - A;
        float hr = dot(q - A, BA) / max(dot(BA, BA), 1e-14);
        float h = clamp(hr, ua, ub);
        vec2 cp = A + BA * h;
        float sd = (paperCellCross(D[i], q - A) >= 0. ? 1. : -1.) * length(q - cp);
        float w = 0.;
        if ((i & 1) == 1 && amp > 0.) {
            float sm = .5 * (sa + sb);
            vec2 rn = hash22(vec2(k * 1.37 + sp.seed, floor(sm * 4. / L.S + .5)));
            float sh = sa + (sb - sa) * h;
            w = amp * (2. * rn.x - 1.) * sin(3.14159265 * h) * (.75 + .25 * sin(6.2831853 * (y / H * .7 + rn.y)))
              * clamp(min(sh - L.sL, L.sR - sh) / (.3 * L.g), 0., 1.);
        }
        float pd = abs(sd - w) - th;
        if (ub < .99999) pd = max(pd, (hr - ub) * length(BA));
        if (ua > 1e-5) pd = max(pd, (ua - hr) * length(BA));
        if (pd < R.d) { R.d = pd; R.s = sa + (sb - sa) * h; R.sd = sd - w; R.tan = D[i]; }
    }
    for (int i = 1; i < 9; i++) {
        if (rr[i] <= 1e-7 || Sv[i] <= L.sL || Sv[i] >= L.sR) continue;
        vec2 dI = D[i - 1], dO = D[i];
        float turn = paperCellCross(dI, dO) >= 0. ? 1. : -1.;
        vec2 T1 = V[i] - dI * tl[i], T2 = V[i] + dO * tl[i];
        vec2 C = T1 + vec2(-dI.y, dI.x) * turn * rr[i];
        vec2 qa = q - C, a = T1 - C, b = T2 - C;
        if (paperCellCross(a, qa) * turn < 0. || paperCellCross(qa, b) * turn < 0.) continue;
        float lq = length(qa);
        float sd = turn * (rr[i] - lq);
        float pd = abs(sd) - th;
        if (pd < R.d) {
            vec2 ab = b - a;
            float fr = clamp(dot(qa - a, ab) / max(dot(ab, ab), 1e-14), 0., 1.);
            float mI = (i & 1) == 1 ? 1. : (Sv[i] - Sv[i - 1]) / Ln[i - 1];
            float mO = (i & 1) == 1 ? (Sv[i + 1] - Sv[i]) / Ln[i] : 1.;
            R.d = pd; R.sd = sd;
            R.s = mix(Sv[i] - tl[i] * mI, Sv[i] + tl[i] * mO, fr);
            R.tan = normalize(mix(dI, dO, fr));
        }
    }
    float jm = max(abs(L.sL), abs(L.sR)) / L.S + 1.;
    float back = max(abs(Pt - Pb) * jm - (.5 * Pt - L.g), 0.);
    float dz = max(max(zB - amp - q.y, q.y - zT - amp), 0.);
    if (Sv[0] > L.sL) {
        float xs = paperCellXofS(L, L.sL, phi, Pb, Pt) - back;
        R.d = min(R.d, length(vec2(max(max(xs - q.x, q.x - V[0].x - back), 0.), dz)) - amp - th);
    }
    if (Sv[9] < L.sR) {
        float xe = paperCellXofS(L, L.sR, phi, Pb, Pt) + back;
        R.d = min(R.d, length(vec2(max(max(V[9].x - back - q.x, q.x - xe), 0.), dz)) - amp - th);
    }
    return R;
}

float paperCellLip(PaperCellSpec sp) {
    float b = 3.14159265 * clamp(sp.buckle, 0., .3), c = .25 * clamp(sp.burr, 0., .6);
    float tg = max(sp.cutVar, 0.) * (2. * 2.5 * 1.5 + .1 * 600. * 1.5);
    return sqrt(1. + b * b + c * c + tg * tg) * (1. + 2.2 * clamp(sp.lean, 0., .2));
}

PaperCell paperCell(vec3 p, PaperCellSpec sp) {
    PaperCellLay L = paperCellLayout(sp);
    PaperCell R;
    R.d = 1e5; R.h = sp.height; R.fibre = .5; R.joint = 0.; R.strip = 0.; R.cell = 0.; R.s = 0.; R.v = 0.;
    R.glue = 0.; R.glueLine = 0.; R.plies = 1.; R.edge = 0.; R.tangent = vec3(1, 0, 0); R.normal = vec3(0, 0, 1);
    R.side = 1.; R.open = L.A0 / L.gf; R.row = 0.; R.sd = 0.;
    float H = max(sp.height, 1e-3);
    float lean = clamp(sp.lean, 0., .2), cutVar = max(sp.cutVar, 0.), burr = clamp(sp.burr, 0., .6);
    float kf = clamp(sp.fillet, 0., 2.) * (L.t + L.tg);
    float halfT = .5 * L.t;
    float marg = halfT * (1. + 2. * burr) + .25 * kf + 1e-5;
    float Lf = paperCellLip(sp);
    float wm = halfT * (1. + 2. * burr) + .25 * kf + clamp(sp.buckle, 0., .3) * L.A0 + 1e-5;
    vec3 wlo = vec3(min(L.sL, -.5 * L.g) - wm, 0., paperCellZ(L, 0.) - marg);
    vec3 whi = vec3(max(L.sR, .5 * L.g) + wm, H + 1.1 * cutVar, paperCellZ(L, L.N) - L.t - L.tg + marg);
    float dB = sdBox(p - .5 * (wlo + whi), .5 * (whi - wlo) + vec3(.5 * lean * H, 0., 0.));
    if (dB > .5 * L.g) { R.d = dB; return R; }
    vec3 w = p;
    w.x -= lean * (2. * vnoise(vec2(p.z * 1.7 + sp.seed, 3.1)) - 1.) * (p.y - .5 * H);
    float zA = paperCellZ(L, 0.), zN = paperCellZ(L, L.N), m;
    if (w.z <= zA) m = (w.z - zA) / (L.t + L.tg);
    else if (w.z >= zN) m = L.N + (w.z - zN) / (L.t + L.tg);
    else {
        float lo = 0., hi = L.N;
        m = (w.z - zA) / (zN - zA) * L.N;
        for (int i = 0; i < 5; i++) {
            float f = paperCellZ(L, m) - w.z;
            if (f > 0.) hi = m; else lo = m;
            float mn = m - f / (L.t + L.tg + L.A0 * max(paperCellProf(L, m), 0.));
            m = (mn >= lo && mn <= hi) ? mn : .5 * (lo + hi);
        }
    }
    float k = clamp(floor(m), 0., L.N - 1.);
    float topB = H + cutVar * (2. * vnoise(w.xz * 2.5 + sp.seed) - 1.)
               + .1 * cutVar * (vnoise(w.xz * 600. + sp.seed) - .5);
    float bt = halfT * (1. + burr * (exp(-max(topB - w.y, 0.) / (2. * L.t)) + exp(-max(w.y, 0.) / (2. * L.t))));
    float dU = 1e5, best = 1e5, kb = k;
    PaperCellHit B;
    B.d = 1e5; B.s = 0.; B.sd = 1.; B.tan = vec2(float(1), float(0));
    for (int i = -1; i <= 1; i++) {
        float kk = k + float(i);
        if (kk < 0. || kk > L.N - 1.) continue;
        PaperCellHit hh = paperCellStrip(w.xz, w.y, kk, L, sp, H, bt);
        float d2 = hh.d;
        dU = kf > 0. ? smin(dU, d2, kf) : min(dU, d2);
        if (d2 < best) { best = d2; B = hh; kb = kk; }
    }
    float bcut = max(w.y - topB, -w.y);
    dU = min(max(dU, bcut), 0.) + length(max(vec2(dU, bcut), 0.));
    if (k >= 2.) {
        vec3 hi = vec3(whi.xy, clamp(paperCellZ(L, m - 1.) - L.t - L.tg + marg, wlo.z, whi.z));
        dU = min(dU, sdBox(w - .5 * (wlo + hi), .5 * (hi - wlo)));
    }
    if (k <= L.N - 3.) {
        vec3 lo = vec3(wlo.xy, clamp(paperCellZ(L, m + 1.) - marg, wlo.z, whi.z));
        dU = min(dU, sdBox(w - .5 * (lo + whi), .5 * (whi - lo)));
    }
    R.d = dU / Lf;
    float phi = .5 * mod(kb, 2.);
    float sl = B.s - phi * L.S;
    float hg = .5 * L.g, fw = max(L.r * .9, .15 * L.g);
    float dBot = abs(sl - L.S * floor(sl / L.S + .5));
    float dTop = abs(sl - L.S * (floor(sl / L.S) + .5));
    float gB = (kb > 0. ? 1. : 0.) * fallstep(hg, hg + fw, dBot);
    float gT = (kb < L.N - 1. ? 1. : 0.) * fallstep(hg, hg + fw, dTop);
    R.glue = max(gB, gT);
    R.joint = R.glue;
    R.plies = 1. + R.glue;
    R.side = B.sd >= 0. ? 1. : -1.;
    float onGlueSide = gT * step(0., B.sd) + gB * step(B.sd, 0.);
    float dPaper = abs(B.sd) - bt;
    R.glueLine = onGlueSide * smoothstep(-.2 * L.t, 0., dPaper);
    R.strip = kb;
    R.s = B.s;
    R.h = topB;
    R.v = clamp(w.y / H, 0., 1.);
    R.sd = B.sd;
    R.tangent = vec3(B.tan.x, 0., B.tan.y);
    R.normal = R.side * vec3(-B.tan.y, 0., B.tan.x);
    R.open = (paperCellZ(L, kb + 1.) - paperCellZ(L, kb) - L.t - L.tg) / L.gf;
    float ew = .6 * L.t;
    R.edge = max(max(fallstep(0., ew, topB - w.y), fallstep(0., ew, w.y)),
                 fallstep(0., ew, min(B.s - L.sL, L.sR - B.s)));
    R.row = R.side > 0. ? kb : kb - 1.;
    float sc = R.side > 0. ? L.S * floor(sl / L.S + .5) : L.S * (floor(sl / L.S) + .5);
    R.cell = hash12(vec2(R.row * 1.17 + sp.seed, floor(2. * (sc + phi * L.S) / L.S + .5)));
    R.fibre = .6 * vnoise(vec2(B.s * 30., w.y * 420. + kb * 17.)) + .4 * vnoise(vec2(B.s * 6., w.y * 45. + kb * 3.));
    return R;
}

PaperCell paperCell(vec3 p, float pitch, float web, float pull) {
    PaperCellSpec s = paperCellSpec();
    s.glue = max(pitch, 1e-3) / 3.;
    s.thick = max(web, 1e-5);
    s.pull = clamp(pull / 1.5, 0., 1.);
    return paperCell(p, s);
}

PaperCell paperCell(vec3 p, float pitch, float web, float pull, PaperCellSpec s) {
    s.glue = max(pitch, 1e-3) / 3.;
    s.thick = max(web, 1e-5);
    s.pull = clamp(pull / 1.5, 0., 1.);
    return paperCell(p, s);
}

float specimenDistance(vec3 p) { return paperCell(p,paperCellSpec()).d; }

vec3 specimenAlbedo(vec3 p,vec3 n,vec3 v) {
    PaperCell c=paperCell(p,paperCellSpec());
    return mix(vec3(.46,.29,.13),vec3(.80,.62,.35),clamp(.5+.4*c.fibre-.2*c.glue,0.,1.));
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
