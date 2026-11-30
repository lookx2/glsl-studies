shader_type canvas_item;

render_mode unshaded, blend_disabled;

// Source: fur/lib/04_red_fox_brush.glsl. See THIRD_PARTY_NOTICES.txt.

#include "res://shaders/gallery_view.gdshaderinc"

uniform vec2 uResolution;

uniform float uTime;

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
    float maxCoatHeight;
    float density;
    float lengthMul;
    float guardBeta;
    float underBeta;
    float seed;
    mediump int colorMode;
    mediump int lightMode;
    float modeParam;
};

struct GalleryState {
    vec4 galleryPixel;
    vec4 fragColor;
};

FurSpec furSpecDefault() {
    FurSpec s;
    float lenMul = clamp(uLength > 0.0 ? uLength : 1.0, 0.35, 2.0);
    float denMul = clamp(uDensity > 0.0 ? uDensity : 1.0, 0.35, 2.0);
    s.maxCoatHeight = 0.255 * lenMul;
    s.density = denMul;
    s.lengthMul = lenMul;
    s.guardBeta = 0.17;
    s.underBeta = 0.38;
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

vec3 tailSpine(float u) {
    float x = mix(-0.92, 0.86, u);
    float y = 0.11 * sin(u * local_PI * 1.15 - 0.25) - 0.05 * u;
    float z = 0.10 * sin(u * local_PI * 1.65 + 0.35) * smoothstep(0.0, 0.25, u);
    return vec3(float(x), float(y), float(z));
}

float closestSpineU(vec3 p) {
    float u = clamp((p.x + 0.92) / 1.78, 0.0, 1.0);
    for (mediump int i = 0; i < 2; i++) {
        vec3 c = tailSpine(u);
        vec3 t = tailSpine(min(u + 0.01, 1.0)) - tailSpine(max(u - 0.01, 0.0));
        float denom = max(dot(t, t), 1e-5);
        u = clamp(u + dot(p - c, t) * 0.02 / denom, 0.0, 1.0);
    }
    return u;
}

float regionalCoatHeight(float u, FurSpec s) {
    float rootRamp = smoothstep(0.0, 0.28, u);
    float tipTaper = 1.0 - 0.56 * smoothstep(0.60, 1.0, u);
    float profile = mix(0.56, 1.12, rootRamp) * tipTaper;
    return s.maxCoatHeight * profile;
}

float tailCoreRadius(float u) {
    float rootTuck = smoothstep(-0.02, 0.08, u);
    return mix(0.064, 0.020, pow(u, 0.80)) * mix(0.62, 1.0, rootTuck) * smoothstep(1.02, 0.92, u);
}

float furBaseSDF(vec3 p, FurSpec s) {
    float u = closestSpineU(p);
    vec3 c = tailSpine(u);
    float r = tailCoreRadius(u);
    return length(p - c) - r;
}

float furOuterBound(vec3 p, FurSpec s) {
    float u = closestSpineU(p);
    vec3 c = tailSpine(u);
    float rCore = tailCoreRadius(u);
    float hCoat = regionalCoatHeight(u, s);
    float plumeBoost = 0.065 * s.lengthMul * smoothstep(0.75, 1.0, u);
    return length(p - c) - (rCore + hCoat * 1.12 + plumeBoost);
}

vec3 baseNormal(vec3 p, FurSpec s) {
    vec2 e = vec2(2.0e-3, -2.0e-3);
    return normalize(
        e.xyy * furBaseSDF(p + e.xyy, s) +
        e.yyx * furBaseSDF(p + e.yyx, s) +
        e.yxy * furBaseSDF(p + e.yxy, s) +
        e.xxx * furBaseSDF(p + e.xxx, s)
    );
}

float hash13(vec3 q) {
    q = fract(q * 0.1031);
    q += dot(q, q.zyx + 31.32);
    return fract((q.x + q.y) * q.z);
}

float vnoise3(vec3 p) {
    vec3 i = floor(p), f = p - i;
    f = f * f * (3.0 - 2.0 * f);
    return mix(
        mix(mix(hash13(i), hash13(i + vec3(1, 0, 0)), f.x),
            mix(hash13(i + vec3(0, 1, 0)), hash13(i + vec3(1, 1, 0)), f.x), f.y),
        mix(mix(hash13(i + vec3(0, 0, 1)), hash13(i + vec3(1, 0, 1)), f.x),
            mix(hash13(i + vec3(0, 1, 1)), hash13(i + vec3(1, 1, 1)), f.x), f.y),
        f.z);
}

float fbm3(vec3 p) {
    float a = 0.5, s = 0.0;
    for (mediump int i = 0; i < 4; i++) {
        s += a * vnoise3(p);
        p = p * 2.03 + vec3(2.7, 1.9, 4.1);
        a *= 0.5;
    }
    return s;
}

vec3 tailSpineTan(float u) {
    float eps = 0.01;
    return normalize(tailSpine(min(u + eps, 1.0)) - tailSpine(max(u - eps, 0.0)));
}

vec3 furFlowDir(vec3 p, vec3 n, FurSpec s) {
    float u = closestSpineU(p);
    vec3 spTan = tailSpineTan(u);
    vec3 grav = vec3(0.0, -0.14 * smoothstep(0.15, 0.80, u), 0.0);
    float flare = mix(0.32, 0.14, smoothstep(0.55, 1.0, u));
    return normalize(spTan + n * flare + grav);
}

vec3 hash33(vec3 q) {
    q = fract(q * vec3(0.1031, 0.1030, 0.0973));
    q += dot(q, q.yxz + 33.33);
    return fract((q.xxy + q.yxx) * q.zyx);
}

void nearestCell3D(vec3 p, float jitter, out float f1, out float f2, out vec3 cellRnd) {
    vec3 i = floor(p), f = p - i;
    float md1 = 8.0, md2 = 8.0;
    vec3 bestR = vec3(0.5);
    for (mediump int z = -1; z <= 1; z++) {
        for (mediump int y = -1; y <= 1; y++) {
            for (mediump int x = -1; x <= 1; x++) {
                vec3 g = vec3(float(x), float(y), float(z));
                vec3 r = hash33(i + g);
                vec3 d = g + 0.5 + jitter * (r - 0.5) - f;
                float l2 = dot(d, d);
                if (l2 < md1) {
                    md2 = md1;
                    md1 = l2;
                    bestR = r;
                } else if (l2 < md2) {
                    md2 = l2;
                }
            }
        }
    }
    f1 = sqrt(md1);
    f2 = sqrt(md2);
    cellRnd = bestR;
}

vec4 furSample(vec3 p, vec3 n, float h, float hNorm, FurSpec s,
               out vec3 tangent, out vec3 albedo, out float rough, out mediump int compId) {
    float u = closestSpineU(p);
    vec3 spTan = tailSpineTan(u);
    vec3 flow = furFlowDir(p, n, s);
    float sweepBack = h * mix(1.45, 2.05, hNorm);
    vec3 pRoot = p - spTan * sweepBack;
    float uRoot = closestSpineU(pRoot);
    vec3 cRoot = tailSpine(uRoot);
    vec3 radDir = normalize(pRoot - cRoot + vec3(1e-5, 0.0, 0.0));
    vec3 upRef = vec3(0.0, 1.0, 0.0);
    vec3 sideDir = normalize(cross(spTan, upRef));
    vec3 dorsalDir = normalize(cross(sideDir, spTan));
    float dorsalAmt = dot(radDir, dorsalDir);
    vec3 clumpCoord = radDir * 9.5 + vec3(uRoot * 6.5, 0.0, 0.0) + vec3(s.seed * 3.1);
    float cF1, cF2; vec3 cRnd;
    nearestCell3D(clumpCoord, 0.80, cF1, cF2, cRnd);
    vec3 fineCoord = radDir * (26.0 * sqrt(s.density))
                   + vec3(uRoot * (14.0 * sqrt(s.density)), 0.0, 0.0)
                   + (cRnd - 0.5) * 1.4
                   + 0.45 * vec3(fbm3(p * 7.0 + s.seed) - 0.5);
    float gF1, gF2; vec3 gRnd;
    nearestCell3D(fineCoord, 0.86, gF1, gF2, gRnd);
    float lockLen = 0.72 + 0.30 * cRnd.x;
    float hairLen = lockLen * (0.78 + 0.28 * gRnd.x);
    float tGuard = clamp(hNorm / max(hairLen, 0.08), 0.0, 1.0);
    float lockMask = smoothstep(0.84, 0.24, cF1 + 0.30 * tGuard);
    float guardRad = mix(0.46, 0.045, pow(tGuard, 0.82));
    float guardHair = (hNorm < hairLen) ? smoothstep(guardRad + 0.12, guardRad - 0.07, gF1) : 0.0;
    float guardDen = guardHair * mix(0.48, 1.0, lockMask) * smoothstep(1.04, 0.80, tGuard);
    float underTop = 0.52 + 0.12 * fbm3(pRoot * 9.0 + s.seed);
    float underNoise = fbm3(p * 24.0 - spTan * (h * 4.0) + s.seed);
    float underDen = smoothstep(underTop + 0.08, underTop - 0.24, hNorm)
                   * mix(0.62, 1.08, underNoise);
    bool isGuard = (hNorm > underTop * 0.70) || (guardDen > underDen * 0.72);
    compId = isGuard ? 1 : 0;
    float totalDen = clamp(max(underDen * 0.96, guardDen * 1.10), 0.0, 1.0);
    totalDen *= clamp(s.density, 0.35, 2.0);
    vec3 disorder = (gRnd - 0.5) * (isGuard ? 0.24 : 0.65);
    tangent = normalize(flow + disorder + radDir * (isGuard ? 0.14 * (1.0 - hNorm) : 0.35));
    rough = isGuard ? s.guardBeta : s.underBeta;
    if (s.colorMode == 1) {
        float baseTone = isGuard ? mix(0.38, 0.60, gRnd.y) : mix(0.28, 0.42, underNoise);
        albedo = vec3(baseTone * mix(0.68, 1.06, hNorm));
    } else if (s.colorMode == 2) {
        albedo = isGuard ? vec3(0.85, 0.42, 0.14) : vec3(0.18, 0.45, 0.72);
    } else {
        float whiteTag = smoothstep(0.70 + 0.10 * (cRnd.z - 0.5), 0.83 + 0.08 * (gRnd.z - 0.5), uRoot);
        float violetGland = exp(-pow((uRoot - 0.22) / 0.11, 2.0)) * smoothstep(0.15, 0.75, dorsalAmt);
        float ventralPale = smoothstep(-0.15, -0.78, dorsalAmt);
        vec3 russet = mix(vec3(0.56, 0.21, 0.065), vec3(0.22, 0.14, 0.09), s.modeParam);
        vec3 ochre = mix(vec3(0.74, 0.39, 0.14), vec3(0.46, 0.36, 0.28), s.modeParam);
        vec3 charcoal = vec3(0.055, 0.048, 0.045);
        vec3 creamTag = mix(vec3(0.78, 0.75, 0.69), vec3(0.90, 0.88, 0.83), gRnd.y);
        if (!isGuard) {
            vec3 ufBase = mix(vec3(0.16, 0.15, 0.16), mix(russet * 0.85, ochre * 0.75, ventralPale), smoothstep(0.12, 0.55, hNorm));
            albedo = mix(ufBase, creamTag * 0.86, whiteTag);
        } else {
            vec3 shaft = mix(vec3(0.18, 0.16, 0.15), mix(russet, ochre, gRnd.y * 0.65 + ventralPale * 0.35), smoothstep(0.05, 0.38, tGuard));
            float blackTipStrength = mix(0.28, 0.78, smoothstep(-0.2, 0.65, dorsalAmt)) * (0.45 + 0.55 * gRnd.z);
            blackTipStrength = clamp(blackTipStrength + violetGland * 0.55, 0.0, 0.92);
            float tipBand = smoothstep(0.56, 0.86, tGuard);
            shaft = mix(shaft, charcoal, tipBand * blackTipStrength * (1.0 - whiteTag));
            albedo = mix(shaft, creamTag, whiteTag);
        }
        albedo *= mix(0.65, 1.04, smoothstep(0.0, 0.65, hNorm));
    }
    return vec4(albedo, totalDen);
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
    float sI = clamp(dot(L, T), -1.0, 1.0);
    float sR = clamp(dot(V, T), -1.0, 1.0);
    float tI = asin(sI), tR = asin(sR);
    float th = 0.5 * (tI + tR), td = 0.5 * (tI - tR);
    vec3 Lp = L - T * sI, Vp = V - T * sR;
    float cphi = clamp(dot(Lp, Vp) * inversesqrt(max(dot(Lp, Lp) * dot(Vp, Vp), 1e-8)), -1.0, 1.0);
    float chalf = sqrt(0.5 + 0.5 * cphi);
    float shalf = sqrt(0.5 - 0.5 * cphi);
    float cd = max(cos(td), 0.28);
    float cI = sqrt(max(1.0 - sI * sI, 0.0));
    float norm = cI / (cd * cd);
    float F = 0.046 + 0.954 * pow(clamp(1.0 - cd * chalf, 0.0, 1.0), 5.0);
    vec3 sigma = fibrePigment(albedo, rough);
    float ct = sqrt(max(1.0 - (1.0 - cd * cd) / 2.4, 0.22));
    vec3 A1 = exp(-sigma * (0.85 + 0.35 * chalf * chalf) / ct);
    float tilt = compId == 1 ? 0.045 : 0.025;
    float specScale = compId == 1 ? 0.58 : 0.22;
    vec3 R = vec3(F * 0.24 * chalf * gaussLobe(th + 2.0 * tilt, rough)) * norm;
    float nTT = exp(-7.5 * chalf * chalf) * 0.50 + pow(shalf, 14.0) * 0.85;
    vec3 TT = (1.0 - F) * (1.0 - F) * A1 * sqrt(A1) * 0.55 * nTT * gaussLobe(th - tilt, 0.65 * rough + 0.05) * norm;
    vec3 TRT = (1.0 - F) * (1.0 - F) * 0.18 * A1 * A1 * (0.4 + 0.6 * chalf) * gaussLobe(th - 3.0 * tilt, 2.0 * rough) * norm;
    float wrap = compId == 1 ? 0.42 : 0.62;
    float nl = clamp((dot(N, L) + wrap) / (1.0 + wrap), 0.0, 1.0);
    vec3 diff = albedo * (0.50 * nl + 0.50 * cI * nl) * 0.90;
    vec3 spec = clamp(R + TRT, 0.0, 1.45) * specScale;
    vec3 trans = clamp(TT, 0.0, 1.35) * scatter;
    return diff * shadow + spec * shadow + trans;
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
        C1 = vec3(2.10, 2.02, 1.90);
        L2 = normalize(vec3(-0.65, 0.45, 0.55));
        C2 = vec3(0.22, 0.24, 0.28);
        amb = vec3(0.10);
    } else if (mode == 3) {
        L1 = normalize(vec3(-0.22, 0.48, -0.88));
        C1 = vec3(2.35, 2.25, 2.10);
        L2 = normalize(vec3(0.55, 0.35, 0.75));
        C2 = vec3(0.32, 0.34, 0.38);
        amb = vec3(0.11);
    } else {
        L1 = normalize(vec3(0.60, 0.74, 0.58));
        C1 = vec3(1.68, 1.60, 1.48);
        L2 = normalize(vec3(-0.72, 0.36, -0.58));
        C2 = vec3(0.58, 0.64, 0.74);
        amb = vec3(0.20, 0.21, 0.23);
    }
}

