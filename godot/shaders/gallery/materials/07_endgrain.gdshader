shader_type canvas_item;

render_mode unshaded, blend_disabled;

// Source: materials/lib/07_endgrain.glsl. See THIRD_PARTY_NOTICES.txt.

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

struct WoodEndgrainSpec {
    float ringPitch, ringVar, eccentric, wobble, ringNoise;
    vec2 axisTilt; float axisBend;
    float earlyWidth, transition;
    float vesselRadius, vesselDensity, vesselJitter, vesselWander, tyloses;
    float lateVessel, flameDensity, flameSpacing, parenchyma;
    float rays, raySpacing, rayWidth, rayHeight, broadSpacing, broadWidth, broadHeight, rayDeflect, rayDip;
    float poreDepth, proud, heartRadius, seed;
};

struct Endgrain {
    float early;
    float pore;
    float ray;
    float ring;
    float grain;
    float phase;
    float density;
    float tone;
    float ringWidth;
    float radius;
    float vessel;
    float latePore;
    float tylose;
    float vesselRim;
    float vesselDepth;
    float rayBroad;
    float parenchyma;
    float flame;
    float heart;
    float height;
    vec3 grainDir;
    vec3 radialDir;
    vec3 tangentDir;
    vec3 color;
};

struct WoodEndgrainLook { vec3 albedo; float rough; };

const vec3 specimenEye = vec3(1.37, 1.31, 1.81), specimenTarget = vec3(0.0, 0.0, 0.0);

const float specimenRadius = 1.18, specimenFloor = -0.42;

const float specimenGloss = 32.0, specimenSpecular = 0.1;

uniform vec2 uResolution;

struct GalleryState {
    vec4 galleryPixel;
    vec4 fragColor;
};

float specimenBox(vec3 p, vec3 size) {
    vec3 d=abs(p)-size;
    return length(max(d,0.))+min(max(d.x,max(d.y,d.z)),0.);
}

float specimenDistance(vec3 p) { return specimenBox(p,vec3(.68,.39,.63))-.018; }

WoodEndgrainSpec woodEndgrainSpec() {
    return WoodEndgrainSpec(
        .03, .7, .10, .09, .12,
        vec2(.012, -.018), .015,
        .0075, .003,
        .0016, .92, .5, .0003, .35,
        .00045, .75, .006, .35,
        1., .0025, .00025, .006, .009, .0042, .08, .8, .06,
        .0007, .00004, 1e3, 0.);
}

float hash11(float p) { p = fract(p * .1031); p *= p + 33.33; p *= p + p; return fract(p); }

vec3 hash33(vec3 q) { q = fract(q * vec3(.1031, .1030, .0973)); q += dot(q, q.yxz + 33.33); return fract((q.xxy + q.yxx) * q.zyx); }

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

vec2 woodEndgrain_n1(float x) {
    float i = floor(x), f = x - i;
    float u = f * f * f * (f * (f * 6. - 15.) + 10.), du = 30. * f * f * (f * (f - 2.) + 1.);
    float a = smoothstep(.15, .85, hash11(i)), b = smoothstep(.15, .85, hash11(i + 1.));
    return vec2(a + (b - a) * u, (b - a) * du);
}

float woodEndgrain_cover(float d, float halfw, float a) {
    a = max(a, 1e-7);
    return clamp((min(d + halfw, a) - max(d - halfw, -a)) / (2. * a), 0., 1.);
}

