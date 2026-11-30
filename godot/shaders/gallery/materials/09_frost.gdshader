shader_type canvas_item;

render_mode unshaded, blend_disabled;

// Source: materials/lib/09_frost.glsl. See THIRD_PARTY_NOTICES.txt.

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

const float FROST_DENDRITE_S60 = .8660254;

const float FROST_DENDRITE_IT60 = .5773503;

const float FROST_DENDRITE_CK = 1.1547005;

struct FrostDendriteSpec {
    float armWidth, taper;
    float branchCount, branchStart, branchEnd, branchWidth, branchReach, envelope, competition;
    float tertiary, tertiaryWidth, variation, asymmetry;
    float hubRadius, hubPlate, rims, rimHeight;
    float edgeHeight, plateHeight, ridgeSlope, bevelSlope;
    float tipPlate, thinning;
    float seed;
};

struct FrostDendrite {
    float d; float axis; float value;
    float height, edge, arm, order, ridge, facet, facetId, bevel;
    vec2 tangent;
    float armId, branchId, lip;
};

struct FrostDendriteAcc {
    float d, roof, order, crest, id, cap, e, kind, prim;
    vec2 dir;
};

const vec3 specimenEye = vec3(0.3, 2.12, 0.67), specimenTarget = vec3(0.0, 0.0, 0.0);

const float specimenRadius = 1.1, specimenFloor = -0.044;

const float specimenGloss = 45.0, specimenSpecular = 0.46;

uniform vec2 uResolution;

struct GalleryState {
    vec4 galleryPixel;
    vec4 fragColor;
};

FrostDendriteSpec frostDendriteSpec() {
    return FrostDendriteSpec(.060, .32,
                             6., .27, .86, .045, .30, .25, .70,
                             .90, .020, .35, .06,
                             .24, .010, 2., .0050,
                             .0008, .0040, .20, .70,
                             .085, .45,
                             0.);
}

mat2 rot2(float a) { float c = cos(a), s = sin(a); return mat2(vec2(c, s), vec2(-s, c)); }

float sat(float x) { return clamp(x, 0., 1.); }

float fallstep(float lo, float hi, float x) { return 1. - smoothstep(lo, hi, x); }

float frostDendrite_hex(vec2 p, float ri) {
    const vec3 k = vec3(-.8660254, .5, .5773503);
    p = abs(p);
    p -= 2. * min(dot(k.xy, p), 0.) * k.xy;
    p -= vec2(clamp(p.x, -k.z * ri, k.z * ri), ri);
    return length(p) * sign(p.y);
}

void frostDendrite_put(inout FrostDendriteAcc A, vec3 b, float cap, float order, vec2 wdir, float id, FrostDendriteSpec s) {
    A.d = min(A.d, b.x);
    float e = -b.x;
    float roof = s.plateHeight + s.ridgeSlope * min(e, cap);
    if (roof > A.roof) { A.roof = roof; A.order = order; A.dir = wdir; A.crest = b.z; A.id = id; A.cap = cap; A.e = e; A.kind = b.y; }
}

void frostDendrite_bound(inout FrostDendriteAcc A, float bnd, FrostDendriteSpec s) {
    A.d = min(A.d, bnd);
    A.roof = max(A.roof, s.plateHeight - s.ridgeSlope * bnd);
}

