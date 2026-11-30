shader_type canvas_item;

render_mode unshaded, blend_disabled;

// Source: materials/lib/05_citrus.glsl. See THIRD_PARTY_NOTICES.txt.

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

struct CitrusSpec {
    float segJitter, wallBend, wallWave, seam, membrane, corner;
    float core, coreIrreg, coreOpen;
    float flavedo, albedo, albedoVar, glands, glandSize;
    float vesicleSize, vesicleElong, vesicleGrow, vesicleWiden, vesicleWarp, vesicleGap, domeBias;
    float seeds, lobing;
    float vesicleRelief, membraneRelief, pithRelief, segmentLevel, sag, holeDepth, glandRelief, seedRelief;
    float soft, poreSpacing, poreDepth, peelBump;
};

struct CitrusCut {
    float h; float flesh; float pith; float flavedo; float vesicle; float sector;
    float segment; vec2 seg; float segDist; float vesId; float vesMask; float dome;
    float membrane; float sacWall; float albedo; float gland; float core; float hole; float seed; float rind;
    float vesAlong; float seedCoat; float fiber; float bleed;
};

struct CitrusLook { vec3 albedo; float rough; vec3 glow; };

const vec3 specimenEye = vec3(0.47, 1.85, 1.25), specimenTarget = vec3(0.0, 0.01, 0.0);

const float specimenRadius = 1.12, specimenFloor = -0.29;

const float specimenGloss = 41.0, specimenSpecular = 0.24;

uniform vec2 uResolution;

struct GalleryState {
    vec4 galleryPixel;
    vec4 fragColor;
};

float specimenCylinder(vec3 p, float r, float h) {
    vec2 d=vec2(length(p.xz)-r,abs(p.y)-h);
    return length(max(d,0.))+min(max(d.x,d.y),0.);
}

float specimenDistance(vec3 p) { return specimenCylinder(p+vec3(0,.14,0),.93,.14)-.009; }

float hash11(float p) { p = fract(p * .1031); p *= p + 33.33; p *= p + p; return fract(p); }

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

mat2 rot2(float a) { float c = cos(a), s = sin(a); return mat2(vec2(c, s), vec2(-s, c)); }

CitrusSpec citrusSpec() {
    CitrusSpec s;
    s.segJitter = .38; s.wallBend = .38; s.wallWave = .6; s.seam = .0028; s.membrane = .0055; s.corner = .07;
    s.core = .075; s.coreIrreg = .5; s.coreOpen = .45;
    s.flavedo = .032; s.albedo = .075; s.albedoVar = .6; s.glands = .85; s.glandSize = .0085;
    s.vesicleSize = .021; s.vesicleElong = 2.6; s.vesicleGrow = 1.6; s.vesicleWiden = .4; s.vesicleWarp = .55;
    s.vesicleGap = .001; s.domeBias = .35;
    s.seeds = .25; s.lobing = .018;
    s.vesicleRelief = .0018; s.membraneRelief = .0008; s.pithRelief = .0012; s.segmentLevel = .0035;
    s.sag = .0025; s.holeDepth = .004; s.glandRelief = .0012; s.seedRelief = .0025;
    s.soft = .0012; s.poreSpacing = .021; s.poreDepth = .0011; s.peelBump = .0016;
    return s;
}

float citrusSmax(float a, float b, float k) {
    if (k <= 0.) return max(a, b);
    float h = max(k - abs(a - b), 0.) / k;
    return max(a, b) + h * h * k * .25;
}

float citrusOutline(vec2 d, float seed, CitrusSpec s) {
    vec2 o = 40. * vec2(hash11(seed * .713 + .11), hash11(seed * 1.37 + .29));
    float n = 2. * (vnoise(d * 1.7 + o) - .5) + .6 * (vnoise(d * 4.3 + o.yx) - .5);
    return 1. + s.lobing * n / 1.3;
}

float citrusSegWidth(int i, float seed, CitrusSpec s) {
    return max(1. + clamp(s.segJitter, 0., .5) * (2. * hash11(seed * 3.731 + float(i) * 1.618 + .3) - 1.), .2);
}

