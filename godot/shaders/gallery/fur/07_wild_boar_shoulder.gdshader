shader_type canvas_item;

render_mode unshaded, blend_disabled;

// Source: fur/lib/07_wild_boar_shoulder.glsl. See THIRD_PARTY_NOTICES.txt.

#include "res://shaders/gallery_view.gdshaderinc"

uniform vec2 uResolution;

uniform vec3 uCamPos;

uniform vec3 uCamTarget;

uniform float uCamFov;

uniform mediump int uLightMode;

uniform mediump int uColorMode;

uniform float uDensity;

uniform float uLength;

uniform float uModeParam;

uniform float uSeed;

uniform mediump int uDebugMode;

uniform vec3 uBgColor = vec3(-1.0);

const float local_PI = 3.14159265359;

const float local_TAU = 6.28318530718;

struct FurSpec {
    float bristleLen;
    float bristleRad;
    float triadFreq;
    float density;
    float beta;
    float seed;
    mediump int colorMode;
    mediump int lightMode;
    float modeParam;
};

struct BristleHit {
    float d;
    float tAlong;
    vec3 tangent;
    float tone;
    float id;
    mediump int compId;
};

struct GalleryState {
    vec4 galleryPixel;
    vec4 fragColor;
};

FurSpec furSpecDefault() {
    FurSpec s;
    float lenMul = clamp(uLength > 0.0 ? uLength : 1.0, 0.35, 2.0);
    float denMul = clamp(uDensity > 0.0 ? uDensity : 1.0, 0.35, 2.0);
    s.bristleLen = 0.20 * lenMul;
    s.bristleRad = 0.0085;
    s.triadFreq = 11.5 * sqrt(denMul);
    s.density = denMul;
    s.beta = 0.16;
    s.seed = uSeed;
    s.colorMode = uColorMode;
    s.lightMode = uLightMode;
    s.modeParam = clamp(uModeParam, 0.0, 1.0);
    return s;
}

float hash12(vec2 p) {
    vec3 q = fract(vec3(p.xyx) * 0.1031);
    q += dot(q, q.yzx + 33.33);
    return fract((q.x + q.y) * q.z);
}

float vnoise3(vec3 p) {
    vec3 i = floor(p), f = p - i;
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(mix(hash12(i.xy + i.z * 17.3), hash12(i.xy + vec2(float(1), float(0)) + i.z * 17.3), f.x),
                   mix(hash12(i.xy + vec2(float(0), float(1)) + i.z * 17.3), hash12(i.xy + vec2(float(1), float(1)) + i.z * 17.3), f.x), f.y),
               mix(mix(hash12(i.xy + (i.z + 1.0) * 17.3), hash12(i.xy + vec2(float(1), float(0)) + (i.z + 1.0) * 17.3), f.x),
                   mix(hash12(i.xy + vec2(float(0), float(1)) + (i.z + 1.0) * 17.3), hash12(i.xy + vec2(float(1), float(1)) + (i.z + 1.0) * 17.3), f.x), f.y), f.z);
}

float smoothBaseSDF(vec3 p, FurSpec s) {
    vec3 q = p;
    vec3 r = vec3(0.84, 0.62, 0.58);
    q.y -= 0.05 * exp(-q.x * q.x * 2.2) * smoothstep(-0.2, 0.5, q.y);
    vec3 qn = q / r;
    float k0 = length(qn);
    float k1 = length(qn / r);
    return k0 * (k0 - 1.0) / max(k1, 1e-4);
}

float furOuterBound(vec3 p, FurSpec s) {
    return smoothBaseSDF(p, s) - (s.bristleLen * 1.15 + 0.02);
}

float fbm3(vec3 p) {
    float a = 0.5, s = 0.0;
    for (mediump int i = 0; i < 4; i++) {
        s += a * vnoise3(p);
        p = p * 2.03 + vec3(4.1, 2.7, 6.3);
        a *= 0.5;
    }
    return s;
}

