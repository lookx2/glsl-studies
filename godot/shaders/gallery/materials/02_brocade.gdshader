shader_type canvas_item;

render_mode unshaded, blend_disabled;

// Source: materials/lib/02_brocade.glsl. See THIRD_PARTY_NOTICES.txt.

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

struct SilkBrocadeSpec {
    float warps, pickRatio, satinEnds, satinStep, groundRelief, bindDepth;
    float brocadePicks, tieEvery, tieStep, tieDepth, doubled, helixAngle, helixRelief, turnIn, pucker;
    float latticeAmp, latticePeriod, wander, footprint, motifOn;
    vec3 groundColor, weftColor, goldColor, flossColor;
    float sheen;
};

struct Brocade {
    float h; float motif; float tie; float thread; vec2 tangent;
    float gold; float floss; float weft;
    vec2 ids; float row; float sdf; float region; float fade; float lip; float hmax; float helix; float across; float fadeWarp;
    float filament; float top; float filamentX;
};

const vec3 specimenEye = vec3(0.85, 1.52, 1.72), specimenTarget = vec3(0.0, 0.0, 0.0);

const float specimenRadius = 1.45, specimenFloor = -0.22;

const float specimenGloss = 34.0, specimenSpecular = 0.13;

uniform vec2 uResolution;

struct GalleryState {
    vec4 galleryPixel;
    vec4 fragColor;
};

float specimenBox(vec3 p, vec3 size) {
    vec3 d=abs(p)-size;
    return length(max(d,0.))+min(max(d.x,max(d.y,d.z)),0.);
}

vec3 brocadePoint(vec3 p) { p.y-=.09*sin(4.*p.x+.6*p.z); return p; }

float specimenDistance(vec3 p) { return .75*specimenBox(brocadePoint(p),vec3(.94,.023,.71)); }

SilkBrocadeSpec silkBrocadeSpec() {
    return SilkBrocadeSpec(240., 1.25, 8., 3., .13, .7,
                           2., 6., 2., .3, .25, .55, .05, 1.6, .15,
                           .55, 3., .25, 0., 1.,
                           vec3(.30, .018, .035), vec3(.22, .02, .03), vec3(.78, .56, .26), vec3(.52, .62, .47),
                           1.);
}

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

float fallstep(float lo, float hi, float x) { return 1. - smoothstep(lo, hi, x); }

float silkBrocade_cr(float t) { t = clamp(t, -1., 1.); return 1. - t * t; }

float silkBrocade_bump(float t) { t = clamp(t, -1., 1.); t = 1. - t * t; return t * t; }

float silkBrocade_taper(float x) { x = clamp(x, 0., 1.); return x * (2. - x); }

float silkBrocade_ell(vec2 p, vec2 r) { return (length(p / r) - 1.) * min(r.x, r.y); }

vec2 silkBrocade_rot(vec2 p, float a) { float c = cos(a), s = sin(a); return vec2(c * p.x + s * p.y, -s * p.x + c * p.y); }

float silkBrocade_leaf(vec2 p, float len, float wid) {
    p = vec2(abs(p.y), abs(p.x - .5 * len));
    float hl = .5 * len, r = (hl * hl + wid * wid) / (2. * wid), d = r - wid;
    return (p.y - hl) * d > p.x * hl ? length(p - vec2(0., hl)) : length(p - vec2(-d, 0.)) - r;
}

vec2 silkBrocade_compartment(vec2 c) {
    vec2 a = vec2(abs(c.x), c.y);
    vec2 fp = c - vec2(0., .02);
    float fruit = (silkBrocade_ell(fp, vec2(.33, .40)) + .015 * (.5 + .5 * cos(14. * atan(fp.x, fp.y)))) / 1.32;
    float win = silkBrocade_ell(c - vec2(0., -.01), vec2(.205, .265));
    float gold = max(fruit, -win);
    vec2 sp = c - vec2(0., -.01), g = vec2(.1, .095);
    float seed = length(sp - g * floor(sp / g + .5)) - .028;
    gold = min(gold, max(seed, win + .07));
    float lining = abs(win + .03) - .014;
    float crown = min(length(c - vec2(0., .47)) - .075, length(a - vec2(.12, .43)) - .058);
    crown = min(crown, silkBrocade_leaf(silkBrocade_rot(a - vec2(.16, .38), .45), .2, .035));
    gold = min(gold, crown);
    float sx = (c.x - .03 * sin(c.y * 5.)) / 1.012;
    gold = min(gold, max(abs(sx) - .034, abs(c.y + .86) - .5));
    vec2 lp = a - vec2(0., -.02);
    float R = .565, rl = length(lp);
    float ang = atan(lp.y, max(lp.x, 1e-5));
    float tt = (ang + 1.42) / 2.05;
    float wt = 4. * clamp(tt, 0., 1.) * (1. - clamp(tt, 0., 1.));
    float leaf = (abs(rl - R) - .125 * wt * (1. + .09 * cos(local_TAU * 6. * tt))) / 1.3;
    leaf = max(leaf, (abs(tt - .5) - .5) * R * 2.05);
    float floss = min(max(leaf, -(abs(rl - R) - .011)), lining);
    floss = min(floss, silkBrocade_leaf(silkBrocade_rot(a - vec2(.2, .56), .75), .32, .065));
    floss = min(floss, silkBrocade_leaf(silkBrocade_rot(a - vec2(.04, -.8), -.55), .27, .06));
    floss = min(floss, silkBrocade_leaf(silkBrocade_rot(a - vec2(.04, -1.08), -.35), .22, .05));
    return vec2(gold, floss);
}

