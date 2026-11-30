shader_type canvas_item;

render_mode unshaded, blend_disabled;

// Source: materials/lib/10_opal.glsl. See THIRD_PARTY_NOTICES.txt.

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

const int OPAL_LAYER_MAX = 8;

const int OPAL_HOST_BLACK = 0, OPAL_HOST_WHITE = 1, OPAL_HOST_CRYSTAL = 2, OPAL_HOST_BOULDER = 3, OPAL_HOST_JELLY = 4;

const int OPAL_PAT_CELLULAR = 0, OPAL_PAT_HARLEQUIN = 1, OPAL_PAT_RIBBON = 2, OPAL_PAT_PINFIRE = 3, OPAL_PAT_BROAD = 4;

const vec3 OPAL_SCATTER_RGB = vec3(.661, 1., 1.956);

struct OpalDomain {
    vec3 fire; float potch; float seam;
    vec3 body; vec3 transmit; vec3 color;
    float id; vec3 plane; float lambda; float bragg; float depth;
    float rough; float matrix; vec3 refr;
};

struct OpalSpec {
    float fire, scale; vec3 stretch; float jitter, sizeVar, warp; vec2 spacing; float hueBias;
    float width, spread, drift, mosaic, lamellae, lamFreq, coverage, seam, soft, depth;
    int layers; vec3 axis; float band, peak, families, gradient, shimmer, broad, broadScale, seed;
    vec3 body; float clarity; vec3 tint; float scatter, polish, matrix; vec3 matrixCol; float ior;
    vec3 sun, sky; float path;
};

struct OpalHit { vec3 resp; float b, wA, seamM, o1, m1, lam1, id1, id2, mix2; vec3 g1; };

const vec3 specimenEye = vec3(0.93, 1.25, 1.53), specimenTarget = vec3(0.0, 0.01, 0.0);

const float specimenRadius = 1.11, specimenFloor = -0.17;

const float specimenGloss = 88.0, specimenSpecular = 0.52;

uniform vec2 uResolution;

struct GalleryState {
    vec4 galleryPixel;
    vec4 fragColor;
};

float specimenDistance(vec3 p) {
    return max((length(p/vec3(.84,.41,.63))-1.)*.41,-p.y-.16);
}

OpalSpec opalSpec() {
    OpalSpec s;
    s.fire = 1.; s.scale = 1.; s.stretch = vec3(1); s.jitter = 1.; s.sizeVar = .6; s.warp = .12;
    s.spacing = vec2(150., 215.); s.hueBias = -.25;
    s.width = .13; s.spread = .42; s.drift = .22; s.mosaic = .1;
    s.lamellae = .3; s.lamFreq = 9.; s.coverage = .85; s.seam = .035; s.soft = .015; s.depth = .1;
    s.layers = 5; s.axis = vec3(0, 1, 0); s.band = .07; s.peak = .75; s.families = 1.; s.gradient = .06;
    s.shimmer = .3; s.broad = .22; s.broadScale = 2.8; s.seed = 0.;
    s.body = vec3(.035, .035, .04); s.clarity = 0.; s.tint = vec3(.93, .93, .94); s.scatter = .04;
    s.polish = .95; s.matrix = 0.; s.matrixCol = vec3(.34, .2, .11); s.ior = 1.45;
    s.sun = vec3(1.9, 1.75, 1.55); s.sky = vec3(.2, .22, .26); s.path = 1e3;
    return s;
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

float fbm(vec2 p) { float a = .5, s = 0.; for (int i = 0; i < 5; i++) { s += a * vnoise(p); p = mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6)) * p; a *= .5; } return s; }

float fbm(vec3 p) { float a = .5, s = 0.; for (int i = 0; i < 5; i++) { s += a * vnoise(p); p = p * 2.02 + vec3(3.1, 1.7, 5.3); a *= .5; } return s; }

float opalFresnel(float cosi, float ior) {
    float c = clamp(cosi, 0., 1.), eta = max(ior, 1.);
    float s2 = (1. - c * c) / (eta * eta);
    float ct = sqrt(max(1. - s2, 0.));
    float rs = (c - eta * ct) / max(c + eta * ct, 1e-6);
    float rp = (eta * c - ct) / max(eta * c + ct, 1e-6);
    return .5 * (rs * rs + rp * rp);
}