float furBaseSDF(vec3 p, FurSpec s) {
    vec3 q = p;
    vec3 r = vec3(0.84, 0.62, 0.58);
    q.y -= 0.05 * exp(-q.x * q.x * 2.2) * smoothstep(-0.2, 0.5, q.y);
    vec3 qn = q / r;
    float k0 = length(qn);
    float k1 = length(qn / r);
    float dEll = k0 * (k0 - 1.0) / max(k1, 1e-4);
    float fold = 0.008 * sin(p.x * 8.5 + fbm3(p * 3.5 + s.seed) * 4.5) * exp(-p.y * p.y * 1.8);
    float pebble = 0.0035 * (fbm3(p * 18.0 + s.seed * 2.1) - 0.5);
    return dEll + fold + pebble;
}

vec3 skinNormal(vec3 p, FurSpec s) {
    vec2 e = vec2(1.5e-3, -1.5e-3);
    return normalize(
        e.xyy * furBaseSDF(p + e.xyy, s) +
        e.yyx * furBaseSDF(p + e.yyx, s) +
        e.yxy * furBaseSDF(p + e.yxy, s) +
        e.xxx * furBaseSDF(p + e.xxx, s)
    );
}

vec3 hash32(vec2 p) {
    vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
    q += dot(q, q.yxz + 33.33);
    return fract((q.xxy + q.yzz) * q.zyx);
}

float vnoise2(vec2 p) {
    vec2 i = floor(p), f = p - i;
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash12(i), hash12(i + vec2(float(1), float(0))), f.x),
               mix(hash12(i + vec2(float(0), float(1))), hash12(i + vec2(float(1), float(1))), f.x), f.y);
}

vec3 smoothNormal(vec3 p, FurSpec s) {
    vec2 e = vec2(2.0e-3, -2.0e-3);
    return normalize(
        e.xyy * smoothBaseSDF(p + e.xyy, s) +
        e.yyx * smoothBaseSDF(p + e.yyx, s) +
        e.yxy * smoothBaseSDF(p + e.yxy, s) +
        e.xxx * smoothBaseSDF(p + e.xxx, s)
    );
}

vec3 furFlowDir(vec3 p, vec3 n, FurSpec s) {
    float crest = smoothstep(0.25, 0.62, p.y);
    vec3 desired = normalize(vec3(0.88, -0.36 * (1.0 - 0.55 * crest), -0.14 * p.x));
    vec3 t = desired - n * dot(desired, n);
    float tl = length(t);
    if (tl < 1e-4) t = normalize(cross(n, vec3(0.0, 0.0, 1.0)));
    else t /= tl;
    return t;
}

vec3 projectToSkin(vec3 p, FurSpec s) {
    for (mediump int i = 0; i < 2; i++) {
        float d = smoothBaseSDF(p, s);
        vec3 n = smoothNormal(p, s);
        p -= n * d;
    }
    return p;
}

void skinCellCoords(vec3 pSurf, float freq, out vec2 uv, out float Nphi) {
    vec3 dir = normalize(pSurf / vec3(0.84, 0.62, 0.58));
    float theta = atan(dir.x, dir.z);
    float phi = asin(clamp(dir.y, -0.999, 0.999));
    Nphi = max(floor(freq * 2.4 + 0.5), 8.0);
    float u = (theta / local_TAU + 0.5) * Nphi;
    float v = (phi / local_PI + 0.5) * (Nphi * 0.52);
    uv = vec2(u, v);
}

vec3 uvToSkinPos(vec2 uv, float Nphi, FurSpec s) {
    float theta = (uv.x / Nphi - 0.5) * local_TAU;
    float phi = clamp((uv.y / (Nphi * 0.52) - 0.5) * local_PI, -1.48, 1.48);
    float cp = cos(phi);
    vec3 dir = vec3(sin(theta) * cp, sin(phi), cos(theta) * cp);
    vec3 pApprox = dir * vec3(0.84, 0.62, 0.58);
    return projectToSkin(pApprox, s);
}