vec3 studioBackdrop(vec3 ro, vec3 rd, FurSpec s) {
    if (uBgColor.x >= 0.0) return uBgColor;
    float g = clamp(rd.y * 0.5 + 0.5, 0.0, 1.0);
    vec3 sky = mix(vec3(0.20, 0.20, 0.21), vec3(0.32, 0.33, 0.35), smoothstep(0.25, 0.9, g));
    if (rd.y < -0.001) {
        float tf = (-0.58 - ro.y) / rd.y;
        if (tf > 0.0 && tf < 18.0) {
            vec3 fp = ro + rd * tf;
            float sh = 1.0 - 0.45 * exp(-(fp.x * fp.x * 0.65 + fp.z * fp.z * 2.2));
            vec3 flr = vec3(0.24, 0.235, 0.225) * sh;
            return mix(sky, flr, exp(-tf * 0.14));
        }
    }
    return sky;
}

vec3 furRender(inout GalleryState invocation, vec3 ro, vec3 rd, FurSpec s) {
    vec3 bg = studioBackdrop(ro, rd, s);
    float bRad = 1.28 + s.maxCoatHeight;
    float b = dot(ro, rd);
    float c = dot(ro, ro) - bRad * bRad;
    float disc = b * b - c;
    if (disc < 0.0) return bg;
    float tNear = max(0.0, -b - sqrt(disc));
    float tFar = -b + sqrt(disc);
    if (tFar <= 0.0) return bg;
    float t = tNear;
    bool hitEnv = false;
    for (mediump int i = 0; i < 48; i++) {
        float d = furOuterBound(ro + rd * t, s);
        if (d < 0.002) { hitEnv = true; break; }
        t += max(d * 0.82, 0.006);
        if (t > tFar) break;
    }
    if (!hitEnv) return bg;
    vec3 L1, C1, L2, C2, amb;
    getLights(s.lightMode, L1, C1, L2, C2, amb);
    float jitter = hash12(invocation.galleryPixel.xy + fract(uTime) * 19.0);
    float stepBase = clamp(s.maxCoatHeight / 28.0, 0.0055, 0.015);
    t += jitter * stepBase;
    vec3 accum = vec3(0.0);
    float trans = 1.0;
    mediump int volSteps = 0;
    bool hitSkin = false;
    vec3 skinPos = vec3(0.0);
    for (mediump int i = 0; i < 88; i++) {
        volSteps = i;
        if (trans < 0.015 || t > tFar) break;
        vec3 p = ro + rd * t;
        float u = closestSpineU(p);
        float dBase = furBaseSDF(p, s);
        float localH = regionalCoatHeight(u, s) + 0.055 * s.lengthMul * smoothstep(0.75, 1.0, u);
        if (dBase <= 0.0) {
            hitSkin = true;
            skinPos = p - rd * (dBase * 0.5);
            break;
        }
        if (dBase > localH * 1.12) {
            t += max((dBase - localH) * 0.72, stepBase * 1.4);
            continue;
        }
        float hNorm = clamp(dBase / max(localH, 1e-4), 0.0, 1.0);
        vec3 n = baseNormal(p, s);
        vec3 T, alb;
        float rough;
        mediump int compId;
        vec4 samp = furSample(p, n, dBase, hNorm, s, T, alb, rough, compId);
        if (samp.a > 0.005) {
            float selfDepth = (1.0 - hNorm) * (0.75 + 0.45 * s.density);
            float nDotL1 = dot(n, L1);
            float bodyVis1 = smoothstep(-0.32, 0.28, nDotL1);
            float sh1 = exp(-1.85 * selfDepth / max(0.32, nDotL1 + 0.38)) * bodyVis1;
            float sh2 = exp(-1.35 * selfDepth) * smoothstep(-0.35, 0.35, dot(n, L2));
            float rimScatter = smoothstep(0.30, 0.96, hNorm) * (1.0 - 0.55 * selfDepth) * (compId == 1 ? 1.15 : 0.45);
            vec3 lit = furShadeFibre(T, n, L1, -rd, alb, rough, sh1, rimScatter, compId) * C1
                     + furShadeFibre(T, n, L2, -rd, alb, rough, sh2, rimScatter * 0.55, compId) * C2
                     + alb * amb * mix(0.38, 1.02, hNorm);
            if (uDebugMode == 1) lit = T * 0.5 + 0.5;
            else if (uDebugMode == 2) lit = compId == 1 ? vec3(0.90, 0.42, 0.12) : vec3(0.18, 0.48, 0.78);
            else if (uDebugMode == 3) lit = vec3(float(volSteps) / 88.0, hNorm, 0.2);
            float sigmaT = samp.a * (compId == 1 ? 22.0 : 30.0) * (0.255 / max(s.maxCoatHeight, 0.08));
            float alpha = 1.0 - exp(-sigmaT * stepBase);
            accum += trans * alpha * lit;
            trans *= (1.0 - alpha);
        }
        t += stepBase;
    }
    if (hitSkin && trans > 0.01) {
        vec3 n = baseNormal(skinPos, s);
        vec3 skinCol = s.colorMode == 1 ? vec3(0.20) : vec3(0.14, 0.12, 0.11);
        float nl1 = max(dot(n, L1), 0.0);
        float nl2 = max(dot(n, L2), 0.0);
        vec3 skinLit = skinCol * (C1 * nl1 * 0.30 + C2 * nl2 * 0.25 + amb * 0.40);
        accum += trans * skinLit;
        trans = 0.0;
    }
    return accum + trans * bg;
}

