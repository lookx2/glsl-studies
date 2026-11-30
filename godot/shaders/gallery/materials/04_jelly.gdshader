shader_type canvas_item;

render_mode unshaded, blend_disabled;

// Source: materials/lib/04_jelly.glsl. See THIRD_PARTY_NOTICES.txt.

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

struct GelatinSpec {
    float shoulder, tierSplit, taper, crown, dimple;
    float fluteDepth, fluteFillet;
    float lean, wobble;
    float baseFillet, filmReach, filmThick;
    float ior;
    vec3 absorb;
    float scatter, phaseG;
};

struct Gelatin { float d; float flute; float depthHint; float strain; vec3 rest; float height; float tier; float crease; float film; float lip; };

struct GelatinPath { float len; float len1; vec3 exitP; vec3 exitN; vec3 dir; float weight; float bounces; };

struct GelatinRay { vec3 exitDir; vec3 T; float hit; float len; };

const vec3 specimenEye = vec3(1.55, 1.35, 1.92), specimenTarget = vec3(0.0, 0.42, 0.0);

const float specimenRadius = 1.26, specimenFloor = -0.04;

const float specimenGloss = 65.0, specimenSpecular = 0.64;

uniform vec2 uResolution;

struct GalleryState {
    vec4 galleryPixel;
    vec4 fragColor;
};

GelatinSpec gelatinSpec() {
    return GelatinSpec(.2, .55, .08, .16, .022,
                       .1, .22,
                       0., 0.,
                       .025, .04, .005,
                       1.34, vec3(.25, 4.5, 7.), 1.2, .55);
}

float smin(float a, float b, float k) { float h = max(k - abs(a - b), 0.) / k; return min(a, b) - h * h * k * .25; }

float sdCylinder(vec3 p, float r, float h) { vec2 d = vec2(length(p.xz) - r, abs(p.y) - h); return min(max(d.x, d.y), 0.) + length(max(d, 0.)); }

float smax(float a, float b, float k) { return -smin(-a, -b, k); }

float gelatin_dot2(vec2 v) { return dot(v, v); }

float gelatin_cone(vec2 q, float y0, float y1, float r0, float r1) {
    float h = .5 * max(y1 - y0, 1e-4);
    q.y -= .5 * (y0 + y1);
    vec2 k1 = vec2(r1, h), k2 = vec2(r1 - r0, 2. * h);
    vec2 ca = vec2(q.x - min(q.x, q.y < 0. ? r0 : r1), abs(q.y) - h);
    vec2 cb = q - k1 + k2 * clamp(dot(k1 - q, k2) / gelatin_dot2(k2), 0., 1.);
    float s = (cb.x < 0. && ca.y < 0.) ? -1. : 1.;
    return s * sqrt(min(gelatin_dot2(ca), gelatin_dot2(cb)));
}

float gelatin_roundCone(vec2 q, float y0, float y1, float r0, float r1, float rr) {
    rr = clamp(rr, 0., .45 * min(y1 - y0, min(r0, r1)));
    return gelatin_cone(q, y0 + rr, y1 - rr, max(r0 - rr, 0.), max(r1 - rr, 0.)) - rr;
}

float gelatin_profile(vec2 q, vec3 shape, GelatinSpec s, out float tier) {
    float R = max(shape.x, 1e-3), H = max(shape.y, 1e-3);
    float rr = clamp(shape.z, 0., .25 * min(R, H));
    float taper = clamp(s.taper, 0., .4);
    float y1 = H * clamp(s.tierSplit, .2, .9);
    float y2 = max(H * (1. - clamp(s.crown, 0., .3)), y1 + .05 * H);
    float hc = max(H - y2, .002 * H);
    float R1 = R * (1. - taper);
    float R2 = R1 * (1. - clamp(s.shoulder, 0., .45));
    float R3 = R2 * (1. - taper * (y2 - y1) / y1);
    float dA = gelatin_roundCone(q, 0., y1, R, R1, rr);
    float yb = y1 - 2. * rr - .01 * H, yt = H + .05 * H;
    float slope = (R2 - R3) / max(y2 - y1, 1e-4);
    float rb = R2 + slope * (y1 - yb), rt = max(R2 - slope * (yt - y1), .02 * R);
    float rho = (R3 * R3 + hc * hc) / (2. * hc);
    float dome = length(q - vec2(0., H - rho)) - rho;
    float dB = smax(gelatin_cone(q, yb, yt, rb, rt), dome, max(rr, 1e-4));
    float d = smin(dA, dB, max(1.3 * rr, 1e-4));
    float dim = clamp(s.dimple, 0., .06);
    if (dim > 0.) {
        float rd = max(.32 * R3, .01);
        d = smax(d, -(length(q - vec2(0., H + rd - dim)) - rd), max(.6 * rr, 1e-4));
    }
    tier = smoothstep(y1 - rr, y1 + rr + 1e-4, q.y);
    return d;
}

vec2 gelatin_slump(float slump) {
    float c = 1. - .5 * clamp(slump, 0., .3);
    return vec2(c, (1. / c - 1.) / 1.17);
}

float gelatin_bulge(float t) { return (1. - t) * (1. - t) * (1. + 6. * t) / 1.42; }