float sdStiffBristle(vec3 p, vec3 p0, vec3 dir0, vec3 bendDir, float L, float r0, float r1,
                     out float tAlong, out vec3 tanOut) {
    vec3 q = p - p0;
    float proj = clamp(dot(q, dir0), -0.015, L);
    float u = clamp(proj / max(L, 1e-4), 0.0, 1.0);
    float bow = 0.09 * L * u * u;
    vec3 axisPt = p0 + dir0 * proj + bendDir * bow;
    tanOut = normalize(dir0 + bendDir * (0.18 * u));
    tAlong = u;
    float rad = mix(r0, r1, pow(u, 0.85));
    return length(p - axisPt) - rad;
}

BristleHit evalBristles(vec3 p, FurSpec s) {
    BristleHit res;
    res.d = 1e4;
    res.tAlong = 0.0;
    res.tangent = vec3(1.0, 0.0, 0.0);
    res.tone = 0.5;
    res.id = 0.0;
    res.compId = 0;
    float dSmooth = smoothBaseSDF(p, s);
    if (dSmooth > s.bristleLen * 1.12 || dSmooth < -0.03) return res;
    vec3 nRough = smoothNormal(p, s);
    vec3 fRough = furFlowDir(p, nRough, s);
    vec3 pBack = p - fRough * max(dSmooth, 0.0) * 0.92;
    vec3 pSurf = projectToSkin(pBack, s);
    vec2 uv;
    float Nphi;
    skinCellCoords(pSurf, s.triadFreq, uv, Nphi);
    vec2 baseCell = floor(uv);
    for (mediump int iy = -1; iy <= 1; iy++) {
        for (mediump int ix = -1; ix <= 1; ix++) {
            vec2 cell = baseCell + vec2(float(ix), float(iy));
            float wrapX = mod(cell.x + Nphi * 4.0, Nphi);
            vec2 cellKey = vec2(wrapX, cell.y);
            vec3 rnd = hash32(cellKey + vec2(s.seed * 11.3, s.seed * 7.1));
            float patchNoise = vnoise2(cellKey * 0.35 + s.seed * 2.9);
            float keepProb = clamp(0.68 + 0.14 * (s.density - 1.0) + 0.16 * (patchNoise - 0.5), 0.30, 0.92);
            if (rnd.z > keepProb) continue;
            vec2 triadUV = cell + 0.14 + 0.72 * rnd.xy;
            if (triadUV.y < 1.2 || triadUV.y > Nphi * 0.52 - 1.2) continue;
            vec3 pTriad = uvToSkinPos(triadUV, Nphi, s);
            vec3 dp = p - pTriad;
            float maxReach = s.bristleLen * 1.25 + 0.03;
            if (dot(dp, dp) > maxReach * maxReach) continue;
            vec3 nT = smoothNormal(pTriad, s);
            vec3 fT = furFlowDir(pTriad, nT, s);
            vec3 bT = normalize(cross(nT, fT));
            float crest = smoothstep(0.18, 0.60, pTriad.y);
            float localLenScale = mix(0.66, 1.22, crest);
            mediump int triadCount = (rnd.x > 0.35) ? 3 : 2;
            for (mediump int k = 0; k < 3; k++) {
                if (k >= triadCount) break;
                vec3 hr = hash32(cellKey * 3.1 + vec2(float(k) * 19.7, s.seed * 5.3));
                float kAng = float(k) * 2.15 + rnd.y * local_TAU;
                float kOff = (k == 0) ? 0.0 : (0.011 + 0.008 * hr.x);
                vec3 pRoot = pTriad + (bT * cos(kAng) + fT * sin(kAng)) * kOff;
                pRoot -= nT * 0.012;
                float erect = mix(0.42, 0.78, crest) + 0.14 * (hr.y - 0.5);
                vec3 dir0 = normalize(fT * (1.0 - 0.25 * crest) + nT * erect + bT * (0.24 * (hr.z - 0.5)));
                vec3 bendDir = normalize(-nT * 0.55 + vec3(0.0, -0.45, 0.0) + fT * 0.35);
                float L = s.bristleLen * localLenScale * ((k == 0) ? mix(0.84, 1.16, hr.x) : mix(0.58, 0.90, hr.x));
                float r0 = s.bristleRad * ((k == 0) ? mix(0.92, 1.24, hr.y) : mix(0.65, 0.88, hr.y));
                float r1 = r0 * 0.16;
                float tAlong;
                vec3 tanOut;
                float dB = sdStiffBristle(p, pRoot, dir0, bendDir, L, r0, r1, tAlong, tanOut);
                if (dB < res.d) {
                    res.d = dB;
                    res.tAlong = tAlong;
                    res.tangent = tanOut;
                    res.tone = hr.z;
                    res.id = hash12(cellKey + float(k) * 13.7);
                    res.compId = (k == 0) ? 1 : 2;
                }
            }
        }
    }
    return res;
}