float hash12(vec2 p) { vec3 q = fract(vec3(p.xyx) * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }

float frostDendrite_hash(float a, float b) { return hash12(vec2(a * 1.618 + 7.1, b * 3.31 + 1.3)); }

vec3 frostDendrite_bar(vec2 q, vec2 a, vec2 dir, float len, float w0, float w1) {
    vec2 r = q - a;
    float u = dot(r, dir), v = abs(dir.x * r.y - dir.y * r.x);
    float k = (w0 - w1) / max(len, 1e-4);
    float side = (v - w0 + k * u) / sqrt(1. + k * k);
    float tip = FROST_DENDRITE_S60 * (u - len) + .5 * v;
    float root = -u;
    float kind = side >= max(tip, root) ? 0. : (tip >= root ? 1. : 2.);
    return vec3(max(side, max(tip, root)), kind, v);
}

void frostDendrite_core(inout FrostDendriteAcc A, vec2 q, float armId, float ang, FrostDendriteSpec s) {
    float alen = 1. - .1 * sat(s.asymmetry) * frostDendrite_hash(armId, 9. + s.seed);
    vec2 wdir = vec2(cos(ang), sin(ang));
    vec3 b = frostDendrite_bar(vec2(q.x, abs(q.y)), vec2(-s.armWidth, 0.), vec2(float(1), float(0)), alen + s.armWidth, s.armWidth, s.armWidth * s.taper);
    A.prim = min(A.prim, b.x);
    frostDendrite_put(A, b, s.armWidth, 1., wdir, -1., s);
    if (s.tipPlate > 0.) {
        float tr = min(s.tipPlate, .2);
        float dt = frostDendrite_hex(q - vec2(alen - tr, 0.), tr * FROST_DENDRITE_S60);
        frostDendrite_put(A, vec3(dt, 0., 1.), .25 * tr, 1., wdir, -1., s);
    }
}

void frostDendrite_half(inout FrostDendriteAcc A, vec2 q, float armId, float side, float ang, float rd,
                        float branches, FrostDendriteSpec s) {
    float N = clamp(floor(s.branchCount + .5), 0., 8.);
    float grow = sat(branches);
    if (N < .5 || grow <= 0. || s.branchReach <= 0.) return;
    float span = max(s.branchEnd - s.branchStart, 1e-3);
    float dt = span / max(N - 1., 1.);
    float var = sat(s.variation), asy = sat(s.asymmetry);
    float jit = .25 * var, ajit = .2 * asy;
    float bw = min(s.branchWidth, .38 * dt), tw = min(s.tertiaryWidth, .2 * dt);
    float ext = .5 * (jit + ajit) + .48 + FROST_DENDRITE_CK * max(bw, tw) / dt;
    float c = (q.x - FROST_DENDRITE_IT60 * q.y - s.branchStart) / dt;
    float fl = floor(c);
    frostDendrite_bound(A, max(rd, (min(c - fl + 2., fl + 3. - c) - ext) * dt / FROST_DENDRITE_CK), s);
    mat2 toW = mat2(vec2(cos(ang), sin(ang)), vec2(-sin(ang), cos(ang)));
    const vec2 bis = vec2(-.5, .8660254);
    const vec2 dS = vec2(.5, .8660254), dO = vec2(1., 0.), dI = vec2(-.5, .8660254);
    float clip = max(-q.y, dot(q, bis));
    vec2 wS = toW * vec2(dS.x, side * dS.y), wO = toW * dO, wI = toW * vec2(dI.x, side * dI.y);
    float sideId = armId * 2. + (side > 0. ? 1. : 0.);
    for (int m = -1; m <= 2; m++) {
        float j = fl + float(m);
        if (j < 0. || j > N - 1.) continue;
        float h1 = frostDendrite_hash(j, 1. + s.seed), h2 = frostDendrite_hash(j, 2. + s.seed);
        float ha = frostDendrite_hash(j + 13. * sideId, 3. + s.seed), hb = frostDendrite_hash(j + 13. * sideId, 4. + s.seed);
        float t = s.branchStart + (j + jit * (h1 - .5) + ajit * (ha - .5)) * dt;
        float sp = N > 1.5 ? j / (N - 1.) : .5;
        float envMid = sin(local_PI * clamp(.12 + .8 * sp, 0., 1.));
        float envTip = .35 + .65 * sp;
        float env = mix(envMid, envTip, sat(s.envelope)) * (1. - .35 * smoothstep(.8, 1., sp));
        env *= mix(1., smoothstep(-.1, .5, sp), sat(s.competition));
        float len = s.branchReach * grow * env * (1. + var * (h2 - .5)) * (1. + .6 * asy * (hb - .5));
        len = min(len, max(t - 2.4 * bw, 0.));
        if (len < 1e-3) continue;
        float w0 = bw * clamp(len / .1, .45, 1.), w1 = w0 * s.taper;
        vec2 a = vec2(t, 0.);
        vec3 b = frostDendrite_bar(q, a, dS, len, w0, w1);
        b.x = max(b.x, clip);
        frostDendrite_put(A, b, w0, 2., wS, j, s);
        if (s.tertiary <= 0. || len < .06) continue;
        float reachT = .48 * dt;
        vec2 r = q - a;
        float bd = length(r - dS * clamp(dot(r, dS), 0., len)) - (reachT + tw + w0);
        if (bd >= A.d) continue;
        for (int n = 0; n < 3; n++) {
            float s2 = len * (.3 + .22 * float(n));
            if (s2 > len - .035) break;
            vec2 ra = a + dS * s2;
            float wAt = mix(w0, w1, s2 / len);
            float hT = frostDendrite_hash(j * 7. + float(n), 5. + s.seed);
            float hA = frostDendrite_hash(j * 7. + float(n) + 31. * sideId, 6. + s.seed);
            float tl = s.tertiary * min(reachT, .7 * (len - s2) + .015) * (1. + var * (hT - .5)) * (1. + .5 * asy * (hA - .5));
            float lo = min(tl, reachT);
            if (lo > wAt + .004) {
                float ww = tw * clamp(lo / .05, .5, 1.);
                vec3 bt = frostDendrite_bar(q, ra, dO, lo, ww, ww * s.taper);
                bt.x = max(bt.x, clip);
                frostDendrite_put(A, bt, ww, 3., wO, j, s);
            }
            float li = min(.85 * tl, .5 * (t - s2) - 1.5 * tw);
            if (li > wAt + .004) {
                float ww = tw * clamp(li / .05, .5, 1.);
                vec3 bt = frostDendrite_bar(q, ra, dI, li, ww, ww * s.taper);
                bt.x = max(bt.x, clip);
                frostDendrite_put(A, bt, ww, 3., wI, j, s);
            }
        }
    }
}

FrostDendrite frostDendrite(vec2 p, float radius, float branches, FrostDendriteSpec s) {
    float R = max(radius, 1e-4);
    vec2 x = p / R;
    float r = length(x);
    float thin = sat(s.thinning);
    float hMax = s.plateHeight + s.ridgeSlope * max(s.armWidth, .05) + s.rimHeight;
    float lip = max(s.ridgeSlope, s.bevelSlope) + thin * hMax;
    FrostDendrite o;
    o.value = r; o.lip = lip;
    float extent = max(1.02, s.branchEnd + .3 * (s.branchEnd - s.branchStart) + 1.6 * s.branchReach + .06);
    if (r > extent + .1) {
        float d = r - extent;
        o.d = d * R; o.edge = -o.d; o.axis = 0.;
        o.height = (s.edgeHeight - s.bevelSlope * d) * R;
        o.arm = 0.; o.order = 0.; o.ridge = 0.; o.facet = 0.; o.facetId = 3.; o.bevel = 1.;
        o.tangent = r > 0. ? x / r : vec2(float(1), float(0)); o.armId = 0.; o.branchId = -1.;
        return o;
    }
    float ang = atan(x.y, x.x);
    float kf = floor(ang / (local_PI / 3.) + .5);
    float phi = ang - kf * (local_PI / 3.);
    float side = phi >= 0. ? 1. : -1.;
    float k = mod(kf + 6., 6.), kn = mod(kf + side + 6., 6.);
    float angK = kf * (local_PI / 3.), angN = (kf + side) * (local_PI / 3.);
    vec2 qa = rot2(-angK) * x, qn = rot2(-angN) * x;
    FrostDendriteAcc A = FrostDendriteAcc(1e5, -1e5, 0., 1., -1., 0., 0., 0., 1e5, vec2(float(1), float(0)));
    float hubIn = s.hubRadius * FROST_DENDRITE_S60;
    float dh = frostDendrite_hex(x, hubIn);
    frostDendrite_put(A, vec3(dh, 0., 1.), s.hubPlate, 0., r > 1e-6 ? x / r : vec2(float(1), float(0)), -1., s);
    float nR = clamp(floor(s.rims + .5), 0., 4.);
    for (int i = 1; i <= 4; i++) {
        if (float(i) > nR) break;
        float dr = abs(frostDendrite_hex(x, hubIn * float(i) / (nR + 1.)));
        float rim = min(s.plateHeight + s.ridgeSlope * s.hubPlate + s.rimHeight - s.ridgeSlope * dr,
                        s.plateHeight + s.ridgeSlope * max(-dh, 0.));
        if (rim > A.roof) { A.roof = rim; A.order = 0.; A.crest = dr; A.cap = .03; A.e = 0.; A.kind = 0.; A.id = -1.; }
    }
    frostDendrite_core(A, qa, k, angK, s);
    frostDendrite_core(A, qn, kn, angN, s);
    frostDendrite_half(A, vec2(qa.x, side * qa.y), k, side, angK, 0., branches, s);
    float rdO = r * sin(abs(phi)), rdN = r * sin(local_PI / 6. - abs(phi));
    if (rdO < A.d) frostDendrite_half(A, vec2(qa.x, -side * qa.y), k, -side, angK, rdO, branches, s);
    if (rdN < A.d) frostDendrite_half(A, vec2(qn.x, -side * qn.y), kn, -side, angN, rdN, branches, s);
    frostDendrite_bound(A, .5 * r, s);
    float e = -A.d;
    float hb = s.edgeHeight + s.bevelSlope * e;
    float H = min(hb, A.roof);
    H = min(H, H * (1. - thin * min(r, 1.)));
    o.d = A.d * R;
    o.edge = e * R;
    o.height = H * R;
    o.axis = 1. - smoothstep(.016, .044, A.prim - A.d);
    o.arm = max(qa.x, 0.);
    o.order = A.order;
    float band = min(.02, max(s.plateHeight - s.edgeHeight, 0.) / max(s.bevelSlope - s.ridgeSlope, .05)) + .002;
    o.bevel = smoothstep(-.0008, .0008, A.roof - hb) * fallstep(band, 1.5 * band, e);
    o.facet = (1. - o.bevel) * smoothstep(0., .003, A.cap - A.e);
    o.facetId = o.bevel > .5 ? 3. : (A.cap - A.e <= 0. ? 0. : (A.kind > .5 ? 2. : 1.));
    o.ridge = (1. - o.bevel) * fallstep(.06, .18, A.crest / max(A.cap, 1e-4));
    o.tangent = A.dir;
    o.armId = k;
    o.branchId = A.order >= 2. ? A.id : -1.;
    return o;
}

FrostDendrite frostDendrite(vec2 p, float radius, float branches) {
    return frostDendrite(p, radius, branches, frostDendriteSpec());
}

float frostDendriteSolid(vec3 p, float radius, float branches, FrostDendriteSpec s, out FrostDendrite r) {
    r = frostDendrite(p.xz, radius, branches, s);
    return max(max(r.d, -p.y), (p.y - r.height) / sqrt(1. + r.lip * r.lip));
}

float specimenDistance(vec3 p) {
    FrostDendrite crystal;
    return frostDendriteSolid(p,.91,7.,frostDendriteSpec(),crystal);
}

vec3 specimenAlbedo(vec3 p,vec3 n,vec3 v) {
    FrostDendrite crystal=frostDendrite(p.xz,.91,7.);
    return mix(vec3(.18,.34,.45),vec3(.88,.97,1.),clamp(.32+crystal.ridge+.2*crystal.facet,0.,1.));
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