vec3 opalExpInt(vec3 sig, float L) {
    vec3 r;
    r.x = sig.x > 1e-4 ? (1. - exp(-sig.x * L)) / sig.x : L;
    r.y = sig.y > 1e-4 ? (1. - exp(-sig.y * L)) / sig.y : L;
    r.z = sig.z > 1e-4 ? (1. - exp(-sig.z * L)) / sig.z : L;
    return r;
}

float fallstep(float lo, float hi, float x) { return 1. - smoothstep(lo, hi, x); }

vec3 hash33(vec3 q) { q = fract(q * vec3(.1031, .1030, .0973)); q += dot(q, q.yxz + 33.33); return fract((q.xxy + q.yxx) * q.zyx); }

void opalNearest2(vec3 x, float jitter, float sizeVar, float seed, out vec3 c1, out vec3 c2, out vec3 q1, out vec3 q2, out float b) {
    vec3 f = floor(x);
    float d1 = 1e9, d2 = 1e9;
    c1 = f; c2 = f; q1 = f; q2 = f;
    for (int k = -1; k <= 1; k++) for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
        vec3 c = f + vec3(float(i), float(j), float(k));
        vec4 h = vec4(hash33(c + seed * 7.13), hash13(c * 1.91 + 5.3 + seed));
        vec3 q = c + .5 + jitter * (h.xyz - .5);
        vec3 r = q - x;
        float d = dot(r, r) - .45 * sizeVar * h.w;
        if (d < d1) { d2 = d1; c2 = c1; q2 = q1; d1 = d; c1 = c; q1 = q; }
        else if (d < d2) { d2 = d; c2 = c; q2 = q; }
    }
    b = max(d2 - d1, 0.) / max(2. * length(q2 - q1), 1e-5);
}

float sat(float x) { return clamp(x, 0., 1.); }

void opalCellParams(vec3 c, OpalSpec s, vec3 ax, vec3 ta, vec3 tb, out vec3 g, out float dnm, out float order, out float id) {
    vec3 h = hash33(c + s.seed * 17.31 + 3.7);
    vec3 h2 = hash33(c * 1.37 + 11.1 + s.seed * 5.9);
    float tilt = max(s.spread, 0.) * sqrt(h.x), az = local_TAU * h.y;
    vec2 dv = vec2(vnoise(c * .31 + 5. + s.seed), vnoise(c * .31 + 19.7 + s.seed)) - .5;
    vec2 tv = tilt * vec2(cos(az), sin(az)) + max(s.drift, 0.) * 2. * dv;
    g = normalize(ax + tv.x * ta + tv.y * tb);
    float u = pow(h.z, exp2(-1.5 * clamp(s.hueBias, -1., 1.)));
    dnm = mix(s.spacing.x, s.spacing.y, u);
    order = sat((s.coverage * 1.1 - h2.x) * 12.);
    id = h2.y;
}

float opalLobe(float x, float mu, float s1, float s2) { float t = (x - mu) / (x < mu ? s1 : s2); return exp(-.5 * t * t); }

vec3 opalCMF(float l) {
    return vec3(1.056 * opalLobe(l, 599.8, 37.9, 31.) + .362 * opalLobe(l, 442., 16., 26.7) - .065 * opalLobe(l, 501.1, 20.4, 26.2),
                .821 * opalLobe(l, 568.8, 46.9, 40.5) + .286 * opalLobe(l, 530.9, 16.3, 31.1),
                1.217 * opalLobe(l, 437., 11.8, 36.) + .681 * opalLobe(l, 459., 26., 13.8));
}

vec3 opalBandRGB(float lambda, float rel) {
    float w = max(rel, 0.) * lambda;
    vec3 xyz = (opalCMF(lambda - .3 * w) + opalCMF(lambda) + opalCMF(lambda + .3 * w)) * (w / (3. * 106.86));
    vec3 rgb = vec3(dot(vec3(3.2406, -1.5372, -.4986), xyz),
                    dot(vec3(-.9689, 1.8758, .0415), xyz),
                    dot(vec3(.0557, -.204, 1.057), xyz));
    float Y = max(xyz.y, 0.), m = min(rgb.r, min(rgb.g, rgb.b));
    if (m < 0.) rgb = Y + (rgb - Y) * (Y / max(Y - m, 1e-6));
    return max(rgb, 0.);
}