float sceneSDF(vec3 p, FurSpec s, out BristleHit bHit) {
    float dSkin = furBaseSDF(p, s);
    bHit = evalBristles(p, s);
    if (dSkin <= bHit.d) {
        bHit.compId = 0;
        return dSkin;
    }
    return bHit.d;
}

vec4 furSample(vec3 p, vec3 n, float h, float hNorm, FurSpec s,
               out vec3 tangent, out vec3 albedo, out float rough, out mediump int compId) {
    BristleHit bh = evalBristles(p, s);
    float dSkin = furBaseSDF(p, s);
    if (bh.d < dSkin) {
        compId = bh.compId;
        tangent = bh.tangent;
        rough = s.beta;
        if (s.colorMode == 1) {
            float v = mix(0.26, 0.44, bh.tone) * mix(0.85, 1.12, bh.tAlong);
            albedo = vec3(v);
        } else if (s.colorMode == 2) {
            albedo = (compId == 1) ? vec3(0.88, 0.42, 0.14) : vec3(0.92, 0.72, 0.22);
        } else {
            vec3 shaft = mix(vec3(0.025, 0.021, 0.018), vec3(0.068, 0.052, 0.040), bh.tone);
            vec3 tipCol = mix(vec3(0.24, 0.19, 0.14), vec3(0.42, 0.35, 0.26), bh.tone);
            float tipBand = smoothstep(0.76, 0.96, bh.tAlong) * mix(0.35, 0.85, hash12(vec2(bh.id * 91.0, 3.7)));
            albedo = mix(shaft, tipCol, tipBand);
        }
        return vec4(albedo, 1.0);
    } else {
        compId = 0;
        tangent = furFlowDir(p, n, s);
        rough = 0.62;
        float tex = fbm3(p * 14.0 + s.seed);
        if (s.colorMode == 1) {
            albedo = vec3(mix(0.42, 0.56, tex));
        } else if (s.colorMode == 2) {
            albedo = vec3(0.20, 0.52, 0.74);
        } else {
            vec3 hide = mix(vec3(0.11, 0.095, 0.088), vec3(0.21, 0.175, 0.15), tex);
            hide = mix(hide, vec3(0.18, 0.145, 0.115), s.modeParam * 0.55);
            albedo = hide;
        }
        return vec4(albedo, 1.0);
    }
}

float gaussLobe(float x, float b) {
    return exp(-0.5 * x * x / (b * b)) / (b * 2.5066283);
}

vec3 fibrePigment(vec3 c, float beta) {
    float b2 = beta * beta;
    float k = 5.969 - 0.215 * beta + 2.532 * b2 - 10.73 * b2 * beta + 5.574 * b2 * b2;
    vec3 l = log(clamp(c, 1e-4, 0.999)) / k;
    return l * l;
}