vec2 silkBrocade_junction(vec2 c) {
    vec2 a = abs(c);
    float gold = length(c) - .085;
    float petal = min(silkBrocade_leaf(vec2(a.y, a.x) - vec2(.1, 0.), .2, .055), silkBrocade_leaf(a - vec2(.11, 0.), .17, .045));
    return vec2(gold, petal);
}

vec2 silkBrocade_motif(vec2 q, float A, float P) {
    float th = local_TAU * q.y / P, sn = sin(th), cs = cos(th), k0 = floor(q.x);
    float band = 1e5;
    for (int n = -1; n <= 2; n++) {
        float k = k0 + float(n), sg = mod(k, 2.) < .5 ? 1. : -1.;
        float dx = sg * A * local_TAU / P * cs;
        band = min(band, abs(q.x - k - sg * A * sn) / sqrt(1. + dx * dx));
    }
    float gold = band - .045, floss = 1e5;
    float j0 = floor(q.x), j1 = q.x - j0 < .5 ? j0 - 1. : j0 + 1.;
    for (int n = 0; n < 2; n++) {
        float j = n == 0 ? j0 : j1;
        float yc = (mod(j, 2.) < .5 ? .75 : .25) * P;
        vec2 c = vec2(q.x - j - .5, mod(q.y - yc + .5 * P, P) - .5 * P);
        vec2 m = silkBrocade_compartment(c);
        vec2 jn = silkBrocade_junction(vec2(c.x, mod(c.y, P) - .5 * P));
        gold = min(gold, min(m.x, jn.x));
        floss = min(floss, min(m.y, jn.y));
    }
    floss = max(floss, .014 - gold);
    return vec2(gold, floss);
}

vec2 silkBrocadeBounds(float repeat, float loft, SilkBrocadeSpec s) {
    float wp = max(repeat, 1e-4) / clamp(s.warps, 8., 4000.);
    float pp = wp * clamp(s.pickRatio, .3, 4.);
    float rp = pp * clamp(floor(s.brocadePicks + .5), 1., 8.);
    float gA = clamp(s.groundRelief, 0., .5) * wp, H = gA + clamp(loft, 0., .8 * rp);
    float Lt = max(s.turnIn, .2) * wp, psi = clamp(s.helixAngle, 0., 1.4);
    float tDepth = clamp(s.tieDepth, 0., 1.), dbl = clamp(s.doubled, 0., .9), hRel = clamp(s.helixRelief, 0., .3);
    float bd = clamp(s.bindDepth, 0., 1.), on = clamp(s.motifOn, 0., 1.);
    float pk = clamp(s.pucker, 0., 1.) * H * on;
    float fp = max(s.footprint, 0.), hp = .25 * rp / max(cos(psi), .3);
    float fw = fallstep(.3, .9, fp / wp), fr = fallstep(.3, .9, fp / rp), fh = fallstep(.3, .9, fp / hp);
    float lG = fw * gA * 1.15 * max(4. / wp + .64 / wp, 4. / pp + 1.72 * bd / pp);
    float lT = 2.6 / Lt;
    float lP = 4. / rp + dbl * 1.54 / .45 * 2. / rp;
    float lD = tDepth * 4. / wp;
    float lX = hRel * fh * (local_PI / hp * (1. + tan(psi)) + 1.54 / .45 * 2. / rp);
    float lF = 1.06 * H * (lT + fr * (sqrt(lP * lP + lD * lD) + lX));
    float lR = fr * .6 * gA * (4. / (.7 * wp) + 6. / rp + lT);
    float lK = pk * 1.54 / (3. * Lt);
    return vec2(max(lG, on * (lF + lR)) + lK, max(1.105 * gA, on * (1.06 * H + .6 * gA)) + pk);
}

