shader_type canvas_item;

render_mode unshaded, blend_disabled;

// Source: materials/lib/19_damascus.glsl. See THIRD_PARTY_NOTICES.txt.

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

struct DamascusEtchSpec {
    float layer, nickel, jitter, wave, waveScale;
    float twist, twistVar, bars, barWidth, flatten, alternate, stretch;
    float drawVar, flattenVar, seamVar, forgeScale;
    float ladder, ladderPeriod, raindrop, dropSpacing;
    float etch, contrast, polish, diffuse, soften, decarb, seamWidth, seed;
};

struct DamascusEtch {
    float h; float alloy; float seam; float orientation;
    float layer; float id; float steel; float L; float recess; float slope;
    float weld; float bar; vec3 normal; float grad; float width; float decarb;
};

struct DamascusEtchFinish { vec3 albedo; float metal; float rough; };

const vec3 specimenEye = vec3(0.74, 1.53, 1.35), specimenTarget = vec3(0.0, 0.0, 0.0);

const float specimenRadius = 1.23, specimenFloor = -0.09;

const float specimenGloss = 50.0, specimenSpecular = 0.48;

uniform vec2 uResolution;

struct GalleryState {
    vec4 galleryPixel;
    vec4 fragColor;
};

float specimenBox(vec3 p, vec3 size) {
    vec3 d=abs(p)-size;
    return length(max(d,0.))+min(max(d.x,max(d.y,d.z)),0.);
}

float specimenDistance(vec3 p) {
    float blade=specimenBox(p,vec3(.91,.035,.27))-.023;
    return max(blade,.53*p.z-.35*p.x-.36);
}

DamascusEtchSpec damascusEtchSpec() {
    return DamascusEtchSpec(.012, .45, .22, 1.6, .035,
                            0., 1.1, 1., 1., 1., 1., 1.5,
                            .15, .15, .12, .15,
                            0., .08, 0., .1,
                            .00018, .85, .6, .05, .12, .35, .0012, 0.);
}

float fallstep(float lo, float hi, float x) { return 1. - smoothstep(lo, hi, x); }

float damascusEtch_prim(float x, float a, float b) { return floor(x) * (b - a) + clamp(fract(x) - a, 0., b - a); }

float damascusEtch_box(float x, float a, float b, float W) {
    return (damascusEtch_prim(x + .5 * W, a, b) - damascusEtch_prim(x - .5 * W, a, b)) / W;
}

float hash11(float p) { p = fract(p * .1031); p *= p + 33.33; p *= p + p; return fract(p); }

float damascusEtch_edge(float i, float j, float seed) { return i + j * (hash11(i * .6180339 + seed * 1.37 + .17) - .5); }