vec3 acesToneMap(vec3 x) {
    const float a = 2.51, b = 0.03, c = 2.43, d = 0.59, e = 0.14;
    return clamp((x * (a * x + b)) / (x * (c * x + d) + e), 0.0, 1.0);
}

void galleryMain(inout GalleryState invocation) {
    vec2 res = max(uResolution, vec2(1.0));
    vec2 uv = (invocation.galleryPixel.xy - 0.5 * res) / res.y;
    vec3 ro = length(uCamPos) > 1e-4 ? uCamPos : vec3(0.22, 0.26, 2.65);
    vec3 ta = uCamTarget;
    float fov = uCamFov > 1.0 ? uCamFov : 34.0;
    ro = galleryEye(ro, ta); vec3 ww = normalize(ta - ro);
    vec3 uu = normalize(cross(ww, vec3(0.0, 1.0, 0.0)));
    vec3 vv = cross(uu, ww);
    float fl = 0.5 / tan(radians(fov) * 0.5);
    vec3 rd = normalize(uu * uv.x + vv * uv.y + ww * fl);
    FurSpec s = furSpecDefault();
    vec3 col = furRender(invocation, ro, rd, s);
    col = acesToneMap(col);
    col = pow(col, vec3(1.0 / 2.2));
    invocation.fragColor = vec4(col, 1.0);
}

void fragment() {
    GalleryState invocation;
    invocation.galleryPixel = vec4(vec2(FRAGCOORD.x, uResolution.y - FRAGCOORD.y), 0., 1.);
    galleryMain(invocation);
    COLOR = invocation.fragColor;
}