Brocade silkBrocade(vec2 uv, float repeat, float loft, SilkBrocadeSpec s) {
    float rep = max(repeat, 1e-4);
    float wp = rep / clamp(s.warps, 8., 4000.);
    float pp = wp * clamp(s.pickRatio, .3, 4.);
    float nb = clamp(floor(s.brocadePicks + .5), 1., 8.);
    float rp = pp * nb;
    float gA = clamp(s.groundRelief, 0., .5) * wp;
    float lo = clamp(loft, 0., .8 * rp);
    float H = gA + lo;
    float Lt = max(s.turnIn, .2) * wp;
    float tDepth = clamp(s.tieDepth, 0., 1.), dbl = clamp(s.doubled, 0., .9);
    float hRel = clamp(s.helixRelief, 0., .3), psi = clamp(s.helixAngle, 0., 1.4);
    float pk = clamp(s.pucker, 0., 1.) * H * clamp(s.motifOn, 0., 1.);
    float on = clamp(s.motifOn, 0., 1.);
    float fp = max(s.footprint, 0.);
    float fw = fallstep(.3, .9, fp / wp);
    float fr = fallstep(.3, .9, fp / rp);
    float hp = .25 * rp / max(cos(psi), .3);
    float fh = fallstep(.3, .9, fp / hp);
    vec2 w = uv / vec2(wp, pp);
    float wa = max(s.wander, 0.);
    w.x += 2. * wa * (vnoise(vec2(w.y * .021, 3.1)) - .5);
    float offV = 2. * wa * (vnoise(vec2(w.x * .017, 7.7)) - .5);
    w.y += offV;
    float i = floor(w.x), fx = fract(w.x) - .5;
    float j = floor(w.y), fy = fract(w.y) - .5;
    float n = clamp(floor(s.satinEnds + .5), 2., 16.), k = floor(s.satinStep + .5);
    float b = mod(k * i, n);
    float dv = mod(w.y - b - .5 + .5 * n, n) - .5 * n;
    float wv = 1. + .3 * (hash11(i * .6181 + 1.37) - .5);
    float bd = clamp(s.bindDepth, 0., 1.);
    float hw = gA * (.3 + .7 * wv * silkBrocade_cr(2. * fx) * (1. - bd * silkBrocade_bump(dv / .9)));
    float hb = 0.;
    for (int a = -1; a <= 1; a++) {
        float ia = i + float(a), r = mod(k * ia - j, n);
        if (r < .5 || r > n - .5) hb = max(hb, silkBrocade_bump((w.x - ia - .5) / 1.5));
    }
    float wj = 1. + .2 * (hash11(j * .7713 + 4.1) - .5);
    float hweft = gA * wj * (.15 + .72 * hb) * silkBrocade_cr(2. * fy);
    float isWeft = hweft > hw ? 1. : 0.;
    float qs = 2. / rep, A = clamp(s.latticeAmp, 0., .9), P = max(s.latticePeriod, .5);
    vec2 mc = on > 0. ? silkBrocade_motif(uv * qs, A, P) / qs : vec2(1e3);
    float rr = floor(w.y / nb), ft = 2. * fract(w.y / nb) - 1.;
    float vRow = ((rr + .5) * nb - offV) * pp;
    vec2 mr = on > 0. ? silkBrocade_motif(vec2(uv.x, vRow) * qs, A, P) / qs : vec2(1e3);
    float tgc = on * silkBrocade_taper(-mc.x / Lt), tfc = on * silkBrocade_taper(-mc.y / Lt);
    float tgr = on * silkBrocade_taper(-mr.x / Lt), tfr = on * silkBrocade_taper(-mr.y / Lt);
    float N = clamp(floor(s.tieEvery + .5), 2., 32.);
    float tr = mod(i - floor(s.tieStep + .5) * rr, N);
    float isTie = (tr < .5 || tr > N - .5) ? 1. : 0.;
    float crx = silkBrocade_cr(2. * fx);
    float dip = 1. - tDepth * isTie * crx;
    float rv = 1. - .12 * hash11(rr * .4123 + 9.7);
    float profG = silkBrocade_cr(ft) * (1. - dbl * silkBrocade_bump(ft / .45));
    float profF = silkBrocade_cr(ft);
    float side = ft < 0. ? -1. : 1.;
    float hph = (uv.x - (ft - .5 * side) * .5 * rp * tan(psi)) / hp + .37 * side;
    float helix = fract(hph);
    float hel = 1. - hRel * fh * (.5 + .5 * cos(local_TAU * hph)) * (1. - silkBrocade_bump(ft / .45));
    float hG = H * (fr * tgr * profG * rv * dip * hel + (1. - fr) * tgc);
    float dipF = 1. - tDepth * isTie * crx * silkBrocade_cr(ft);
    float hF = H * 1.06 * (fr * max(tfr * profF * rv * dip, .62 * tfc * dipF) + (1. - fr) * tfc);
    float crow = clamp(1.5 * silkBrocade_cr(ft), 0., 1.);
    float crxT = silkBrocade_cr(2. * fx / .7);
    float tieW = isTie * max(tgr, tfr) * crxT * crow;
    float ridge = fr * tieW * .6 * gA;
    float cov = max(tgc, tfc);
    float mAll = min(mc.x, mc.y);
    float hg = fw * max(hw, hweft) * (1. - .85 * cov) + pk * silkBrocade_bump(mAll / (3. * Lt));
    float hT = max(hG, hF) + ridge;
    float h = max(hg, hT);
    float topT = (hT >= hg && tieW > .3) ? 1. : 0.;
    float topG = (topT < .5 && hG >= hF && hG >= hg && hG > 0.) ? 1. : 0.;
    float topF = (topT + topG < .5 && hF >= hg && hF > 0.) ? 1. : 0.;
    float gTop = 1. - topG - topF - topT;
    float flG = gTop * smoothstep(.75, .98, tgr), flF = gTop * (1. - flG) * smoothstep(.75, .98, tfr);
    float gold = mix(tgc * (1. - .5 / N), topG + flG, fr);
    float floss = mix(tfc * (1. - .5 / N), topF + flF, fr);
    float tie = mix(cov * .5 / N, topT, fr);
    float ground = max(1. - gold - floss - tie, 0.);
    float weft = ground * mix(.06, isWeft * gTop, fw);
    float thr = topG + topF > .5 ? (topG > .5 ? profG * dip * hel : profF * dip)
              : (topT > .5 ? crxT * crow : (isWeft > .5 ? silkBrocade_cr(2. * fy) : crx));
    thr = flG + flF > .5 ? .3 * fr + .8 * (1. - fr) : mix(.8, thr, topG + topF + topT > .5 ? fr : fw);
    float topK = topT > .5 ? 4. : (topG + flG > .5 ? 2. : (topF + flF > .5 ? 3. : (isWeft > .5 ? 1. : 0.)));
    float fph = (fx + .5) * 6., fpitch = wp / 6., fid = i + 307., fres = fw;
    if (topK == 3.) { fph = (ft + 1.) * 7.; fpitch = rp / 14.; fid = rr + 911.; fres = fr; }
    else if (topK == 1.) { fph = (fy + .5) * 5.; fpitch = pp / 5.; fid = j + 101.; }
    float fk = floor(fph);
    float fil = .6 * (2. * hash12(vec2(fk * 1.37 + .5, fid * .113)) - 1.) + .4 * cos(local_TAU * fph);
    float famp = fallstep(.35, .8, fp / fpitch) * fres * (topK == 2. ? 0. : 1.);
    fil *= famp;
    Brocade o;
    o.h = h;
    o.motif = gold + floss;
    o.tie = tie;
    o.thread = thr;
    o.tangent = gold + floss > ground + tie ? vec2(float(1), float(0)) : vec2(float(0), float(1));
    o.gold = gold; o.floss = floss; o.weft = weft;
    o.ids = vec2(float(i), float(j)); o.row = rr;
    o.sdf = min(mc.x, mc.y);
    o.region = mc.x < 0. ? 1. : (mc.y < 0. ? 2. : 0.);
    o.fade = fr;
    o.fadeWarp = fw;
    vec2 bnd = silkBrocadeBounds(repeat, loft, s);
    o.lip = bnd.x;
    o.hmax = bnd.y;
    o.helix = helix;
    o.across = ft;
    o.filament = fil;
    o.top = topK;
    o.filamentX = (2. * (fph - fk) - 1.) * famp;
    return o;
}