vec3 opalResponse(vec3 g, float dnm, vec3 xl, vec3 cid, vec3 n, vec3 l, vec3 v, vec3 sunIn, OpalSpec s,
                  out float lam, out float mask) {
    float ior = max(s.ior, 1.0001);
    vec3 fu = normalize(abs(g.y) < .9 ? cross(g, vec3(0, 1, 0)) : cross(g, vec3(1, 0, 0)));
    if (s.mosaic > 0.) {
        vec3 w = vec3(vnoise(xl * 1.3 + cid), vnoise(xl * 1.3 + cid + 13.1), vnoise(xl * 1.3 + cid + 27.3)) - .5;
        g = normalize(g + 2. * s.mosaic * w);
        fu = normalize(fu - g * dot(fu, g));
    }
    vec3 fw = cross(g, fu);
    float roll = local_TAU * hash13(cid + 41.7 + s.seed);
    float lm = 1.;
    if (s.lamellae > 0. && s.lamFreq > 0.) {
        vec3 gl = g * (1. / 3.) + .942809 * (cos(roll) * fu + sin(roll) * fw);
        float sp = hash13(cid + 77.1);
        float u = dot(xl, gl) * s.lamFreq * (.7 + .6 * sp) + sp * 7.;
        float st = .5 + .5 * sin(local_TAU * u);
        lm = mix(1., .5 + .5 * smoothstep(.05, .75, st), clamp(s.lamellae, 0., 1.));
        dnm *= 1. + .012 * s.lamellae * sin(local_PI * u + 1.3);
    }
    if (s.gradient > 0.) {
        dnm *= 1. + 2. * s.gradient * (vnoise(xl * .9 + cid * 1.7 + 71.) - .5);
    }
    vec3 hv = l + v;
    float hl = length(hv);
    vec3 h = hl > 1e-4 ? hv / hl : n;
    float iw = 1. / max(s.width, 1e-3), bw = clamp(s.band, 0., .3), fam = clamp(s.families, 0., 1.);
    vec3 col = vec3(0);
    mask = 0.; lam = 0.;
    float bestW = -1.;
    for (int i = 0; i < 4; i++) {
        float wf = i == 0 ? 1. : fam;
        if (wf <= 0.) break;
        float ph = roll + float(i) * 2.0944;
        vec3 gi = i == 0 ? g : g * (1. / 3.) + .942809 * (cos(ph) * fu + sin(ph) * fw);
        float ang = acos(clamp(abs(dot(h, gi)), 0., 1.)) * iw;
        float mk = hl > 1e-4 ? exp(-ang * ang) * wf : 0.;
        float lamS = 2. * ior * dnm * .5 * (abs(dot(l, gi)) + abs(dot(v, gi)));
        vec3 gv = dot(gi, v) < 0. ? -gi : gi;
        float cv = dot(gv, v);
        vec3 eo = refract(2. * cv * gv - v, -n, ior);
        float skyW = dot(eo, eo) > .5 ? pow(max(eo.y, 0.), 3.) * wf : 0.;
        float lamK = 2. * ior * dnm * cv;
        if (mk > 1e-3) col += sunIn * mk * opalBandRGB(lamS, bw);
        if (skyW > 1e-3) col += s.sky * skyW * opalBandRGB(lamK, bw);
        if (i == 0 && s.shimmer > 0.) col += s.shimmer * (s.sky + .2 * sunIn) * opalBandRGB(lamK, 2. * bw);
        float wsun = mk * max(sunIn.g, 0.), wsky = skyW * s.sky.g;
        if (max(wsun, wsky) > bestW) { bestW = max(wsun, wsky); lam = wsun >= wsky ? lamS : lamK; }
        mask = max(mask, mk);
    }
    return lm * col;
}

