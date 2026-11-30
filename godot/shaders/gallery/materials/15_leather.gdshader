shader_type canvas_item;

render_mode unshaded, blend_disabled;

// Source: materials/lib/15_leather.glsl. See THIRD_PARTY_NOTICES.txt.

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

struct LeatherSpec {
    vec2 direction;
    float flow, grain, valley, jitter, dome, zone, zoneScale, looseScale;
    float follicle, density, groupSize, poreSize, slant;
    float wrinkle, wrinkleSpacing, fat;
    float footprint, seed;
};

struct LeatherToolSpec {
    float depth, bevelWidth, stampDepth, shoulder, pillow, compress, burnish, squeeze, cutDepth, cutWidth, creaseWidth;
    float texture, texSlope, margin;
    float matte, matteSize, matteWidth, roll, rollWidth;
};

struct LeatherTool {
    float hB, hP;
    float cB, cP;
    float side;
    vec2 warp;
    float burnishGain;
    float flatten;
    float stampIn;
    float lipT;
    float warpL;
    float margin;
    float matteD;
    float matteSize;
};

struct LeatherGrain {
    float h, follicle, press, grain;
    float cellId, wrinkle, valley, burnish, zone;
    vec2 tangent, bitangent;
    float lodRough, toolH, hAlt, side, stampIn;
    float lip, margin;
};

const float leather_kPebble = .022, leather_kPit = .02, leather_kWrinkle = .08, leather_kFat = .09;

const float leather_kWarp = .14, leather_kWarpJ = .39, leather_kFine = .15, leather_kFineF = 2.1;

const vec3 specimenEye = vec3(0.88, 1.19, 1.45), specimenTarget = vec3(0.0, 0.0, 0.0);

const float specimenRadius = 1.14, specimenFloor = -0.15;

const float specimenGloss = 35.0, specimenSpecular = 0.17;

uniform vec2 uResolution;

struct GalleryState {
    vec4 galleryPixel;
    vec4 fragColor;
};

float specimenBox(vec3 p, vec3 size) {
    vec3 d=abs(p)-size;
    return length(max(d,0.))+min(max(d.x,max(d.y,d.z)),0.);
}

float specimenDistance(vec3 p) { return specimenBox(p,vec3(.83,.095,.53))-.045; }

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

vec3 noisePlaneSample(vec4 corners, vec2 weight, vec2 slope) {
    vec2 rows = mix(corners.xz, corners.yw, weight.x);
    float value = mix(rows.x, rows.y, weight.y);
    vec2 rowDifferences = corners.yw - corners.xz;
    float dx = mix(rowDifferences.x, rowDifferences.y, weight.y) * slope.x;
    return vec3(value, dx, (rows.y - rows.x) * slope.y);
}

vec3 noised(vec2 p) {
    vec2 base = floor(p);
    vec2 t = p - base;
    vec2 weight = t * t * t * (10. + t * (6. * t - 15.));
    vec2 bell = t * (1. - t);
    vec4 samples = vec4(hash12(base), hash12(base + vec2(float(1), float(0))),
                        hash12(base + vec2(float(0), float(1))), hash12(base + vec2(float(1), float(1))));
    return noisePlaneSample(samples, weight, 30. * bell * bell);
}

vec4 noised(vec3 p) {
    vec3 base = floor(p);
    vec3 t = p - base;
    vec3 weight = t * t * t * (10. + t * (6. * t - 15.));
    vec3 bell = t * (1. - t);
    vec3 slope = 30. * bell * bell;
    vec4 bottom = vec4(hash13(base), hash13(base + vec3(1, 0, 0)),
                       hash13(base + vec3(0, 1, 0)), hash13(base + vec3(1, 1, 0)));
    vec4 top = vec4(hash13(base + vec3(0, 0, 1)), hash13(base + vec3(1, 0, 1)),
                    hash13(base + vec3(0, 1, 1)), hash13(base + vec3(1, 1, 1)));
    vec3 lower = noisePlaneSample(bottom, weight.xy, slope.xy);
    vec3 upper = noisePlaneSample(top, weight.xy, slope.xy);
    return vec4(mix(lower, upper, weight.z), (upper.x - lower.x) * slope.z);
}

LeatherSpec leatherSpec() {
    return LeatherSpec(vec2(float(1), float(0)),
                       .35, 1., .3, .8, .5, .3, 45., 1.7,
                       1., .65, 2., .12, .7,
                       .7, 16., 0.,
                       0., 0.);
}

LeatherTool leatherToolNone() {
    return LeatherTool(0., 0., 0., 0., 1e3, vec2(0), 0., 0., 0., 0., 1., 1e3, 0., .012);
}