Brocade silkBrocade(vec2 uv, float repeat, float loft) { return silkBrocade(uv, repeat, loft, silkBrocadeSpec()); }

vec3 silkBrocadeAlbedo(Brocade b, SilkBrocadeSpec s) {
    float vw = .86 + .28 * hash11(b.ids.x * .6181 + 1.37) * b.fadeWarp;
    float vp = .9 + .2 * hash11(b.ids.y * .7713 + 4.1) * b.fadeWarp;
    float vr = .88 + .24 * hash11(b.row * .4123 + 9.7) * b.fade;
    float sh = .55 + .45 * b.thread;
    float warpCov = max(1. - b.gold - b.floss - b.weft - b.tie, 0.);
    vec3 c = (warpCov * s.groundColor * vw + b.tie * s.groundColor * vw * .9 + b.weft * s.weftColor * vp) * (1. + .08 * b.filament)
           + b.gold * s.goldColor * mix(vec3(1), vec3(.8, .62, .4), .35 * smoothstep(.55, .95, b.helix) * b.fade) * vr
           + b.floss * s.flossColor * vr * (1. + .1 * b.filament);
    return c * sh;
}

vec3 specimenAlbedo(vec3 p, vec3 n, vec3 v) {
    Brocade b=silkBrocade(p.xz,.61,.9);
    return silkBrocadeAlbedo(b,silkBrocadeSpec());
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