OpalHit opalLattice(vec3 xq, float fade, float seedOff, OpalSpec s, vec3 ax, vec3 ta, vec3 tb,
                    vec3 n, vec3 lin, vec3 vin, vec3 sunIn) {
    OpalHit h;
    OpalSpec t = s;
    t.seed = s.seed + seedOff;
    vec3 c1, c2, q1, q2;
    opalNearest2(xq, clamp(s.jitter, 0., 1.), clamp(s.sizeVar, 0., 1.), t.seed, c1, c2, q1, q2, h.b);
    vec3 g2; float d1, d2, o2, i2, lam2, m2;
    opalCellParams(c1, t, ax, ta, tb, h.g1, d1, h.o1, h.id1);
    opalCellParams(c2, t, ax, ta, tb, g2, d2, o2, i2);
    vec3 R1 = vec3(0), R2 = vec3(0);
    h.lam1 = 0.; h.m1 = 0.; m2 = 0.; h.id2 = i2;
    if (h.o1 > 0.) R1 = h.o1 * opalResponse(h.g1, d1, xq - q1, c1, n, lin, vin, sunIn, t, h.lam1, h.m1);
    h.wA = .5 + .5 * smoothstep(0., max(fade, .002), h.b);
    if (o2 > 0. && h.wA < 1.) R2 = o2 * opalResponse(g2, d2, xq - q2, c2, n, lin, vin, sunIn, t, lam2, m2);
    h.seamM = 1.;
    float sw = max(fade - max(s.soft, .002), 0.);
    if (s.seam > 0.) h.seamM = 1. - fallstep(0., s.seam + sw, h.b) * s.seam / (s.seam + sw);
    h.resp = mix(R2, R1, h.wA) * h.seamM;
    h.mix2 = mix(o2 * m2, h.o1 * h.m1, h.wA) * h.seamM;
    return h;
}