vec2 hash22(vec2 p) { vec3 q = fract(vec3(p.xyx) * vec3(.1031, .1030, .0973)); q += dot(q, q.yzx + 33.33); return fract((q.xx + q.yz) * q.zy); }

vec3 leather_cells(vec2 x, float jit, float seed) {
    vec2 n = floor(x), f = fract(x), best = vec2(0);
    float f1 = 8., f2 = 8.;
    for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
        vec2 g = vec2(float(i), float(j));
        vec2 r = g + .5 + jit * (hash22(n + g + seed) - .5) - f;
        float d = dot(r, r);
        if (d < f1) { f2 = f1; f1 = d; best = g; } else if (d < f2) f2 = d;
    }
    f1 = sqrt(f1); f2 = sqrt(f2);
    return vec3(f2 - f1, f1, hash12(n + best + seed + 17.3));
}

float leather_grainCells(vec2 x, float jit, float vw, float dome, float pullE, float seed, out float interior, out float id) {
    vec2 xw = x + leather_kWarp * (vec2(vnoise(x * 1.3 + seed), vnoise(x * 1.3 + seed + 19.1)) - .5);
    vec3 c = leather_cells(xw, jit, seed);
    c.x = min(c.x, pullE);
    vec3 c2 = leather_cells(xw * leather_kFineF + 7.7, jit, seed + 5.);
    float s = smoothstep(0., vw, c.x), s2 = smoothstep(0., .8 * vw, c2.x);
    float m = .3 + .7 * smoothstep(.2, .8, vnoise(xw * 1.7 + seed + 3.3));
    float v = 1. - m * (1. - s);
    interior = v * (1. - .5 * (1. - s2));
    id = c.z;
    return (v + s * (.25 * (c.z - .5) + dome * .4 * (1. - min(c.y, 1.)))) * (1. - leather_kFine * (1. - s2));
}

float hash11(float p) { p = fract(p * .1031); p *= p + 33.33; p *= p + p; return fract(p); }

float leather_bump(float x) { float s = 1. - min(x * x, 1.); return s * s; }

vec2 leather_creases(float a, float b, float spacing, float width, float wander, float keep, float seed) {
    float w = a / spacing + wander * (vnoise(vec2(b / (spacing * 2.5), seed)) - .5);
    float k = floor(w + .5), f = w - k;
    float s = abs(f) * spacing / width;
    float line = step(1. - keep, hash11(k * 1.37 + seed))
               * smoothstep(.3, .7, vnoise(vec2(b / (spacing * 1.7), k * 7.31 + seed)));
    float prof = leather_bump(s) * line;
    return vec2(prof, prof);
}

vec3 hash32(vec2 p) { vec3 q = fract(vec3(p.xyx) * vec3(.1031, .1030, .0973)); q += dot(q, q.yxz + 33.33); return fract((q.xxy + q.yzz) * q.zyx); }

vec3 leather_follicles(vec2 y, float rp, float density, float groupSize, float slant, float seed) {
    float pit = 0., mask = 0., rim = 8.;
    if (density <= 0.) return vec3(0., 0., rim);
    float el = 1. + .5 * slant;
    float sp = clamp(2.4 * rp, 0., (.4 - 1.2 * rp * el) / 1.21);
    float ext = 1.21 * sp + 1.2 * rp * el;
    vec2 c0 = floor(y - .5);
    vec2 bd = min(y - c0, c0 + 2. - y);
    float guard = max(min(bd.x, bd.y) - ext, 0.);
    for (int k = 0; k < 4; k++) {
        vec2 cell = c0 + vec2(float(k % 2), float(k / 2));
        vec3 h = hash32(cell + seed * 1.71 + 3.1);
        if (h.z >= density) continue;
        float gw = min((density - h.z) / .06, 1.);
        vec2 h2 = hash22(cell + seed + 41.7);
        float n = clamp(floor(groupSize + (h2.x - .5) * 1.8 + .5), 1., 3.);
        vec2 ctr = cell + h.xy;
        float ang = (h2.y - .5) * .6;
        vec2 ax = vec2(cos(ang), sin(ang)), ay = vec2(-ax.y, ax.x);
        bool row = fract(h.z * 13.7) < .55;
        for (int i = 0; i < 3; i++) {
            if (float(i) >= n) break;
            float fi = float(i) - .5 * (n - 1.);
            vec3 hp = hash32(cell * 1.31 + float(i) * 7.13 + seed);
            float a3 = float(i) * 2.0944 + 1.5708 * (n - 2.);
            vec2 o = row ? ay * fi * sp
                         : (n > 2.5 ? (ax * cos(a3) + ay * sin(a3)) * .75 * sp : ay * fi * .9 * sp + ax * fi * .5 * sp);
            o += (hp.xy - .5) * .3 * sp;
            float rpi = rp * (.75 + .45 * hp.z);
            vec2 v = y - ctr - o;
            float r = length(vec2(v.x / el, v.y)) / max(rpi, 1e-6);
            rim = min(rim, max(r - 1., 0.) * rpi + (1. - gw) * .2);
            if (r < 1.) {
                float w = leather_bump(r);
                float sa = clamp(v.x / (rpi * el), -1., 1.);
                pit = max(pit, gw * w * (1. - .6 * slant * sa) * rpi / rp);
                mask = max(mask, gw * w);
            }
        }
    }
    return vec3(pit, mask, min(rim, guard));
}