float woodEndgrain_rays(float r, float theta, float z, float a, float push, WoodEndgrainSpec s,
                        bool broad, out float dip) {
    dip = 0.;
    float wid0 = broad ? s.broadWidth : s.rayWidth;
    if (wid0 <= 0. || s.rays <= 0.) return 0.;
    float rs = max(broad ? s.broadSpacing : s.raySpacing, 1e-4);
    float H = max(broad ? s.broadHeight : s.rayHeight, 1e-4);
    float pop = broad ? 1. : 0.;
    int span = broad ? 2 : 1;
    float ray = 0.;
    for (int mm = 0; mm < 14; mm++) {
        float m = float(mm);
        float nm = 8. * exp2(m);
        float rm = rs * nm / local_TAU;
        if (mm > 0 && r < .7 * rm) break;
        float u = theta / local_TAU * nm, cwr = local_TAU * r / nm;
        float i0 = floor(u);
        for (int di = -2; di <= 2; di++) {
            if (di < -span || di > span) continue;
            float i = i0 + float(di);
            if (mm > 0 && mod(i, 2.) < .5) continue;
            vec3 h = hash33(vec3(mod(i, nm) + .5, m * 7.3 + 1.1 + 31. * pop, s.seed + 11.7));
            if (broad && h.x < .2) continue;
            float rstart = mm == 0 ? 0. : rm * (.7 + .6 * h.y);
            float startT = smoothstep(rstart, rstart + (broad ? .08 : .02), r);
            if (startT <= 0.) continue;
            float zeta = z / H + h.z * 17. + (broad ? .2 * sin(r * 25. + h.y * 30.) : .45 * sin(r * 400. + h.y * 30.));
            float jz = floor(zeta), fz = zeta - jz - .5;
            vec3 h2 = hash33(vec3(mod(i, nm) + .5, jz + .5, m + s.seed * 3.1 + 5.3 + 17. * pop));
            float uc = i + .5 + (h.y - .5) * .3 + (h2.z - .5) * .15;
            float wan = broad ? .0007 * sin(r * 70. + h.x * 40.) : .00008 * sin(r * 300. + h.x * 40.);
            float dt = (u - uc) * cwr + wan - push;
            if (broad) {
                float zw = .5 - .5 * cos(local_TAU * (fz + .5));
                float wd = max(min(2.5 * s.broadWidth, .9 * rs), 1e-5);
                dip = max(dip, (1. - smoothstep(0., wd, abs(dt))) * zw * startT * (.5 + .5 * h2.z));
            }
            float hh = broad ? .5 * (.6 + .35 * h2.x) : .5 * (.35 + .6 * h2.x);
            float cz = (h2.y - .5) * (1. - 2. * hh);
            float lz = 1. - (fz - cz) * (fz - cz) / (hh * hh);
            if (lz <= 0.) continue;
            float wid = wid0 * (broad ? .45 + .95 * h2.z * h2.z : .7 + .6 * h2.z) * sqrt(lz) * startT;
            float c = broad ? (1. - smoothstep(.3, 1., abs(dt) / (.5 * wid + a))) * min(1., wid / (2. * a))
                            : woodEndgrain_cover(dt, .5 * wid, a);
            ray = max(ray, c);
        }
    }
    return ray * s.rays;
}