float citrusSegBend(int i, float seed, CitrusSpec s, float n) {
    return clamp(s.wallBend, 0., .4) * (2. * hash11(seed * 5.31 + float(i) * 2.173 + .7) - 1.) * (local_PI / n);
}

float citrusWallWave(int i, float r, float seed, CitrusSpec s) {
    return s.wallWave * .016 * (vnoise(vec2(r * 7.5, float(i) * 13.7 + seed * 1.9)) - .5) / max(r, .15);
}

float citrusWallSeam(int i, float r, float seed, CitrusSpec s) {
    return s.seam * max(1. + s.wallWave * 1.4 * (vnoise(vec2(r * 11., float(i) * 5.1 + seed * 3.3)) - .5), .2);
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

float citrusTear(vec2 p, float r1, float r2, float h) {
    return taperedDiscDistance(p, h, r1, r2);
}

vec2 hash22(vec2 p) { vec3 q = fract(vec3(p.xyx) * vec3(.1031, .1030, .0973)); q += dot(q, q.yzx + 33.33); return fract((q.xx + q.yz) * q.zy); }

vec4 citrusVoronoi(vec2 x, float jitter) {
    vec2 n = floor(x), f = x - n, mg = vec2(0), mr = vec2(0);
    float md = 8.;
    for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
        vec2 g = vec2(float(i), float(j)), r = g + .5 + jitter * (hash22(n + g) - .5) - f;
        float d = dot(r, r);
        if (d < md) { md = d; mr = r; mg = g; }
    }
    float me = 8.;
    for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
        if (i == 0 && j == 0) continue;
        vec2 g = mg + vec2(float(i), float(j)), r = g + .5 + jitter * (hash22(n + g) - .5) - f;
        vec2 dr = r - mr;
        float dr2 = dot(dr, dr);
        if (dr2 > 1e-5) me = min(me, .5 * (dot(r, r) - md) * inversesqrt(dr2));
    }
    float rmr = sqrt(md), hj = .5 * abs(jitter), thr = rmr + 2. * me, t2 = thr * thr;
    vec2 c0 = mg + .5 - f;
    for (int j = -2; j <= 2; j++) {
        float dy = max(abs(c0.y + float(j)) - hj, 0.), dy2 = dy * dy;
        if (dy2 >= t2) continue;
        for (int i = -2; i <= 2; i++) {
            if (abs(i) <= 1 && abs(j) <= 1) continue;
            float dx = max(abs(c0.x + float(i)) - hj, 0.);
            if (dx * dx + dy2 >= t2) continue;
            vec2 g = mg + vec2(float(i), float(j)), r = g + .5 + jitter * (hash22(n + g) - .5) - f;
            vec2 dr = r - mr;
            float dr2 = dot(dr, dr);
            if (dr2 > 1e-5) {
                float cand = .5 * (dot(r, r) - md) * inversesqrt(dr2);
                if (cand < me) { me = cand; thr = rmr + 2. * me; t2 = thr * thr; }
            }
        }
    }
    return vec4(me, mr, hash12(n + mg));
}