vec3 furShadeFibre(vec3 T, vec3 N, vec3 L, vec3 V, vec3 albedo,
                   float rough, float shadow, float scatter, mediump int compId) {
    if (compId == 0) {
        float nl = max(dot(N, L), 0.0);
        vec3 H = normalize(L + V);
        float nh = max(dot(N, H), 0.0);
        float nv = max(dot(N, V), 0.0);
        float F = 0.04 + 0.96 * pow(1.0 - max(dot(H, V), 0.0), 5.0);
        float spec = F * pow(nh, 22.0) * 0.22 * nl;
        float wrap = clamp((dot(N, L) + 0.18) / 1.18, 0.0, 1.0);
        return (albedo * (0.72 * nl + 0.28 * wrap) * 0.85 + vec3(spec)) * shadow;
    }
    float sI = clamp(dot(L, T), -1.0, 1.0);
    float sR = clamp(dot(V, T), -1.0, 1.0);
    float tI = asin(sI), tR = asin(sR);
    float th = 0.5 * (tI + tR), td = 0.5 * (tI - tR);
    vec3 Lp = L - T * sI, Vp = V - T * sR;
    float cphi = clamp(dot(Lp, Vp) * inversesqrt(max(dot(Lp, Lp) * dot(Vp, Vp), 1e-8)), -1.0, 1.0);
    float chalf = sqrt(0.5 + 0.5 * cphi);
    float shalf = sqrt(0.5 - 0.5 * cphi);
    float cd = max(cos(td), 0.26);
    float cI = sqrt(max(1.0 - sI * sI, 0.0));
    float norm = cI / (cd * cd);
    float F = 0.052 + 0.948 * pow(clamp(1.0 - cd * chalf, 0.0, 1.0), 5.0);
    vec3 sigma = fibrePigment(albedo, rough);
    float ct = sqrt(max(1.0 - (1.0 - cd * cd) / 2.4, 0.22));
    vec3 A1 = exp(-sigma * (0.9 + 0.35 * chalf * chalf) / ct);
    float tilt = 0.042;
    vec3 R = vec3(F * 0.32 * chalf * gaussLobe(th + 2.0 * tilt, rough)) * norm;
    float nTT = exp(-8.5 * chalf * chalf) * 0.4 + pow(shalf, 18.0) * 0.65;
    vec3 TT = (1.0 - F) * (1.0 - F) * A1 * sqrt(A1) * 0.25 * nTT * gaussLobe(th - tilt, 0.55 * rough + 0.04) * norm;
    vec3 TRT = (1.0 - F) * (1.0 - F) * 0.11 * A1 * A1 * (0.4 + 0.6 * chalf) * gaussLobe(th - 3.0 * tilt, 2.0 * rough) * norm;
    float nl = clamp((dot(N, L) + 0.28) / 1.28, 0.0, 1.0);
    vec3 diff = albedo * (0.55 * nl + 0.45 * cI * nl) * 0.85;
    vec3 spec = clamp(R + TRT, 0.0, 1.55) * 0.48;
    vec3 trans = clamp(TT, 0.0, 0.9) * scatter;
    return (diff + spec) * shadow + trans;
}

float bristleShadow(vec3 ro, vec3 rd, FurSpec s) {
    float res = 1.0;
    float t = 0.012;
    for (mediump int i = 0; i < 28; i++) {
        vec3 p = ro + rd * t;
        if (furOuterBound(p, s) > 0.08 && t > 0.08) break;
        BristleHit bh;
        float d = sceneSDF(p, s, bh);
        if (d < 0.0012) return 0.14;
        res = min(res, clamp(10.0 * d / t, 0.14, 1.0));
        t += clamp(d * 0.72, 0.004, 0.028);
        if (t > 0.65) break;
    }
    return res;
}