Endgrain woodEndgrain_eval(vec3 p, float px, WoodEndgrainSpec s, bool full) {
    float pitch = max(s.ringPitch, 1e-4);
    float sd = s.seed;
    float a = max(px, 1e-6) * .7;
    float z = p.z;
    vec2 ph = vec2(sd * 1.37 + .4, sd * 2.11 + 2.3);
    vec2 axis = s.axisTilt * z + s.axisBend * vec2(sin(z * 2.3 + ph.x), sin(z * 1.7 + ph.y));
    vec2 axisD = s.axisTilt + s.axisBend * vec2(2.3 * cos(z * 2.3 + ph.x), 1.7 * cos(z * 1.7 + ph.y));
    vec2 q = p.xy - axis;
    float r = length(q);
    vec2 dir = r > 1e-7 ? q / r : vec2(float(1), float(0));
    vec3 so = vec3(sd * 3.17, sd * 1.93, sd * 2.71);
    vec3 sp = vec3(dir * 1.6, z * .6) + so;
    float lob = .65 * vnoise(sp) + .35 * vnoise(sp * 2.3 + 7.7) - .5;
    vec2 ed = vec2(cos(sd * 2.4 + 1.), sin(sd * 2.4 + 1.));
    float g = max(1. + s.eccentric * dot(dir, ed) + 2. * s.wobble * lob, .2);
    float theta = atan(q.y, q.x);
    float dipW = 0., rayB = 0.;
    if (s.broadWidth > 0. && s.rays > 0.) rayB = woodEndgrain_rays(r, theta, z, a, 0., s, true, dipW);
    float rEff = r * g + 2. * s.ringNoise * pitch * (vnoise(vec3(q / (pitch * 4.), z * 3.) + so.zxy) - .5)
               + s.rayDip * pitch * dipW;
    float t = max(rEff, 0.) / pitch;
    vec2 n1 = woodEndgrain_n1(t + sd * 13.1);
    vec2 n2 = woodEndgrain_n1(t * .19 + sd * 5.3 + 40.);
    float v = clamp(s.ringVar, 0., .8) / 1.875;
    float S = t + v * (.9 * (n1.x - .5) + 1.6 * (n2.x - .5));
    float dS = 1. + v * (.9 * n1.y + .304 * n2.y);
    float k = floor(S), f = S - k;
    float W = pitch / max(dS * g, .05);
    float rho = f * W;
    float rk = max((k + .5) * pitch, .5 * pitch);
    float ewN = vnoise(vec3(q / .02, k * 1.37 + sd));
    float ew = min(s.earlyWidth * (.6 + .8 * ewN), .55 * W);
    float tr = max(s.transition, 1e-5);
    float early = 1. - smoothstep(ew, ew + tr, rho);
    float lateStart = ew + .5 * tr;
    float lpos = clamp((rho - lateStart) / max(W - lateStart, 1e-5), 0., 1.);
    float dens = mix(.25, .78, 1. - early) + .2 * smoothstep(.55, 1., lpos);
    float db = min(rho, W - rho);
    float bw = max(2. * a, .0004);
    float bmix = 1. - smoothstep(0., bw, db);
    dens = mix(dens, .615, bmix);
    float unres = smoothstep(.25 * W, W, 2. * a);
    dens = mix(dens, .55, unres);
    float tone = (1. - early) * mix(.3, 1., smoothstep(0., 1., f));
    tone = mix(mix(tone, .5, bmix), .55, unres);
    float heart = 1. - smoothstep(s.heartRadius - .004, s.heartRadius + .004, rEff);
    float lum = 0., pit = 0., rim = 0., tyl = 0., vdep = 0.;
    float nearM = 1e3, nearDr = 0., nearDt = 1e3, nearRv = 0.;
    float rv = s.vesselRadius;
    if (rv > 0. && s.vesselDensity > 0. && rho < ew + 2. * rv + s.vesselWander) {
        float rowSp = 2.3 * rv, cellT = 2.45 * rv;
        float ne = max(3., floor(local_TAU * rk / cellT));
        float cw = local_TAU * r / ne;
        for (int jj = 0; jj < 3; jj++) {
            float j = float(jj);
            float rowFill = clamp((ew - j * rowSp) / rowSp * 1.5, 0., 1.);
            if (rowFill <= 0.) continue;
            float u = theta / local_TAU * ne + .5 * j;
            float i0 = floor(u);
            for (int di = -1; di <= 1; di++) {
                float i = i0 + float(di);
                vec3 h = hash33(vec3(mod(i, ne) + .5, k + 3.7 * j + .25, sd + 1.3));
                if (h.y > s.vesselDensity * (jj == 0 ? 1. : .85)) continue;
                float rvi = rv * (.62 + .6 * h.z) * mix(.55, 1., rowFill) * (jj == 2 ? .8 : 1.);
                float zph = h.x * local_TAU * 3.;
                float wr = s.vesselWander * sin(z * (20. + 15. * h.z) + zph);
                float wt = s.vesselWander * sin(z * (18. + 17. * h.x) + 1.7 * zph);
                float rc = max((j + .5) * rowSp + s.vesselJitter * (h.z - .5) * .35 * rowSp + wr, 1.3 * rvi + .0002);
                float dr = (rho - rc) / (1. + .3 * h.x);
                float dt = (u - (i + .5 + s.vesselJitter * (h.x - .5) * .4)) * cw - wt;
                float dv = length(vec2(dr, dt));
                float c = clamp((rvi + a - dv) / (2. * a), 0., 1.);
                float pf = (1. - smoothstep(.25 * rvi, rvi, dv)) * rvi / rv;
                bool filled = hash11(h.y * 91.7 + h.z * 13.1) < s.tyloses * heart;
                if (c > lum) { lum = c; tyl = filled ? 1. : 0.; vdep = 1. - smoothstep(.1 * rvi, rvi, dv); }
                pit = max(pit, pf * (filled ? .3 : 1.));
                rim = max(rim, woodEndgrain_cover(dv - 1.18 * rvi, .18 * rvi, a) * (filled ? .3 : 1.));
                float m = dv / rvi;
                if (m < nearM) { nearM = m; nearDr = dr; nearDt = dt; nearRv = rvi; }
            }
        }
        float vis = 1. - smoothstep(.6 * rv, 1.6 * rv, a);
        float meanE = .51 * s.vesselDensity * early;
        lum = mix(meanE, lum, vis);
        rim *= vis;
        pit *= vis;
    }
    float flame = 0., llum = 0., lpit = 0.;
    float rl0 = s.lateVessel;
    if (rl0 > 0. && s.flameDensity > 0. && rho > lateStart - 2. * rl0) {
        float nf = max(3., floor(local_TAU * rk / max(s.flameSpacing, 1e-4)));
        float uf = theta / local_TAU * nf, cwf = local_TAU * r / nf;
        float yr = rho - lateStart;
        for (int di = -1; di <= 1; di++) {
            float i = floor(uf) + float(di);
            vec3 h = hash33(vec3(mod(i, nf) + .5, k + 51.3, sd + 7.1));
            float ob = (h.x - .5) * 1.4;
            float hw = max(.5 * (.45 + .5 * h.y) * (1. - .5 * lpos) * step(.18, h.z) * cwf, 1e-6);
            float dc = (uf - (i + .5 + (h.z - .5) * .4)) * cwf - ob * yr
                     + .0007 * sin(yr * 900. + h.y * 20.) * lpos;
            flame = max(flame, 1. - smoothstep(.55 * hw, hw, abs(dc)));
        }
        float lc = 2.7 * rl0;
        float nl = max(3., floor(local_TAU * rk / lc)), cwl = local_TAU * r / nl;
        float ul = theta / local_TAU * nl;
        float jl0 = floor(yr / lc);
        float fl = smoothstep(.2, .7, flame);
        for (int dj = -1; dj <= 1; dj++) {
            float j = jl0 + float(dj);
            if (j < 0.) continue;
            float ur = ul + .5 * mod(j, 2.);
            float i0 = floor(ur);
            for (int di = -1; di <= 1; di++) {
                float i = i0 + float(di);
                vec3 h = hash33(vec3(mod(i, nl) + .5, j * 1.71 + k * .13 + .5, sd + 3.3));
                if (h.y > s.flameDensity) continue;
                float rc = max(lateStart + (j + .5 + (h.x - .5) * .5) * lc, lateStart + rl0);
                float rvl = rl0 * (.6 + .6 * h.z) * mix(1., .55, lpos) * fl;
                rvl *= clamp((W - rc - rvl) / max(rvl, 1e-6), 0., 1.);
                if (rvl <= 0.) continue;
                float dt = (ur - (i + .5 + (h.x - .5) * .5)) * cwl;
                float dv = length(vec2(rho - rc, dt));
                llum = max(llum, clamp((rvl + a - dv) / (2. * a), 0., 1.));
                lpit = max(lpit, (1. - smoothstep(.25 * rvl, rvl, dv)) * rvl / max(rv, rl0));
            }
        }
        float visl = 1. - smoothstep(.6 * rl0, 1.6 * rl0, a);
        llum = mix(.22 * s.flameDensity * fl * (1. - early), llum, visl);
        lpit *= visl;
    }
    float hgt = s.proud * clamp((dens - .25) / .73, 0., 1.) - s.poreDepth * max(pit, .6 * lpit);
    Endgrain e;
    e.early = early; e.ring = k; e.phase = f; e.density = dens; e.ringWidth = W; e.radius = r; e.tone = tone;
    e.vessel = lum; e.latePore = llum; e.tylose = tyl; e.vesselRim = rim; e.vesselDepth = vdep;
    e.pore = max(lum * (1. - .7 * tyl), .8 * llum);
    e.flame = flame; e.heart = heart; e.height = hgt;
    e.ray = 0.; e.rayBroad = rayB; e.parenchyma = 0.; e.grain = .5;
    vec3 L = normalize(vec3(axisD, 1.));
    vec3 R = normalize(vec3(dir, 0.) - L * dot(vec3(dir, 0.), L));
    e.grainDir = L; e.radialDir = R; e.tangentDir = cross(L, R);
    e.color = vec3(.6, .45, .3);
    if (!full) return e;
    float ray = rayB;
    if (s.rays > 0.) {
        float push = 0.;
        if (nearRv > 0.) {
            push = sign(nearDt) * s.rayDeflect * nearRv * (1. - smoothstep(.5 * nearRv, 2.2 * nearRv, abs(nearDr)))
                 * (1. - smoothstep(nearRv, 3. * nearRv, abs(nearDt)));
        }
        float dummy;
        ray = max(ray, woodEndgrain_rays(r, theta, z, a, push, s, false, dummy));
        float clear = 1. - max(lum * (1. - tyl), llum);
        ray *= clear; rayB *= clear;
    }
    float par = 0.;
    if (s.parenchyma > 0.) {
        float ps = .0011;
        float y = (rho - lateStart) / ps + .8 * vnoise(vec3(q / .004, k + sd));
        float d = (fract(y) - .5) * ps;
        par = s.parenchyma * woodEndgrain_cover(d, .00008, a) * smoothstep(.0, .15, lpos) * (1. - smoothstep(.85, 1., lpos));
    }
    float gr = .6 * vnoise(vec3(q / .0012, z / .04) + so) + .4 * vnoise(vec3(q / .0004, z / .012) + so.yzx);
    gr = mix(gr, .5, smoothstep(.0003, .0016, a));
    e.ray = ray; e.rayBroad = rayB; e.parenchyma = par; e.grain = gr;
    float rt = hash11(k * 1.31 + sd * 7.7);
    vec3 col = mix(vec3(.70, .55, .36), vec3(.55, .40, .24), clamp((dens - .25) / .73, 0., 1.));
    col *= mix(.94 + .1 * rt, 1., bmix) * (.92 + .16 * gr);
    col = mix(col, vec3(.80, .70, .52), .8 * (1. - heart));
    col = mix(col, vec3(.76, .62, .42), .5 * par);
    col = mix(col, vec3(.80, .66, .47), .85 * ray);
    col = mix(col, col * 1.12, .5 * rim);
    col = mix(col, vec3(.12, .08, .05), lum * (1. - tyl));
    col = mix(col, vec3(.55, .43, .28), lum * tyl);
    col = mix(col, vec3(.24, .16, .09), .85 * llum);
    e.color = col;
    return e;
}