float gelatin_lipschitz(vec3 shape, float flutes, float slump, GelatinSpec s) {
    float R = max(shape.x, 1e-3), H = max(shape.y, 1e-3);
    vec2 cb = gelatin_slump(slump);
    float N = max(floor(flutes + .5), 0.);
    float a = clamp(s.fluteDepth, 0., .2), e = max(s.fluteFillet, 0.);
    float g = 1. / (1. - a);
    float gt = a * g * g * .5 * N / (sqrt(1. + e) * (sqrt(1. + e * e) - e));
    float sl = clamp(1.5 * clamp(slump, 0., .3), 0., 1.);
    float gy = (R + max(s.filmReach, 0.)) * g * g * a * sl * 2. * (.7 + 1.2) / H;
    float v2 = g * g + gt * gt + gy * gy;
    float T = v2 + 1., D = v2 - gy * gy;
    float Lw = sqrt(.5 * (T + sqrt(max(T * T - 4. * D, 0.))));
    float b = ((R + max(s.filmReach, 0.)) * 2.9 * cb.y + 2. * abs(s.lean) + local_PI * abs(s.wobble)) / (cb.x * H);
    float ic = 1. / cb.x;
    float T2 = 1. + b * b + ic * ic;
    float Lf = sqrt(.5 * (T2 + sqrt(max(T2 * T2 - 4. * ic * ic, 0.))));
    return Lw * Lf;
}

Gelatin gelatin_eval(vec3 p, vec3 shape, float flutes, float slump, GelatinSpec s, float cull) {
    float R = max(shape.x, 1e-3), H = max(shape.y, 1e-3);
    float sl = clamp(slump, 0., .3);
    vec2 cb = gelatin_slump(sl);
    float c = cb.x, beta = cb.y;
    float fr = max(s.filmReach, 0.), ft = max(s.filmThick, 0.);
    float L = gelatin_lipschitz(shape, flutes, sl, s);
    Gelatin g;
    g.flute = 1.; g.depthHint = 0.; g.strain = 0.; g.rest = p; g.height = 0.; g.tier = 0.;
    g.crease = 0.; g.film = 0.; g.lip = L;
    float Rb = (R + fr) * (1. + beta) + abs(s.lean) + abs(s.wobble) + .02;
    float dBound = sdCylinder(p - vec3(0., .5 * H, 0.), Rb, .5 * H + .02);
    if (dBound > cull) { g.d = dBound; return g; }
    float tw = clamp(p.y / (c * H), 0., 1.);
    vec3 q = p;
    q.x -= s.lean * tw * tw + s.wobble * sin(local_PI * tw);
    q.y = p.y / c;
    float tr = clamp(q.y / H, 0., 1.);
    float w = (1. - tr) * (1. - tr);
    q.xz /= 1. + beta * gelatin_bulge(tr);
    float N = max(floor(flutes + .5), 0.);
    float r = length(q.xz);
    vec2 dir = r > 1e-7 ? q.xz / r : vec2(1., 0.);
    float th = atan(dir.y, dir.x);
    float soft = min(1.5 * sl, 1.) * w;
    float a = clamp(s.fluteDepth, 0., .2) * (1. - .7 * soft);
    float e = max(s.fluteFillet, 0.) + 1.2 * soft;
    float c2 = .5 + .5 * cos(N * th);
    float lobe = (sqrt(c2 + e * e) - e) / (sqrt(1. + e * e) - e);
    float rp = r / (1. - a * (1. - lobe));
    vec2 q2 = vec2(rp, q.y);
    float tier;
    float body = gelatin_profile(q2, shape, s, tier);
    float film = max(q.y - ft, rp - R);
    if (fr > 1e-4) {
        float x = clamp((rp - R) / fr, 0., 1.), k = 2. * ft / fr;
        film = max((q.y - ft * (1. - x * x)) / sqrt(1. + k * k), rp - (R + fr));
    }
    float d = smin(body, film, max(s.baseFillet, 1e-4));
    d = max(d, -q.y);
    g.d = d / L;
    g.flute = lobe;
    g.depthHint = sqrt(max(1. - (rp / R) * (rp / R), 0.));
    g.strain = 2. * (1. - c) * (1. - tr);
    g.rest = q;
    g.height = tr;
    g.tier = tier;
    float cr = 1. - lobe;
    g.crease = cr * cr * cr * cr;
    g.film = (1. - smoothstep(ft, ft + .01, q.y)) * smoothstep(R - .03, R + .005, rp);
    return g;
}

float gelatinDist(vec3 p, vec3 shape, float flutes, float slump, GelatinSpec s) {
    return gelatin_eval(p, shape, flutes, slump, s, 1e9).d;
}

float specimenDistance(vec3 p) { return gelatinDist(p,vec3(.8,.88,.055),12.,.14,gelatinSpec()); }

Gelatin gelatinMould(vec3 p, vec3 shape, float flutes, float slump, GelatinSpec s) {
    return gelatin_eval(p, shape, flutes, slump, s, .05);
}

Gelatin gelatinMould(vec3 p, vec3 shape, float flutes, float slump) {
    return gelatin_eval(p, shape, flutes, slump, gelatinSpec(), .05);
}

vec3 specimenAlbedo(vec3 p,vec3 n,vec3 v) {
    Gelatin g=gelatinMould(p,vec3(.8,.88,.055),12.,.14);
    float path=.28+1.2*max(0.,1.-length(p.xz)/.85);
    return vec3(.76,.063,.019)*exp(-vec3(.32,2.7,3.1)*path)+vec3(.085,.012,.008)*g.flute;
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