void getLights(mediump int mode, out vec3 L1, out vec3 C1, out vec3 L2, out vec3 C2, out vec3 amb) {
    if (mode == 1) {
        L1 = normalize(vec3(0.58, 0.72, 0.62));
        C1 = vec3(1.55);
        L2 = normalize(vec3(-0.70, 0.35, -0.45));
        C2 = vec3(0.55);
        amb = vec3(0.22);
    } else if (mode == 2) {
        L1 = normalize(vec3(0.92, 0.18, -0.32));
        C1 = vec3(2.15, 2.05, 1.92);
        L2 = normalize(vec3(-0.65, 0.45, 0.55));
        C2 = vec3(0.24, 0.26, 0.30);
        amb = vec3(0.11);
    } else if (mode == 3) {
        L1 = normalize(vec3(-0.22, 0.48, -0.88));
        C1 = vec3(2.40, 2.30, 2.15);
        L2 = normalize(vec3(0.55, 0.35, 0.75));
        C2 = vec3(0.32, 0.34, 0.38);
        amb = vec3(0.12);
    } else {
        L1 = normalize(vec3(0.62, 0.74, 0.58));
        C1 = vec3(1.68, 1.60, 1.48);
        L2 = normalize(vec3(-0.72, 0.38, -0.58));
        C2 = vec3(0.58, 0.64, 0.74);
        amb = vec3(0.21, 0.22, 0.24);
    }
}

vec3 studioBackdrop(vec3 ro, vec3 rd, FurSpec s) {
    if (uBgColor.x >= 0.0) return uBgColor;
    float g = clamp(rd.y * 0.5 + 0.5, 0.0, 1.0);
    vec3 sky = mix(vec3(0.21, 0.21, 0.22), vec3(0.33, 0.34, 0.36), smoothstep(0.25, 0.9, g));
    if (rd.y < -0.001) {
        float tf = (-0.70 - ro.y) / rd.y;
        if (tf > 0.0 && tf < 18.0) {
            vec3 fp = ro + rd * tf;
            float r2 = dot(fp.xz, fp.xz);
            float sh = 1.0 - 0.46 * exp(-r2 * 1.15);
            vec3 flr = vec3(0.245, 0.24, 0.23) * sh;
            return mix(sky, flr, exp(-tf * 0.14));
        }
    }
    return sky;
}