OpalDomain opalDomains(vec3 p, vec3 normal, vec3 view, float size, vec3 light, OpalSpec s) {
    OpalDomain r;
    r.fire = vec3(0); r.potch = 1.; r.seam = 0.; r.body = vec3(0); r.transmit = vec3(0); r.color = vec3(0);
    r.id = 0.; r.plane = vec3(0, 1, 0); r.lambda = 0.; r.bragg = 0.; r.depth = 0.; r.matrix = 0.;
    float ior = clamp(s.ior, 1.0001, 3.);
    vec3 v = normalize(view), n = normalize(normal);
    float dv = dot(n, v);
    if (dv < .02) { n = normalize(n + v * (.02 - dv)); dv = dot(n, v); }
    vec3 vi = refract(-v, n, 1. / ior);
    r.refr = vi;
    vec3 vin = -vi;
    float cosV = max(dot(vin, n), .05);
    vec3 L = normalize(light);
    float cl = dot(n, L);
    float sunOn = smoothstep(0., .05, cl);
    vec3 lin = cl > 0. ? -refract(-L, n, 1. / ior) : n;
    float cosL = max(dot(lin, n), .05);
    float Tv0 = 1. - opalFresnel(dv, ior);
    vec3 sunIn = max(s.sun, 0.) * (1. - opalFresnel(cl, ior)) * sunOn;
    float path = max(s.path, 0.);
    vec3 sigA = -log(clamp(pow(max(s.tint, 0.), vec3(2.2)), 1e-3, 1.));
    vec3 sigS = max(s.scatter, 0.) * OPAL_SCATTER_RGB;
    vec3 sigT = sigA + sigS;
    vec3 ax = normalize(length(s.axis) > 1e-6 ? s.axis : vec3(0, 1, 0));
    vec3 ta = normalize(abs(ax.y) < .9 ? cross(ax, vec3(0, 1, 0)) : cross(ax, vec3(1, 0, 0)));
    vec3 tb = cross(ax, ta);
    float sc = max(size, 1e-4) * max(s.scale, 1e-3);
    vec3 dsc = sc * max(s.stretch, vec3(.05));
    int K = clamp(s.layers, 1, OPAL_LAYER_MAX);
    float zbar = max(s.depth, 0.);
    float dz = zbar / float(K);
    float rLayer = 1. - pow(1. - clamp(s.peak, 0., .95), dz / (.6 * sc));
    float soft = max(s.soft, .002);
    float sweepZ = length(vi - n * dot(vi, n)) / cosV / sc;
    float bfrac = clamp(s.broad, 0., 1.), bscale = max(s.broadScale, 1.);
    OpalSpec sb = s;
    sb.mosaic = s.mosaic * 2.5;
    vec3 fire = vec3(0);
    float Tacc = 1., best = -1.;
    for (int k = 0; k < OPAL_LAYER_MAX; k++) {
        if (k >= K || s.fire <= 0. || zbar <= 0.) break;
        float z = (float(k) + .5) * dz, t = z / cosV;
        if (t > path) break;
        vec3 x = p + vi * t;
        vec3 xq = x / dsc;
        if (s.warp > 0.)
            xq += 2. * s.warp * (vec3(vnoise(xq * .35 + s.seed), vnoise(xq * .35 + 31.4 + s.seed), vnoise(xq * .35 + 57.2 + s.seed)) - .5);
        float fdep = float(k) / float(K);
        float fade = soft + sweepZ * dz * (.5 + 6. * fdep);
        OpalHit h = opalLattice(xq, fade, 0., s, ax, ta, tb, n, lin, vin, sunIn);
        float wc = 0.;
        OpalHit hb;
        if (bfrac > 0.) {
            hb = opalLattice(xq / bscale, fade / bscale, 19.7, sb, ax, ta, tb, n, lin, vin, sunIn);
            wc = mix(step(hb.id2, bfrac), step(hb.id1, bfrac), hb.wA);
        }
        vec3 resp = h.resp;
        float o1 = h.o1, m1 = h.m1, seamM = h.seamM, mk = h.mix2, lam1 = h.lam1, id1 = h.id1, b = h.b;
        vec3 g1 = h.g1;
        if (wc > 0.) {
            resp = mix(resp, hb.resp, wc);
            mk = mix(mk, hb.mix2, wc);
            if (wc > .5) { o1 = hb.o1; m1 = hb.m1; seamM = hb.seamM; lam1 = hb.lam1; id1 = hb.id1; g1 = hb.g1; b = hb.b * bscale; }
        }
        vec3 att = exp(-sigT * (t + z / cosL));
        resp *= rLayer * att * Tacc * (1. - .75 * fdep) / (1. - .375 * float(K - 1) / float(K));
        fire += resp;
        float score = dot(resp, vec3(.2126, .7152, .0722));
        if (k == 0) { r.seam = b; r.potch = 1. - o1 * seamM; r.id = id1; r.plane = g1; r.lambda = lam1; }
        if (score > best && score > 1e-5) { best = score; r.id = id1; r.plane = g1; r.lambda = lam1; r.depth = z; }
        r.bragg = max(r.bragg, mk);
        Tacc *= 1. - .36 * rLayer * mk;
    }
    fire *= max(s.fire, 0.);
    float clar = clamp(s.clarity, 0., 1.);
    float tbar = min(zbar / cosV, path);
    float Lv = mix(tbar, path, clar);
    float kl = cosV / cosL;
    vec3 body = sigS * opalExpInt(sigT * (1. + kl), Lv) * (sunIn * cosL + s.sky);
    if (clar < 1.) {
        vec3 bc = pow(max(s.body, 0.), vec3(2.2));
        body += (1. - clar) * Tacc * bc * exp(-sigT * tbar * (1. + kl)) * (sunIn * cosL + s.sky);
    }
    float Tout = 1. - opalFresnel(1., ior);
    vec3 trans = exp(-sigT * path) * clar * Tacc * Tout;
    float m = 0.;
    if (s.matrix > 0.) {
        float f = fbm(p / sc * .3 + s.seed * 3.3);
        float thr = mix(.78, .3, clamp(s.matrix, 0., 1.));
        m = smoothstep(thr - .03, thr + .03, f);
    }
    r.matrix = m;
    r.fire = Tv0 * fire * (1. - m);
    r.body = Tv0 * body * (1. - m);
    r.transmit = Tv0 * trans * (1. - m);
    r.color = r.fire + r.body;
    r.rough = mix(mix(.42, .045, clamp(s.polish, 0., 1.)), .09, m);
    return r;
}

OpalDomain opalDomains(vec3 p, vec3 normal, vec3 view, float size) {
    return opalDomains(p, normal, view, size, normalize(vec3(-.55, .8, .4)), opalSpec());
}

vec3 specimenAlbedo(vec3 p,vec3 n,vec3 v) {
    OpalDomain stone=opalDomains(p,n,v,.17,normalize(vec3(-.6,.9,.5)),opalSpec());
    return stone.color;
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