CitrusCut citrusCut(vec2 p, float radius, float slices, float seed, CitrusSpec s) {
    CitrusCut c;
    float R = max(radius, 1e-6);
    vec2 x = p / R;
    float r = length(x);
    vec2 u = r > 1e-6 ? x / r : vec2(float(1), float(0));
    float th = r > 1e-6 ? atan(x.y, x.x) : 0.;
    vec2 o = 37. * vec2(hash11(seed * .731 + .1), hash11(seed * 1.913 + .2));
    float soft = max(s.soft, 1e-4);
    float Ro = citrusOutline(u, seed, s);
    float rf = Ro - s.flavedo * (.8 + .4 * vnoise(u * 3.1 + o));
    float av = 2. * (vnoise(u * 2.2 + o.yx) - .5) + .5 * (vnoise(u * 6.3 + o) - .5);
    float rc = s.core * (1. + s.coreIrreg * .9 * (vnoise(u * 2.2 + o * 1.3) - .5));
    float ra = max(rf - s.albedo * max(1. + s.albedoVar * av, .15), rc + .15);
    float n = clamp(floor(slices + .5), 3., 24.);
    int N = int(n);
    float rot = local_TAU * hash11(seed * 3.17 + .5);
    float wsum = 0.;
    for (int i = 0; i < 24; i++) { if (i >= N) break; wsum += citrusSegWidth(i, seed, s); }
    float q = clamp(r, 0., 1.), bp = 4. * q * (1. - q), dbp = r < 1. ? 4. - 8. * q : 0.;
    float b0 = citrusSegBend(0, seed, s, n), o0 = b0 * bp + citrusWallWave(0, r, seed, s);
    float rel = mod(th - rot - o0, local_TAU);
    float cum = 0., Al = 0., Ar = local_TAU, bl = b0, br = b0, seg = 0.;
    int il = 0, ir = 0;
    for (int i = 0; i < 24; i++) {
        if (i >= N) break;
        float c1 = cum + citrusSegWidth(i, seed, s);
        int jn = i + 1 < N ? i + 1 : 0;
        float bn = citrusSegBend(jn, seed, s, n);
        float An = i + 1 < N ? local_TAU * c1 / wsum + bn * bp + citrusWallWave(jn, r, seed, s) - o0 : local_TAU;
        if (rel < An || i == N - 1) {
            bl = citrusSegBend(i, seed, s, n);
            Al = i == 0 ? 0. : local_TAU * cum / wsum + bl * bp + citrusWallWave(i, r, seed, s) - o0;
            br = bn; Ar = An; seg = float(i); il = i; ir = jn;
            break;
        }
        cum = c1;
    }
    float halfW = max(.5 * (Ar - Al), 1e-4), mid = .5 * (Ar + Al);
    float dl = r * sin(clamp(rel - Al, 0., 1.5707)) / sqrt(1. + r * r * bl * bl * dbp * dbp);
    float dr = r * sin(clamp(Ar - rel, 0., 1.5707)) / sqrt(1. + r * r * br * br * dbp * dbp);
    float sd = citrusSmax(citrusSmax(citrusWallSeam(il, r, seed, s) - dl, citrusWallSeam(ir, r, seed, s) - dr, s.corner),
                          citrusSmax(r - ra, rc - r, s.corner), s.corner);
    float segH = hash11(seed * 7.73 + seg * 3.31 + .4);
    float D = max(ra - rc, 1e-3);
    float y = max(ra - r, 0.);
    float xt = r * sin(clamp(rel - mid, -1.5707, 1.5707));
    float seedD = 1e3;
    if (hash11(segH * 91.7 + 2.1) < s.seeds) {
        float rs = ra - D * (.64 + .12 * hash11(segH * 13.1));
        float sb = min(.021, .4 * rs * sin(min(halfW, 1.5)));
        vec2 e = vec2(xt - .25 * sb * (2. * hash11(segH * 5.9) - 1.), r - rs + .028);
        e = rot2(.25 * (hash11(segH * 7.7) - .5)) * e;
        seedD = citrusTear(e, .3 * sb, sb, .05);
        seedD = max(seedD, sd + s.membrane);
    }
    float W0 = max(s.vesicleSize, 1e-3), el = max(s.vesicleElong, 1.), g = max(s.vesicleGrow, 0.);
    float W = W0 * (1. + max(s.vesicleWiden, 0.) * y / D);
    float Y = g > 1e-3 ? D / (el * W0 * g) * log(1. + g * y / D) : y / (el * W0);
    vec2 P = vec2(xt / W, Y) + segH * vec2(23.1, 41.7);
    P += clamp(s.vesicleWarp, 0., 1.) * .55 * (vec2(vnoise(P * .45), vnoise(P * .45 + 17.3)) - .5);
    vec4 vor = citrusVoronoi(P, .85);
    float hv = vor.w;
    vec2 tq = rot2((hv - .5) * .5) * (-vor.yz);
    float sc = .85 + .3 * fract(hv * 13.1);
    float tear = citrusTear(tq / sc + vec2(0., .5), .22, .8, .45) * sc;
    float vi = min(vor.x - .5 * s.vesicleGap / W, -tear) * W;
    vi = min(vi, -sd - s.membrane);
    vi = min(vi, seedD - .004);
    float bell = clamp(1. - dot(tq / sc, tq / sc) / .5, 0., 1.);
    float shape = smoothstep(0., max(.4 * W0, 1e-4), vi) * (.3 + .7 * bell * (2. - bell));
    float dome = 2. * fract(hv * 71.3) - 1.;
    float along = clamp((tq.y / sc + .72) / 1.47, 0., 1.);
    float gland = 0., hg = 0.;
    if (s.glands > 0. && s.glandSize > 0. && r > rf - .02) {
        float rg0 = max(s.glandSize, 1e-4);
        float ns = max(floor(local_TAU * rf / (3.2 * rg0)), 3.);
        float t = (Ro - r);
        for (int row = 0; row < 2; row++) {
            float sh = float(row) * .5;
            float sP = (th / local_TAU + .5) * ns + sh;
            float k0 = floor(sP);
            for (int k = -1; k <= 1; k++) {
                float kk = k0 + float(k), id = mod(kk, ns) + float(row) * 997.;
                float h1 = hash11(id * .917 + seed * 1.3 + .1);
                if (h1 > s.glands) continue;
                float h2 = hash11(id * 1.71 + seed + .3), h3 = hash11(id * 2.37 + seed + .5);
                float rg = rg0 * (.6 + .6 * h3);
                float tc = s.flavedo * (.3 + .35 * h2) + .2 * rg;
                float ds = (sP - (kk + .5 + .5 * (h2 - .5))) * local_TAU * rf / ns;
                float dg = length(vec2(ds, (t - tc) * 1.25)) - rg;
                dg = max(dg, (rf + .002) - r);
                gland = max(gland, 1. - smoothstep(-soft, soft, dg));
                hg = min(hg, -s.glandRelief * smoothstep(0., .8 * rg, -dg));
            }
        }
    }
    float aw = clamp(min(rel - Al, Ar - rel) / halfW, 0., 1.);
    float aL = hash11(seed * 4.1 + seg * 1.37 + .9);
    float aR = hash11(seed * 4.1 + mod(seg + 1., n) * 1.37 + .9);
    float arm = .05 + .45 * mix(aL, aR, clamp((rel - Al) / (2. * halfW), 0., 1.));
    float rh = s.core * clamp(s.coreOpen, 0., .9) * (.7 + arm * (1. - smoothstep(0., 1., aw))) * (.75 + .5 * vnoise(u * 5. + o));
    float holeD = r - rh;
    float holeW = .5 * s.core * s.coreOpen + .01;
    float flav = smoothstep(rf - soft, rf + soft, r);
    float pithM = smoothstep(-soft, soft, sd) * (1. - flav);
    float flesh = (1. - smoothstep(-soft, soft, sd)) * (1. - flav);
    float memb = smoothstep(-soft, soft, sd + s.membrane) * (1. - smoothstep(-soft, soft, sd)) * (1. - flav);
    float inner = (1. - smoothstep(-soft, soft, sd + s.membrane)) * (1. - flav);
    float vm = smoothstep(-soft, soft, vi) * inner;
    float seedM = (1. - smoothstep(-soft, soft, seedD)) * inner;
    float coreM = (1. - smoothstep(rc - soft, rc + soft + .01, r)) * pithM;
    float hole = (1. - smoothstep(-soft, soft, holeD)) * step(0., s.coreOpen - 1e-4) * step(0., s.core - 1e-4);
    float ff = smoothstep(0., .04, -sd);
    float h = s.pithRelief * smoothstep(0., 1.5 * max(s.membrane, 1e-4), sd)
            + s.membraneRelief * (1. - smoothstep(0., .5 * max(s.membrane, 1e-4), abs(sd + .5 * s.membrane)))
            + (s.segmentLevel * (2. * fract(segH * 17.3) - 1.) - s.sag) * ff
            + s.vesicleRelief * (s.domeBias + dome) * shape
            - s.holeDepth * smoothstep(0., holeW, s.core * clamp(s.coreOpen, 0., .9) * .9 - r)
            + hg
            + s.seedRelief * smoothstep(0., .012, -seedD);
    c.h = h * R;
    c.flesh = flesh; c.pith = pithM; c.flavedo = flav; c.vesicle = shape; c.sector = segH;
    c.segment = seg; c.seg = vec2((rel - mid) / halfW, clamp(y / D, 0., 1.)); c.segDist = sd * R;
    c.vesId = hv; c.vesMask = vm; c.dome = dome; c.membrane = memb; c.vesAlong = along;
    c.sacWall = inner * (1. - smoothstep(-soft, soft, vi)) * (1. - seedM);
    c.albedo = pithM; c.gland = gland * flav; c.core = coreM; c.hole = hole * (1. - flav); c.seed = seedM;
    c.seedCoat = seedM * smoothstep(-.0045 - soft, -.0045 + soft, seedD);
    c.rind = max(Ro - r, 0.) * R;
    c.fiber = .65 * vnoise(vec3(u * 90., r * 8. + seed)) + .35 * vnoise(x * 240.);
    c.bleed = pithM * (1. - smoothstep(0., .03, sd)) * (1. - flav);
    return c;
}

