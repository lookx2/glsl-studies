shader_type canvas_item;

render_mode unshaded, blend_disabled;

// Source: materials/lib/20_gills.glsl. See THIRD_PARTY_NOTICES.txt.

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

struct MushroomGills {
    float d;
    float gill;
    float radius;
    float rib;
    float part;
    float id;
    float slot;
    float tier;
    vec2 gillUV;
    float edge;
    float cuticle;
    float context;
    float stem;
    float ring;
    float thickness;
    vec3 radial;
    vec3 tangent;
    float stria;
    float stemS;
    vec3 stemP;
    float capX;
    float collar;
    float dCap;
    float dGill;
    float dStem;
};

struct MushroomGillsSpec {
    float tiers; float shortFrac; float depth; float thickRoot; float thickEdge;
    float attach; float freeGap; float decurrence; float wave; float waveLen;
    float erose; float jitter; float fork; float forkLen; float arch;
    float inroll; float rimThick; float rimRound; float stemLength; float stemRadius;
    float stemFlare; float stemTaper; float bulb; float stemBend; float striation;
    float ring; float ringPos; float ringWidth; float fillet;
};

struct MushroomGillsCtx {
    float r, phi, h, yu1, sq, rrS, rsS, rsS1, Glat, apexR, Rg, D, a0, c, Ld, Wr;
};

const vec3 specimenEye = vec3(1.44, -0.38, 1.75), specimenTarget = vec3(0.0, -0.53, 0.0);

const float specimenRadius = 1.34, specimenFloor = -1.65;

const float specimenGloss = 27.0, specimenSpecular = 0.15;

uniform vec2 uResolution;

struct GalleryState {
    vec4 galleryPixel;
    vec4 fragColor;
};

float hash11(float p) { p = fract(p * .1031); p *= p + 33.33; p *= p + p; return fract(p); }

float smin(float a, float b, float k) { float h = max(k - abs(a - b), 0.) / k; return min(a, b) - h * h * k * .25; }

float smax(float a, float b, float k) { return -smin(-a, -b, k); }

float fallstep(float lo, float hi, float x) { return 1. - smoothstep(lo, hi, x); }

MushroomGillsSpec mushroomGillsSpec() {
    return MushroomGillsSpec(
        2., .5, .18, .016, .008,
        0., .025, .5, .002, .3,
        .004, 1., 0., .2, .26,
        .07, .07, .05, 1.3, .17,
        .3, .1, .25, 0., 1.,
        1., .3, .12, .06);
}

vec2 mushroomGills_under(float x, MushroomGillsSpec s) {
    float x4 = x * x * x * x;
    return vec2(-(s.arch * x * x + s.inroll * x4 * x * x), -(2. * s.arch * x + 6. * s.inroll * x4 * x));
}