Endgrain woodEndgrainVolume(vec3 p, float px, WoodEndgrainSpec s) { return woodEndgrain_eval(p, px, s, true); }

WoodEndgrainLook woodEndgrainLook(Endgrain e, vec3 n) {
    float endF = abs(dot(n, e.grainDir));
    float qF = abs(dot(n, e.tangentDir));
    float fF = abs(dot(n, e.radialDir));
    vec3 w = pow(vec3(endF, qF, fF), vec3(4.));
    w /= max(w.x + w.y + w.z, 1e-5);
    float e2 = endF * endF;
    float rt = hash11(e.ring * 1.31);
    float dd = clamp((e.density - .25) / .73, 0., 1.);
    float tone = e.tone;
    vec3 cEnd = mix(vec3(.80, .64, .43), vec3(.62, .45, .27), tone);
    cEnd = mix(cEnd, vec3(.46, .31, .17), .7 * smoothstep(.86, 1., dd));
    vec3 cSide = mix(vec3(.70, .54, .35), vec3(.64, .47, .29), smoothstep(0., .3, dd));
    cSide = mix(cSide, vec3(.52, .36, .21), .55 * smoothstep(.86, 1., dd));
    vec3 col = mix(cSide, cEnd, e2);
    col *= (.95 + .08 * rt) * (.9 + .2 * e.grain);
    col = mix(col, vec3(.80, .70, .52), .8 * (1. - e.heart));
    col = mix(col, vec3(.78, .64, .44), .5 * e.parenchyma);
    col = mix(col, vec3(.74, .60, .41), .3 * e.flame * (1. - e.early) * endF);
    vec3 rayCol = w.x * vec3(.88, .76, .57) + w.y * mix(col, vec3(.84, .72, .53), .15) + w.z * vec3(.40, .27, .15);
    col = mix(col, rayCol, .3 * e.ray);
    col = mix(col, rayCol, .55 * e.rayBroad);
    col = mix(col, col * 1.2, .9 * e.vesselRim * endF);
    vec3 lumEnd = mix(vec3(.26, .16, .085), vec3(.085, .05, .028), e.vesselDepth);
    vec3 lumCol = mix(vec3(.32, .22, .13), lumEnd, endF);
    col = mix(col, lumCol, e.vessel * (1. - e.tylose));
    col = mix(col, vec3(.56, .44, .29), e.vessel * e.tylose);
    col = mix(col, mix(vec3(.36, .25, .15), vec3(.20, .13, .07), endF), .85 * e.latePore);
    col *= mix(vec3(1.), vec3(.88, .81, .72), e2);
    float rough = mix(.42, .62, e2);
    rough -= .1 * e.rayBroad * w.y;
    rough = mix(rough, .85, e.vessel * (1. - e.tylose));
    rough = mix(rough, .3, e.vessel * e.tylose);
    return WoodEndgrainLook(col, rough);
}

vec3 specimenAlbedo(vec3 p,vec3 n,vec3 v) {
    Endgrain wood=woodEndgrainVolume(p.xzy,.0018,woodEndgrainSpec());
    return woodEndgrainLook(wood,n.xzy).albedo;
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