vec3 furRender(vec3 ro, vec3 rd, FurSpec s) {
    vec3 bg = studioBackdrop(ro, rd, s);
    float bRad = 1.02 + s.bristleLen * 1.2;
    float b = dot(ro, rd);
    float c = dot(ro, ro) - bRad * bRad;
    float disc = b * b - c;
    if (disc < 0.0) return bg;
    float tNear = max(0.0, -b - sqrt(disc));
    float tFar = -b + sqrt(disc);
    if (tFar <= 0.0) return bg;
    float t = tNear;
    bool hitEnv = false;
    for (mediump int i = 0; i < 40; i++) {
        float dEnv = furOuterBound(ro + rd * t, s);
        if (dEnv < 0.002) { hitEnv = true; break; }
        t += max(dEnv * 0.85, 0.005);
        if (t > tFar) break;
    }
    if (!hitEnv) return bg;
    bool hit = false;
    BristleHit hitInfo;
    mediump int steps = 0;
    for (mediump int i = 0; i < 110; i++) {
        steps = i;
        vec3 p = ro + rd * t;
        float d = sceneSDF(p, s, hitInfo);
        if (d < 0.0012) {
            hit = true;
            break;
        }
        float dEnv = furOuterBound(p, s);
        float maxStep = (dEnv < 0.02) ? 0.013 : max(dEnv * 0.8, 0.02);
        t += min(max(d * 0.68, 0.0018), maxStep);
        if (t > tFar) break;
    }
    if (!hit) {
        if (uDebugMode == 3) return vec3(float(steps) / 110.0, 0.0, 0.2);
        return bg;
    }
    vec3 p = ro + rd * t;
    vec3 n;
    if (hitInfo.compId == 0) {
        n = skinNormal(p, s);
    } else {
        vec2 e = vec2(1.2e-3, -1.2e-3);
        BristleHit tmp;
        n = normalize(
            e.xyy * evalBristles(p + e.xyy, s).d +
            e.yyx * evalBristles(p + e.yyx, s).d +
            e.yxy * evalBristles(p + e.yxy, s).d +
            e.xxx * evalBristles(p + e.xxx, s).d
        );
    }
    vec3 T, alb;
    float rough;
    mediump int compId;
    furSample(p, n, max(smoothBaseSDF(p, s), 0.0), hitInfo.tAlong, s, T, alb, rough, compId);
    vec3 L1, C1, L2, C2, amb;
    getLights(s.lightMode, L1, C1, L2, C2, amb);
    float sh1 = bristleShadow(p + n * 0.004, L1, s);
    float sh2 = 0.45 + 0.55 * smoothstep(-0.2, 0.4, dot(n, L2));
    float hSurf = max(smoothBaseSDF(p, s), 0.0);
    float ao = (compId == 0) ? (0.72 + 0.28 * smoothstep(0.0, 0.025, hitInfo.d))
                             : mix(0.62, 1.0, smoothstep(0.0, 0.22, hitInfo.tAlong));
    float scatter = (compId > 0) ? smoothstep(0.45, 1.0, hitInfo.tAlong) * 0.55 : 0.0;
    vec3 col = furShadeFibre(T, n, L1, -rd, alb, rough, sh1, scatter, compId) * C1
             + furShadeFibre(T, n, L2, -rd, alb, rough, sh2, scatter * 0.4, compId) * C2
             + alb * amb * ao;
    if (compId == 0 && s.modeParam > 0.01) {
        float fuzz = vnoise3(p * 55.0 + s.seed);
        col += vec3(0.06, 0.05, 0.04) * s.modeParam * fuzz * sh1;
    }
    if (uDebugMode == 1) col = (compId == 0 ? n : T) * 0.5 + 0.5;
    else if (uDebugMode == 2) col = (compId == 0) ? vec3(0.20, 0.52, 0.74) : vec3(0.90, 0.45, 0.14);
    else if (uDebugMode == 3) col = vec3(float(steps) / 110.0, float(compId) * 0.4, 0.15);
    return col;
}

vec3 acesToneMap(vec3 x) {
    const float a = 2.51, b = 0.03, c = 2.43, d = 0.59, e = 0.14;
    return clamp((x * (a * x + b)) / (x * (c * x + d) + e), 0.0, 1.0);
}

void galleryMain(inout GalleryState invocation) {
    FurSpec s = furSpecDefault();
    vec2 res = max(uResolution, vec2(1.0));
    vec2 uv = (invocation.galleryPixel.xy - 0.5 * res) / res.y;
    vec3 ro = (length(uCamPos) > 1e-4) ? uCamPos : vec3(0.42, 0.42, 2.25);
    vec3 ta = uCamTarget;
    float fov = (uCamFov > 1.0) ? uCamFov : 34.0;
    ro = galleryEye(ro, ta); vec3 ww = normalize(ta - ro);
    vec3 uu = normalize(cross(ww, vec3(0.0, 1.0, 0.0)));
    vec3 vv = cross(uu, ww);
    float fl = 0.5 / tan(radians(fov) * 0.5);
    vec3 rd = normalize(uv.x * uu + uv.y * vv + fl * ww);
    vec3 col = furRender(ro, rd, s);
    if (uDebugMode == 0) {
        col = acesToneMap(col);
        col = pow(col, vec3(1.0 / 2.2));
    }
    invocation.fragColor = vec4(col, 1.0);
}

void fragment() {
    GalleryState invocation;
    invocation.galleryPixel = vec4(vec2(FRAGCOORD.x, uResolution.y - FRAGCOORD.y), 0., 1.);
    galleryMain(invocation);
    COLOR = invocation.fragColor;
}
