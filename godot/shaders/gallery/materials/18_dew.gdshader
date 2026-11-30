shader_type canvas_item;

render_mode unshaded, blend_disabled;

// Source: materials/lib/18_dew.glsl. See THIRD_PARTY_NOTICES.txt.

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

const float DEW_N_WATER = 1.333;

struct DewSpec {
    vec3 origin, normal, tangent;
    float capLength, hysteresis, sag, sink, seed;
};

struct DewCap { float d; float rim; float height; };

struct DewDrop {
    float d, rim, height;
    float id;
    vec3 local;
    float contact;
    vec3 n, t, b;
    float theta, contactR, rho, capH, flatness;
};

struct DewShape {
    vec3 o, n, t, b;
    float theta, a, rho, c, h, zc, hyst, sag, sink, lip;
    vec4 ph;
};

struct DewOptics {
    vec3 foot;
    vec3 exitPos;
    vec3 dir;
    float throughput;
    float onLeaf;
    float bounces;
    float path;
    float entryF;
};

struct DewScatterSpec {
    float cell, rMin, rMax, sizeSkew, density, veinBias, theta, thetaVar, roll;
    float capLength, hysteresis, sag, gap, margin, seed;
};

struct DewCell { vec2 id; vec2 centre; float wall; };

struct DewSeed { vec2 c; vec2 jit; float a, theta, rh, rnd, id, keep, h, foot0; };

const vec3 specimenEye = vec3(0.56, 1.47, 1.43), specimenTarget = vec3(0.0, 0.0, 0.0);

const float specimenRadius = 1.12, specimenFloor = -0.11;

const float specimenGloss = 88.0, specimenSpecular = 0.52;

uniform vec2 uResolution;

struct GalleryState {
    vec4 galleryPixel;
    vec4 fragColor;
};

DewSpec dewSpec() { return DewSpec(vec3(0), vec3(0, 1, 0), vec3(1, 0, 0), .068, .04, 0., 0., 0.); }

float sat(float x) { return clamp(x, 0., 1.); }

float fallstep(float lo, float hi, float x) { return 1. - smoothstep(lo, hi, x); }

float hash11(float p) { p = fract(p * .1031); p *= p + 33.33; p *= p + p; return fract(p); }

float dewClampTheta(float angle) { return clamp(angle, .05, local_PI - .05); }

vec4 dewProfile(float a, float angle, float capLength) {
    float th = dewClampTheta(angle), ct = cos(th), st = sin(th);
    a = max(a, 1e-5);
    float rho0 = a / st;
    float h0 = rho0 * (1. - ct), h = h0;
    if (capLength > 0.) {
        float q = h0 / (2. * capLength * sin(.5 * th));
        h = h0 / sqrt(sqrt(1. + q * q * q * q));
    }
    float rho = max(h / (1. - ct), 1e-5);
    return vec4(rho, max(a - rho * st, 0.), h, -rho * ct);
}

DewShape dewShape(float radius, float angle, DewSpec s) {
    float th = dewClampTheta(angle);
    vec4 pr = dewProfile(max(radius, 1e-5) * sin(th), th, s.capLength);
    vec3 n = dot(s.normal, s.normal) > 1e-12 ? normalize(s.normal) : vec3(0, 1, 0);
    vec3 t = s.tangent - n * dot(s.tangent, n);
    if (dot(t, t) < 1e-10) t = abs(n.y) < .9 ? cross(n, vec3(0, 1, 0)) : cross(n, vec3(1, 0, 0));
    t = normalize(t);
    vec3 b = cross(n, t);
    float hy = clamp(s.hysteresis, 0., .3), sg = clamp(s.sag, 0., 1.);
    float im = 1. / (1. - hy);
    float lip = (1. + sg) * sqrt(im * im + pow(3.8 * hy * im * im, 2.));
    float a3 = local_TAU * hash11(s.seed * 1.37 + .11), a5 = local_TAU * hash11(s.seed * 2.71 + .53);
    return DewShape(s.origin, n, t, b, th, max(radius, 1e-5) * sin(th), pr.x, pr.y, pr.z, pr.w,
                    hy, sg, clamp(s.sink, 0., .05), lip, vec4(cos(a3), sin(a3), cos(a5), sin(a5)));
}

float dewShapeDist(DewShape s, vec3 p, out vec3 q, out float r) {
    vec3 d = p - s.o;
    q = vec3(dot(d, s.t), dot(d, s.b), dot(d, s.n));
    vec2 xy = q.xy - vec2(s.sag * max(q.z, 0.), 0.);
    r = length(xy);
    if (s.hyst > 0. && r > 1e-7) {
        vec2 e1 = xy / r;
        vec2 e2 = vec2(e1.x * e1.x - e1.y * e1.y, 2. * e1.x * e1.y);
        vec2 e3 = vec2(e2.x * e1.x - e2.y * e1.y, e2.y * e1.x + e2.x * e1.y);
        vec2 e5 = vec2(e3.x * e2.x - e3.y * e2.y, e3.y * e2.x + e3.x * e2.y);
        float w = .6 * (e3.y * s.ph.x + e3.x * s.ph.y) + .4 * (e5.y * s.ph.z + e5.x * s.ph.w);
        r /= 1. + s.hyst * w;
    }
    float e = length(vec2(max(r - s.c, 0.), q.z - s.zc)) - s.rho;
    return max(e, -q.z - s.sink) / s.lip;
}

float dewShapeDist(DewShape s, vec3 p) { vec3 q; float r; return dewShapeDist(s, p, q, r); }

DewDrop dewCap(vec3 p, float radius, float angle, DewSpec s) {
    DewShape sh = dewShape(radius, angle, s);
    vec3 q; float r;
    float d = dewShapeDist(sh, p, q, r);
    float hh = max(sh.h, 1e-6);
    float contact = fallstep(0., max(.12 * sh.a, 1e-6), length(vec2(r - sh.a, q.z)));
    return DewDrop(d, fallstep(0., .4 * hh, q.z), sat(q.z / hh), s.seed, q, contact,
                   sh.n, sh.t, sh.b, sh.theta, sh.a, sh.rho, sh.h, sh.c / max(sh.a, 1e-5));
}

DewCap dewCap(vec3 p, float radius, float angle) {
    DewDrop r = dewCap(p, radius, angle, dewSpec());
    return DewCap(r.d, r.rim, r.height);
}

float specimenCylinder(vec3 p, float r, float h) {
    vec2 d=vec2(length(p.xz)-r,abs(p.y)-h);
    return length(max(d,0.))+min(max(d.x,d.y),0.);
}

vec3 dropPoint(vec3 p) {
    vec2 cell=floor(p.xz/.29);
    vec2 jitter=.035*vec2(sin(dot(cell,vec2(32.,7.))),cos(dot(cell,vec2(16.,52.))));
    vec2 local = p.xz-(cell+.5)*.29-jitter;
    return vec3(local.x,p.y,local.y);
}

float specimenDistance(vec3 p) {
    float leaf=specimenCylinder(p+vec3(0,.035,0),.86,.035);
    DewDrop drop=dewCap(dropPoint(p),.069,1.83,dewSpec());
    return min(leaf,max(drop.d,length(p.xz)-.83));
}

vec3 specimenAlbedo(vec3 p,vec3 n,vec3 v) {
    float veins=exp(-10.*abs(sin(16.*length(p.xz)+6.*atan(p.z,p.x))));
    vec3 leaf=vec3(.13,.37,.035)*(1.-.26*veins);
    return p.y>.006 ? mix(leaf,vec3(.50,.78,.46),pow(1.-max(0.,dot(n,v)),2.)) : leaf;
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