float leather_stipple(vec2 x) {
    vec2 n = floor(x);
    float v = 0.;
    for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
        vec2 cell = n + vec2(float(i), float(j));
        vec3 h = hash32(cell + 71.3);
        vec2 c = cell + .5 + .9 * (h.xy - .5);
        v += (.6 + .4 * h.z) * leather_bump(length(x - c) / .35);
    }
    return min(v, 2.);
}

float leather_slope(float stretch, LeatherSpec s, float wG, float wF, float wW) {
    float vw = clamp(s.valley, .08, .4);
    float ag = leather_kPebble * max(s.grain, 0.), loose = 1. + .2 * step(1e-4, s.zone);
    float rp = clamp(s.poreSize, .04, .14);
    float an = 1. / min(max(stretch, .5), 1.), de = max(2., 1.2 * max(stretch, .5));
    float dm = clamp(s.dome, 0., 1.), top = 1.125 + .4 * dm;
    float Lg = ag * loose * an * (1. + leather_kWarpJ)
             * (top * 1.5 / vw * de + top * leather_kFine * 1.5 / (.8 * vw) * 2. * leather_kFineF + .4 * dm + 4.5);
    float sl = clamp(s.slant, 0., 1.);
    float Lf = leather_kPit * max(s.follicle, 0.) * (1.54 * (1. + .6 * sl) + .6 * sl / (1. + .5 * sl)) / rp;
    float Lw = leather_kWrinkle * max(s.wrinkle, 0.) * 1.3 / 1.2 + leather_kFat * max(s.fat, 0.) * 1.3 / 3.;
    return (Lg * wG + Lf * wF + Lw * wW) * (1. + .23 * clamp(s.flow, 0., 1.));
}