float damascusEtch_jitter(float L, float j, float seed, out float slope) {
    slope = 1.;
    if (j <= 0.) return L;
    float i = floor(L);
    if (L < damascusEtch_edge(i, j, seed)) i -= 1.;
    else if (L >= damascusEtch_edge(i + 1., j, seed)) i += 1.;
    float a = damascusEtch_edge(i, j, seed), b = damascusEtch_edge(i + 1., j, seed);
    slope = 1. / max(b - a, 1e-4);
    return i + (L - a) * slope;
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

vec3 damascusEtch_forge(vec3 p, DamascusEtchSpec s) {
    float Ld = max(s.forgeScale, 1e-3), bw = max(s.barWidth, 1e-4);
    float x = p.x + s.drawVar * Ld * (2. * vnoise(vec2(p.x / Ld + s.seed * 1.7, 2.3)) - 1.);
    float y = p.y * (1. + s.flattenVar * (2. * vnoise(vec2(p.x / Ld * .8 + 3.1, p.z / Ld * .5 + s.seed)) - 1.));
    float z = p.z + s.seamVar * bw * (2. * vnoise(vec2(p.x / Ld * .7 + 7.7, p.z / bw * 1.1 + s.seed)) - 1.);
    return vec3(float(x), float(y), float(z));
}

mat2 rot2(float a) { float c = cos(a), s = sin(a); return mat2(vec2(c, s), vec2(-s, c)); }

float sat(float x) { return clamp(x, 0., 1.); }

float damascusEtch_push(vec3 p, DamascusEtchSpec s) {
    float g = 0.;
    if (s.ladder > 0.) {
        float c = .5 + .5 * cos(local_TAU * p.x / max(s.ladderPeriod, 1e-4));
        g += s.ladder * c * c * c;
    }
    if (s.raindrop > 0.) {
        float S = max(s.dropSpacing, 1e-4);
        vec2 cell = vec2(S, S * 1.7320508);
        vec2 a = mod(p.xz, cell) - .5 * cell;
        vec2 b = mod(p.xz + .5 * cell, cell) - .5 * cell;
        float d = min(length(a), length(b));
        float r = fallstep(0., .42 * S, d);
        g += s.raindrop * r * r;
    }
    return min(g, .9);
}

float damascusEtch_stack(vec3 p0, float k, float nb, DamascusEtchSpec s, out float theta) {
    vec3 p = damascusEtch_forge(p0, s);
    float lay = max(s.layer, 1e-5), f = clamp(s.flatten, .2, 1.);
    float zc = (k - .5 * (nb - 1.)) * s.barWidth;
    float y = p.y * (1. - damascusEtch_push(p, s));
    vec2 c = vec2(y / f, (p.z - zc) * f);
    float sg = (s.alternate > .5 && mod(k, 2.) > .5) ? -1. : 1.;
    float tw = sat(s.twist);
    float phase = local_TAU * hash11(k * 3.7 + s.seed * 1.3 + .4) * tw;
    float u = p.x * s.twist;
    float uneven = s.twistVar * tw * ((2. * vnoise(vec2(u * .8 + k * 5.3, 3.3 + s.seed)) - 1.)
                                     + .4 * (2. * vnoise(vec2(u * 1.9 + k * 2.9, 8.1 + s.seed)) - 1.));
    theta = sg * (local_TAU * u + phase + uneven);
    vec2 r = rot2(-theta) * c;
    vec2 pl = vec2(p.x / max(s.stretch, 1.), r.y) / max(s.waveScale, 1e-4) + s.seed * 7.31 + k * 11.3;
    float wv = (2. * vnoise(pl) - 1.) + .45 * (2. * vnoise(pl * 2.3 + 5.1) - 1.);
    float L = (r.x + s.wave * lay * wv / 1.45) / lay + floor(hash11(k * 1.91 + s.seed + .7) * 9.) + .5 * s.nickel;
    return L;
}

DamascusEtch damascusEtchVolume(vec3 p, vec3 n, vec3 v, float footprint, DamascusEtchSpec s) {
    float nb = max(floor(s.bars + .5), 1.), bw = max(s.barWidth, 1e-4);
    float zs = damascusEtch_forge(p, s).z;
    float b = zs / bw + .5 * nb;
    float k = clamp(floor(b), 0., nb - 1.);
    float j = floor(b + .5);
    float ds = (j >= 1. && j <= nb - 1.) ? abs(b - j) * bw : 1e3;
    float theta, tq, js;
    float L0 = damascusEtch_stack(p, k, nb, s, theta);
    float L = damascusEtch_jitter(L0, clamp(s.jitter, 0., .8), s.seed + k * 2.71, js);
    float e = max(.2 * max(s.layer, 1e-5) * clamp(s.flatten, .2, 1.), 1e-5);
    vec3 g = vec3(damascusEtch_stack(p + vec3(e, 0, 0), k, nb, s, tq),
                  damascusEtch_stack(p + vec3(0, e, 0), k, nb, s, tq),
                  damascusEtch_stack(p + vec3(0, 0, e), k, nb, s, tq)) - L0;
    g *= js / e;
    float gl = length(g);
    float w2 = dot(g, g);
    if (dot(n, n) > .25) {
        vec3 nn = normalize(n);
        vec3 gt = g - nn * dot(g, nn);
        w2 = dot(gt, gt);
        vec3 vp = v - nn * dot(v, nn);
        float lv = length(vp);
        if (lv > 1e-4) {
            float ndv = clamp(dot(nn, v), .12, 1.);
            float a = dot(gt, vp / lv);
            w2 += a * a * (1. / (ndv * ndv) - 1.);
        }
    }
    float w = max(footprint, 0.) * sqrt(w2);
    float dif = max(s.diffuse, .005);
    float W = sqrt(w * w + dif * dif);
    float nk = clamp(s.nickel, .05, .95);
    float alloy = damascusEtch_box(L, 0., nk, W);
    float lw = min(.07, .5 * (1. - nk));
    float line = damascusEtch_box(L, nk, nk + lw, W) + damascusEtch_box(L, 1. - lw, 1., W);
    line = clamp(line, 0., 1.);
    float ph = fract(L);
    float steel = ph < nk ? 1. : 0.;
    float sd = ph < nk ? min(ph, nk - ph) : -min(ph - nk, 1. - ph);
    float sw = max(s.seamWidth, 0.);
    float fp = max(footprint, 1e-6);
    float weld = sw > 0. ? fallstep(.5 * sw - .5 * fp, .5 * sw + .5 * fp + 1e-6, ds) * min(1., sw / fp) : 0.;
    float blend = sw > 0. ? smoothstep(0., 2. * sw, ds) : 1.;
    float sf = max(s.soften, 0.);
    float Wr = sqrt(W * W + sf * sf);
    float alloyR = damascusEtch_box(L, 0., nk, Wr);
    float lineR = clamp(damascusEtch_box(L, nk, nk + lw, Wr) + damascusEtch_box(L, 1. - lw, 1., Wr), 0., 1.);
    float dec = s.decarb * line;
    float hRel = max(alloyR, .6 * s.decarb * lineR);
    hRel = mix(.5, hRel, blend);
    float et = max(s.etch, 0.);
    float h = et * hRel;
    DamascusEtch r;
    r.h = h; r.alloy = alloy; r.seam = line; r.orientation = theta;
    r.layer = sd; r.id = floor(L) * 2. + (1. - steel); r.steel = steel; r.L = L;
    r.recess = et - h;
    r.slope = et * (gl / Wr + (ds < 2. * sw ? .75 / max(sw, 1e-6) : 0.));
    r.weld = weld; r.bar = k;
    r.normal = gl > 1e-6 ? g / gl : vec3(0, 1, 0);
    r.grad = gl; r.width = W; r.decarb = dec;
    return r;
}

DamascusEtchFinish damascusEtchFinish(DamascusEtch e, DamascusEtchSpec s) {
    float c = sat(s.contrast) * sat(s.etch / .00015);
    vec3 bright = vec3(.76, .765, .75);
    vec3 oxide = vec3(.145, .125, .1);
    vec3 dark = mix(bright * vec3(1.015, 1., .985), oxide, c);
    dark = mix(dark, vec3(.45, .44, .42), sat(e.decarb) * c);
    float a = e.alloy;
    DamascusEtchFinish f;
    f.albedo = mix(dark, bright, a);
    f.albedo = mix(f.albedo, vec3(.1, .09, .08), .4 * e.weld * c);
    f.metal = mix(mix(1., .15, c), 1., a);
    f.rough = mix(mix(.32, .7, c), mix(.34, .24, sat(s.polish)), a);
    return f;
}

vec3 specimenAlbedo(vec3 p,vec3 n,vec3 v) {
    DamascusEtchSpec spec=damascusEtchSpec();
    DamascusEtch steel=damascusEtchVolume(p.xzy,n.xzy,v.xzy,.0017,spec);
    return damascusEtchFinish(steel,spec).albedo;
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