CitrusCut citrusCut(vec2 p, float radius, float slices, float seed) {
    return citrusCut(p, radius, slices, seed, citrusSpec());
}

CitrusLook citrusLook(CitrusCut c, vec3 pulp, vec3 peel) {
    float v = fract(c.vesId * 7.31), v2 = fract(c.vesId * 3.17);
    vec3 sac = pulp * (.84 + .26 * v) * mix(vec3(1.), vec3(1.07, .88, .9), v2 * v2)
             * mix(vec3(1.), vec3(1.04, .96, .96), c.sector);
    sac = mix(sac * vec3(.7, .52, .56), mix(sac, vec3(1., .8, .74), .1), c.vesicle);
    sac = mix(mix(sac, vec3(.97, .80, .72), .25), sac, smoothstep(0., .4, c.vesAlong));
    vec3 line = pulp * vec3(.55, .36, .38);
    vec3 memb = mix(pulp, vec3(.97, .86, .78), .42);
    vec3 pith = vec3(.94, .90, .81) * (.9 + .12 * c.fiber);
    pith = mix(pith, mix(vec3(.95, .84, .76), pulp, .35), .55 * c.bleed);
    vec3 core = vec3(.93, .87, .75) * (.93 + .08 * c.fiber);
    vec3 seedC = mix(vec3(.90, .89, .72), vec3(.78, .64, .44), c.seedCoat);
    vec3 col = sac * c.vesMask + line * c.sacWall + memb * c.membrane + seedC * c.seed;
    col += mix(pith, core, c.core) * c.pith;
    col = mix(col, mix(core, pulp, .3) * .74, c.hole * .75);
    vec3 fl = mix(peel, mix(peel, vec3(.96, .85, .55), .45), c.gland);
    col += fl * c.flavedo;
    float rough = mix(.2, .07, c.vesicle) * c.vesMask + .08 * c.sacWall + .28 * c.membrane + .45 * c.seed
                + mix(.75, .5, c.bleed) * c.pith + mix(.42, .2, c.gland) * c.flavedo;
    vec3 pl = pow(pulp, vec3(2.2));
    vec3 glow = pl * pl * (.07 * c.vesMask * (.4 + .6 * c.vesicle) + .04 * c.membrane + .03 * c.sacWall
                           + .025 * c.bleed * c.pith);
    return CitrusLook(col, rough, glow);
}

vec3 specimenAlbedo(vec3 p,vec3 n,vec3 v) {
    CitrusCut c=citrusCut(p.xz,.93,12.,2.);
    CitrusLook look=citrusLook(c,vec3(.72,.075,.085),vec3(.94,.48,.055));
    return n.y>.45 ? look.albedo+.12*look.glow : vec3(.89,.39,.032);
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