LeatherGrain leatherGrain(vec2 p, float grainSize, float stretch, LeatherSpec s, LeatherTool t) {
    LeatherGrain g;
    float gs = max(grainSize, 1e-5);
    float st = max(stretch, .5);
    float seed = s.seed * 13.17;
    vec2 T0 = dot(s.direction, s.direction) > 1e-12 ? normalize(s.direction) : vec2(float(1), float(0));
    vec2 N0 = vec2(-T0.y, T0.x);
    vec2 pw = p + t.warp;
    vec2 q0 = vec2(dot(pw, T0), dot(pw, N0)) / gs;
    float fl = clamp(s.flow, 0., 1.), Lf = 60.;
    vec3 nz = noised(q0 / Lf + seed * .37);
    vec2 a = fl * .12 * nz.yz;
    vec2 q = q0 + vec2(0., fl * .12 * Lf * (nz.x - .5));
    vec2 t0 = normalize(vec2(1. + a.y, -a.x));
    g.tangent = t0.x * T0 + t0.y * N0;
    g.bitangent = vec2(-g.tangent.y, g.tangent.x);
    float fp = max(s.footprint, 0.);
    float pxCell = fp > 0. ? gs / fp : 1e6;
    float rp = clamp(s.poreSize, .04, .14);
    float wG = smoothstep(2., 5., pxCell);
    float wF = smoothstep(2., 4.5, 2. * rp * pxCell);
    float wW = smoothstep(1.5, 4., 1.2 * pxCell);
    float zA = clamp(s.zone, 0., 1.);
    float zn = vnoise(q / max(s.zoneScale, 1.) + seed + 5.3);
    float thr = 1. - zA;
    float zm = zA <= 0. ? 0. : (zA >= 1. ? 1. : smoothstep(thr - .06, thr + .06, mix(.12, .88, zn)));
    g.zone = zm;
    float fol = max(s.follicle, 0.);
    vec3 fo = vec3(0., 0., 8.);
    if (fol > 0. && wF > 0.)
        fo = leather_follicles(q, rp, clamp(s.density, 0., 1.) * (1. - .35 * zm), clamp(s.groupSize, 1., 3.), clamp(s.slant, 0., 1.), seed);
    float vw = clamp(s.valley, .08, .4), jit = clamp(s.jitter, 0., .85), dome = clamp(s.dome, 0., 1.);
    vec2 x = q / vec2(st, 1.);
    float peb = 0., interior = 0., cid = 0.;
    float pin = 0.;
    float ag = leather_kPebble * max(s.grain, 0.);
    float pull = (1. - wF) * 2. * vw;
    if (zm < 1. && wG > 0. && ag > 0.) {
        float idc;
        float pb = leather_grainCells(x, jit, vw, dome, fo.z * 1.2 + pull, seed, pin, idc);
        peb = (1. - zm) * pb; interior = (1. - zm) * pin; cid = idc;
    }
    if (zm > 0. && wG > 0. && ag > 0.) {
        float ls = clamp(s.looseScale, 1., 2.5), idc;
        float pb = leather_grainCells(x / ls + 37.1, jit, vw * 1.1, dome, (fo.z * 1.2 + pull) / ls, seed + 11., pin, idc);
        peb += zm * 1.2 * pb; interior += zm * pin; if (zm > .5) cid = idc;
    }
    float spc = clamp(s.wrinkleSpacing, 6., 60.);
    vec2 wr = leather_creases(q.x, q.y, spc, 1.2, 1.4, .55, seed + 2.);
    vec2 fw = leather_creases(q.x + 7.3 * spc, q.y, spc * 3.2, 3., 2.6, .6, seed + 9.);
    float wrH = leather_kWrinkle * max(s.wrinkle, 0.) * wr.x + leather_kFat * max(s.fat, 0.) * fw.x;
    g.wrinkle = wW * max(wr.y * step(1e-6, s.wrinkle), fw.y * step(1e-6, s.fat));
    float grainH = ag * wG * peb;
    float pitH = leather_kPit * fol * wF * fo.x;
    float lodR = .35 * (1. - wG) * min(s.grain, 1.5) * .5 + .25 * (1. - wF) * min(fol, 1.5) * clamp(s.density, 0., 1.) * .5;
    float folMean = clamp(s.density, 0., 1.) * clamp(s.groupSize, 1., 3.) * local_PI * rp * rp * (1. + .5 * clamp(s.slant, 0., 1.)) / 3.;
    float cmpB = clamp(t.cB, 0., 1.), cmpP = clamp(t.cP, 0., 1.);
    float flB = 1. - t.flatten * cmpB, flP = 1. - t.flatten * cmpP;
    float matH = t.matteD > 0. ? t.matteD * leather_stipple(p / t.matteSize) : 0.;
    float hB = -matH + gs * (grainH * flB - pitH * (1. - .8 * t.flatten * cmpB) - wrH * wW * (1. - .5 * t.flatten * cmpB)) + t.hB;
    float hP = gs * (grainH * flP - pitH * (1. - .8 * t.flatten * cmpP) - wrH * wW * (1. - .5 * t.flatten * cmpP)) + t.hP;
    bool bev = t.side >= 0.;
    float cmp = bev ? cmpB : cmpP;
    g.h = bev ? hB : hP;
    g.hAlt = bev ? hP : hB;
    g.toolH = bev ? t.hB : t.hP;
    g.side = t.side;
    g.press = cmp;
    g.burnish = clamp(cmp * t.burnishGain, 0., 1.);
    g.follicle = mix(folMean, fo.y, wF) * (1. - .8 * t.flatten * cmp) * step(1e-6, fol);
    g.grain = mix(1. - .3 * step(1e-6, ag), interior, wG * step(1e-6, ag));
    g.valley = (1. - g.grain) * (1. - t.flatten * cmp);
    g.cellId = cid;
    g.lodRough = lodR * (1. - t.flatten * cmp);
    g.stampIn = t.stampIn;
    float L = leather_slope(st, s, wG, wF, wW) * t.warpL + t.lipT;
    g.lip = sqrt(1. + L * L);
    g.margin = t.margin;
    return g;
}

LeatherGrain leatherGrain(vec2 p, float grainSize, float stretch, LeatherSpec s) {
    return leatherGrain(p, grainSize, stretch, s, leatherToolNone());
}

LeatherGrain leatherGrain(vec2 p, float grainSize, float stretch) {
    return leatherGrain(p, grainSize, stretch, leatherSpec(), leatherToolNone());
}

vec3 specimenAlbedo(vec3 p,vec3 n,vec3 v) {
    LeatherGrain hide=leatherGrain(p.xz,.036,.22);
    float groove=1.-smoothstep(.003,.011,abs(max(abs(p.x)-.72,abs(p.z)-.42)));
    return vec3(.38,.157,.073)*(.72+.5*hide.grain-.38*groove);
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