vec2 mushroomGills_stemR(float sq, MushroomGillsSpec s) {
    float Ls = max(s.stemLength, .05), Rs = s.stemRadius;
    float sc = max(sq, 0.);
    float tq = min(sc / Ls, 1.2);
    float dtq = (sq > 0. && sc / Ls < 1.2) ? 1. / Ls : 0.;
    float fl = exp(-sc / .12);
    float dfl = sq > 0. ? -fl / .12 : 0.;
    float bz = (sq - (Ls - .12)) / .16, bb = exp(-bz * bz);
    float r = Rs * (1. + s.stemTaper * tq + s.stemFlare * fl + s.bulb * bb);
    float dr = Rs * (s.stemTaper * dtq + s.stemFlare * dfl - s.bulb * bb * 2. * bz / .16);
    return vec2(r, dr);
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

vec2 mushroomGills_env(float x, float a0) {
    const float b = 2.2;
    float xp = clamp((b - a0) / (2. * b), 0., 1.);
    float pk = max((1. - xp) * (a0 + b * xp), 1e-3);
    return vec2((1. - x) * (a0 + b * x), b - a0 - 2. * b * x) / pk;
}

float mushroomGills_plate(MushroomGillsCtx k, MushroomGillsSpec s, float theta0, float slot, float tier,
                          float rIn, float halfSp, float angJ, out vec4 info) {
    float h1 = hash11(slot * 1.618 + .37), h2 = hash11(slot * 7.31 + 1.1), h3 = hash11(slot * 3.77 + 2.9);
    float j = s.jitter;
    rIn += j * (tier > 0. ? .05 : .015) * (h1 - .5);
    float theta = theta0 + angJ * 2. * (h2 - .5);
    if (tier > 0. && s.fork > 0.)
        theta += (h3 < .5 ? -1. : 1.) * halfSp * s.fork * fallstep(rIn, rIn + max(s.forkLen, .01), k.r);
    float dl0 = mod(k.phi - theta + local_PI, local_TAU) - local_PI;
    float w = s.wave * sin(local_TAU * (k.r / max(s.waveLen, .02) + h3));
    float lat = k.r * sin(clamp(dl0, -.5 * local_PI, .5 * local_PI)) - w;
    float ht = .5 * mix(s.thickRoot, s.thickEdge, clamp(k.h / max(k.D, 1e-3), 0., 1.))
             * mix(.45, 1., smoothstep(rIn, rIn + .1, k.r));
    float dl = (abs(lat) - ht) / k.Glat;
    float span = max(k.Rg - k.apexR, .05);
    float xg = (k.r - k.apexR) / span;
    vec2 ev = mushroomGills_env(clamp(xg, 0., 1.), k.a0);
    float dev = (xg > 0. && xg < 1.) ? ev.y / span : 0.;
    float dsc = k.D * (1. + j * .16 * (h2 - .5));
    float er = s.erose * 2. * (vnoise(vec2(k.r * 25., slot * 3.1)) - .5);
    float dep = ev.x * (dsc + er);
    float dep1 = dev * (dsc + er);
    float erSlope = s.erose * 2. * 1.5 * 25. * ev.x;
    float pEdge = (k.h - dep) / sqrt(1. + (abs(k.yu1 - dep1) + erSlope) * (abs(k.yu1 - dep1) + erSlope));
    float pTop = (-k.h - .02) / sqrt(1. + k.yu1 * k.yu1);
    float pOut = k.r - k.Rg;
    float cs = tier > 0. ? 1.2 : k.c;
    float pIn = (rIn + cs * k.h - k.r) / sqrt((1. - cs * k.yu1) * (1. - cs * k.yu1) + cs * cs);
    float prof = max(smax(pEdge, pIn, .012), max(pTop, pOut));
    if (tier < .5 && k.Ld > 0.) {
        float u = clamp(1. - k.sq / k.Ld, 0., 1.);
        float wr = k.Wr * u * u;
        float g = 2. * k.Wr / k.Ld + abs(k.rsS1);
        float rid = max((k.rrS - k.rsS - wr) / sqrt(1. + g * g), max(k.sq - k.Ld, -k.sq - .05));
        rid = max(rid, (k.rsS - .03 - k.rrS) / sqrt(1. + k.rsS1 * k.rsS1));
        prof = smin(prof, rid, .03);
    }
    float rr = .7 * ht;
    vec2 q = vec2(dl, prof);
    float d = length(max(q + rr, 0.)) + min(max(q.x, q.y) + rr, 0.) - rr;
    info = vec4(clamp((k.r - rIn) / max(k.Rg - rIn, 1e-3), 0., 1.), clamp(k.h / max(dep, 1e-3), 0., 1.), ht, -pEdge);
    return d;
}

MushroomGills mushroomGills(vec3 p, vec2 cap, float count, float lamellae, MushroomGillsSpec s) {
    MushroomGills o;
    float R = max(cap.x, 1e-4);
    vec3 q = p / R;
    float N = max(floor(count + .5), 3.);
    float T = lamellae > 0. ? clamp(floor(s.tiers + .5), 0., 3.) : 0.;
    float Nt = N * exp2(T);
    float r = length(q.xz);
    float phi = atan(q.z, r > 1e-7 ? q.x : 1.);
    vec2 yu = mushroomGills_under(r, s);
    float dUnder = (yu.x - q.y) / sqrt(1. + yu.y * yu.y);
    float h0 = max(cap.y / R, s.rimThick + .1);
    float ym = mushroomGills_under(1., s).x + s.rimThick;
    float cc = (h0 * h0 - 1. - ym * ym) / (2. * (h0 - ym));
    float dTop = length(vec2(r, q.y - cc)) - (h0 - cc);
    float dCap = smax(dTop, dUnder, max(s.rimRound, 1e-4));
    float Ls = max(s.stemLength, .05);
    float sq = -q.y;
    float sqc = max(sq, 0.);
    float axs = s.stemBend * sqc * sqc / (Ls * Ls);
    float ax1 = 2. * s.stemBend * sqc / (Ls * Ls);
    vec2 sxz = vec2(q.x - axs, q.z);
    float rrS = length(sxz);
    float psi = atan(sxz.y, rrS > 1e-7 ? sxz.x : 1.);
    vec2 rs = mushroomGills_stemR(sq, s);
    float stA = .0009 * s.striation * smoothstep(.0, .25, sq);
    float stri = stA * (sin(23. * psi + 1.3 * sin(3. * psi + 4. * sq)) + .6 * sin(37. * psi + 1.5 * sin(5. * psi - 3. * sq)));
    float stSlope = stA * (23. + 3.9 + .6 * (37. + 7.5)) / max(.8 * s.stemRadius, .02) + stA * (5.2 + 2.7);
    float gs = abs(rs.y) + abs(ax1);
    float dStem = (rrS - rs.x - stri) / (sqrt(1. + gs * gs) + stSlope);
    dStem = max(dStem, max(sq - Ls - .2, -sq - .15));
    float dRing = 1e5;
    if (s.ring > 0.) {
        float rsr = mushroomGills_stemR(s.ringPos, s).x;
        float rag = .1 * sin(5. * psi) + .06 * sin(9. * psi + 1.) + .03 * sin(13. * psi + 2.3) + .02 * sin(23. * psi + .4);
        vec2 A = vec2(-.03, 0.), B = vec2(s.ringWidth * s.ring * (1. + .5 * rag), .13 * s.ring * (1. + rag));
        vec2 pa = vec2(rrS - rsr, sq - s.ringPos) - A, ba = B - A;
        float t = clamp(dot(pa, ba) / dot(ba, ba), 0., 1.);
        float rs2 = 1.6 * s.ring;
        dRing = (length(pa - ba * t) - .012 * (1. - .6 * t)) / sqrt(1.44 + rs2 * rs2);
    }
    float t1 = clamp(s.attach, 0., 1.), t2 = clamp(s.attach - 1., 0., 1.);
    float apexR = mushroomGills_stemR(0., s).x;
    MushroomGillsCtx k;
    k.r = r; k.phi = phi; k.h = yu.x - q.y; k.yu1 = yu.y; k.sq = sq; k.rrS = rrS; k.rsS = rs.x; k.rsS1 = rs.y + ax1;
    k.apexR = apexR; k.Rg = .985; k.D = max(s.depth, 0.);
    k.a0 = mix(.55, .8, t1) + .2 * t2;
    k.c = mix(1., 0., t1);
    k.Ld = s.decurrence * t2;
    k.Wr = .22 * t2;
    float rIn0 = mix(apexR + s.freeGap, apexR * .8, t1);
    float D0 = local_TAU / N, slotSp = local_TAU / Nt;
    float angJ = s.jitter * .08 * slotSp;
    float forkSl = s.fork * .5 * D0 * 1.5 / max(s.forkLen, .01);
    k.Glat = 1.05 + s.wave * local_TAU / max(s.waveLen, .02) + abs(s.thickRoot - s.thickEdge) / max(k.D, 1e-3) + forkSl;
    float htMax = .5 * max(s.thickRoot, s.thickEdge) + s.wave;
    float yLow = -(s.arch + s.inroll) - k.D * 1.1 - k.Ld - .05;
    float dBox = max(r - 1.03, max(yLow - q.y, q.y - .03));
    float dGill = k.D > 0. ? dBox : 1e5;
    vec4 info = vec4(0.), inf;
    float bSlot = 0., bTier = 0., dPlate = 1e5;
    if (dBox < .03 && k.D > 0.) {
        dGill = 1e5;
        float f = phi / D0, m = floor(f + .5);
        for (int i = 0; i < 2; i++) {
            float mm = i == 0 ? m : m + (f > m ? 1. : -1.);
            float sl = mod(mm, N) * exp2(T);
            float dd = mushroomGills_plate(k, s, mm * D0, sl, 0., rIn0, 0., angJ, inf);
            if (dd < dGill) { dGill = dd; info = inf; bSlot = sl; bTier = 0.; }
        }
        float floor0 = rIn0 - .0075 * s.jitter - .02 * k.c - .002 - r;
        if (k.Ld > 0.) floor0 = min(floor0, max((k.rsS - .03 - k.rrS) / sqrt(1. + k.rsS1 * k.rsS1),
                                                max(k.sq - k.Ld, -k.sq - .05)));
        float far = max((r * sin(min(D0 - angJ, .5 * local_PI)) - htMax) / k.Glat, floor0);
        float span = k.Rg - rIn0;
        for (int it = 1; it <= 3; it++) {
            float tt = float(it);
            if (tt > T) break;
            float st = D0 / exp2(tt - 1.);
            float len = span * pow(max(s.shortFrac, 0.), tt) * lamellae;
            float rInT = k.Rg - min(len, span);
            float ft = phi / st - .5, mt = floor(ft + .5);
            for (int i = 0; i < 2; i++) {
                float mm = i == 0 ? mt : mt + (ft > mt ? 1. : -1.);
                float sl = mod((2. * mm + 1.) * exp2(T - tt), Nt);
                float dd = mushroomGills_plate(k, s, (mm + .5) * st, sl, tt, rInT, .5 * st, angJ, inf);
                if (dd < dGill) { dGill = dd; info = inf; bSlot = sl; bTier = tt; }
            }
            far = min(far, max((r * sin(min(st - angJ - s.fork * .5 * st, .5 * local_PI)) - htMax) / k.Glat,
                               rInT - .025 * s.jitter - .024 - .002 - r));
        }
        dPlate = dGill;
        dGill = max(dBox, min(min(dGill, far), .06 - dBox));
    }
    float fil = max(s.fillet, 1e-4);
    float dCS = smin(dCap, dStem, fil);
    float d = smin(dCS, dGill, .008);
    d = smin(d, dRing, .02);
    float e = .002;
    float gW = fallstep(-e, e, max(dGill, dPlate) - min(dCS, dRing));
    float rW = fallstep(-e, e, dRing - min(dCS, dGill)) * step(1e-6, s.ring);
    float sW = fallstep(-e, e, dStem - dCap) * (1. - gW);
    float cW = (1. - gW) * (1. - sW) * (1. - rW);
    float under = smoothstep(-.01, .01, dUnder - dTop) * step(r, 1.02);
    o.d = d * R;
    o.rib = gW;
    o.gill = max(gW, cW * under);
    o.radius = r;
    o.part = gW > .5 ? 1. : (rW > .5 ? 3. : (sW > .5 ? 2. : 0.));
    o.id = hash11(bSlot * 1.618 + .37);
    o.slot = bSlot;
    o.tier = bTier;
    o.gillUV = info.xy;
    o.edge = gW * fallstep(.0, .006, info.w);
    o.cuticle = cW * (1. - under);
    o.context = smoothstep(.004, .02, -dCap) * (1. - gW);
    o.stem = max(sW, rW);
    o.ring = rW;
    o.thickness = 2. * info.z * R;
    float cp = cos(phi), sp = sin(phi);
    o.radial = vec3(cp, 0., sp);
    o.tangent = vec3(-sp, 0., cp);
    o.stria = .5 + .5 * cos(phi * Nt);
    o.stemS = sq / Ls;
    o.stemP = vec3(sxz.x, sq, sxz.y) * R;
    o.capX = r;
    o.collar = cW * under * fallstep(rIn0 - .02, rIn0 + .02, r);
    o.dCap = dCap * R; o.dGill = dGill * R; o.dStem = min(dStem, dRing) * R;
    return o;
}

MushroomGills mushroomGills(vec3 p, vec2 cap, float count, float lamellae) {
    return mushroomGills(p, cap, count, lamellae, mushroomGillsSpec());
}

float specimenDistance(vec3 p) { return mushroomGills(p,vec2(.79,.28),56.,.74).d; }

vec3 specimenAlbedo(vec3 p,vec3 n,vec3 v) {
    MushroomGills g=mushroomGills(p,vec2(.79,.28),56.,.74);
    return mix(mix(vec3(.33,.18,.11),vec3(.71,.53,.37),g.gill),vec3(.86,.78,.67),g.stem);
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
