shader_type canvas_item;

render_mode unshaded, blend_disabled;

// Source: fur/lib/10_porcupine_quills_fur.glsl. See THIRD_PARTY_NOTICES.txt.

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
    float furHeight;
    float quillLength;
    float quillFreq;
    float quillRadius;
    float quillErect;
    float density;
    float lengthMul;
    float seed;
    mediump int colorMode;
    mediump int lightMode;
};

struct QuillHit {
    float d;
    float u;
    float id;
    vec3 axis;
};

struct GalleryState {
    vec4 galleryPixel;
    vec4 fragColor;
};

FurSpec furSpecDefault() {
    FurSpec s;
    float lenMul = clamp(uLength > 0.0 ? uLength : 1.0, 0.35, 2.0);
    float denMul = clamp(uDensity > 0.0 ? uDensity : 1.0, 0.35, 2.0);
    float erect = (uModeParam > 0.001) ? clamp(uModeParam, 0.0, 1.0) : 0.46;
    s.furHeight = 0.135 * mix(0.60, 1.45, clamp((lenMul - 0.35) / 1.65, 0.0, 1.0));
    s.quillLength = 0.245 * lenMul;
    s.quillFreq = 7.2 * pow(denMul, 0.34);
    s.quillRadius = 0.0054 * mix(1.10, 0.86, clamp((denMul - 0.35) / 1.65, 0.0, 1.0));
    s.quillErect = erect;
    s.density = denMul;
    s.lengthMul = lenMul;
    s.seed = uSeed;
    s.colorMode = uColorMode;
    s.lightMode = uLightMode;
    return s;
}

float hash12(vec2 p) {
    vec3 q = fract(vec3(p.xyx) * 0.1031);
    q += dot(q, q.yzx + 33.33);
    return fract((q.x + q.y) * q.z);
}

float furBaseSDF(vec3 p, FurSpec s) {
    vec3 q = p - vec3(0.0, -0.04, 0.0);
    vec3 r = vec3(0.72, 0.50, 0.56);
    vec3 qn = q / r;
    float k0 = length(qn);
    float k1 = length(qn / r);
    float dEll = k0 * (k0 - 1.0) / max(k1, 1e-4);
    float spine = 0.014 * exp(-q.z * q.z * 5.0) * smoothstep(-0.25, 0.35, q.y);
    return dEll - spine;
}

float furOuterBound(vec3 p, FurSpec s) {
    return furBaseSDF(p, s) - max(s.quillLength * 1.08, s.furHeight * 1.15);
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

vec3 hash33(vec3 q) {
    q = fract(q * vec3(0.1031, 0.1030, 0.0973));
    q += dot(q, q.yxz + 33.33);
    return fract((q.xxy + q.yxx) * q.zyx);
}

vec3 furFlowDir(vec3 p, vec3 n, FurSpec s) {
    vec3 desired = normalize(vec3(-0.86, -0.32, 0.48 * clamp(p.z / 0.45, -1.0, 1.0)));
    vec3 t = desired - n * dot(desired, n);
    float tl = length(t);
    if (tl < 1e-3) t = normalize(cross(n, vec3(0.0, 0.0, 1.0)));
    else t /= tl;
    return t;
}

float sdQuillShaft(vec3 p, vec3 A, vec3 dir, vec3 bowDir, float L, float rMid, out float uOut, out vec3 tanOut) {
    vec3 pa = p - A;
    float h = clamp(dot(pa, dir) / max(L, 1e-4), 0.0, 1.0);
    float bow = 0.055 * L * h * h;
    vec3 spine = A + dir * (h * L) + bowDir * bow;
    tanOut = normalize(dir + bowDir * (0.11 * h));
    vec3 dVec = p - spine;
    float dh = clamp(dot(dVec, tanOut) / max(L, 1e-4), -0.06, 0.06);
    h = clamp(h + dh, 0.0, 1.0);
    spine = A + dir * (h * L) + bowDir * (0.055 * L * h * h);
    uOut = h;
    float rootSwell = mix(0.36, 1.0, smoothstep(0.0, 0.24, h));
    float tipTaper = mix(1.0, 0.04, pow(smoothstep(0.56, 1.0, h), 1.30));
    float rad = rMid * rootSwell * tipTaper;
    return length(p - spine) - rad;
}

QuillHit evalQuills(vec3 p, FurSpec s) {
    QuillHit best;
    best.d = 1e4;
    best.u = 0.0;
    best.id = 0.0;
    best.axis = vec3(0.0, 1.0, 0.0);
    float dBase = furBaseSDF(p, s);
    if (dBase > s.quillLength * 1.12) {
        best.d = dBase - s.quillLength * 1.05;
        return best;
    }
    vec3 nP = baseNormal(p, s);
    vec3 flowP = furFlowDir(p, nP, s);
    float elev = mix(0.46, 0.88, s.quillErect);
    float sweep = sqrt(max(1.0 - elev * elev, 0.05));
    float backH = max(dBase, 0.0);
    vec3 pRootEst = p - nP * backH - flowP * (backH * (sweep / max(elev, 0.25)) * 0.90);
    float freq = s.quillFreq;
    float cellSize = 1.0 / freq;
    vec3 baseCell = floor(pRootEst * freq);
    for (mediump int kz = -1; kz <= 1; kz++) {
        for (mediump int jy = -1; jy <= 1; jy++) {
            for (mediump int ix = -1; ix <= 1; ix++) {
                vec3 cid = baseCell + vec3(float(ix), float(jy), float(kz));
                vec3 cellCenter = (cid + 0.5) * cellSize;
                if (abs(furBaseSDF(cellCenter, s)) > cellSize * 0.85) continue;
                for (mediump int sub = 0; sub < 2; sub++) {
                    vec3 subSalt = (sub == 0) ? vec3(7.13, 3.71, 1.9) : vec3(23.41, 17.83, 11.27);
                    vec3 rnd = hash33(cid + subSalt + vec3(s.seed * 5.17, s.seed * 2.93, float(sub) * 13.7));
                    vec3 cellPos = (cid + 0.14 + 0.72 * rnd) * cellSize;
                    float dCell = furBaseSDF(cellPos, s);
                    if (abs(dCell) > cellSize * 0.56) continue;
                    vec3 nR = baseNormal(cellPos, s);
                    vec3 pSkin = cellPos - nR * dCell;
                    if (pSkin.y < -0.28) continue;
                    float qId = hash13(cid * 1.19 + subSalt + vec3(19.3, 7.7, s.seed * 5.3));
                    float densityGate = mix(0.78, 0.96, smoothstep(0.45, -0.35, pSkin.x));
                    if (qId > densityGate) continue;
                    vec3 flowR = furFlowDir(pSkin, nR, s);
                    vec3 sideR = normalize(cross(nR, flowR));
                    vec3 rnd2 = hash33(cid * 1.73 + subSalt * 0.61 + vec3(41.2, 13.8, s.seed));
                    float localElev = clamp(elev + (rnd2.x - 0.5) * 0.11, 0.34, 0.94);
                    float localSweep = sqrt(max(1.0 - localElev * localElev, 0.02));
                    vec3 dir = normalize(nR * localElev + flowR * localSweep + sideR * ((rnd2.y - 0.5) * 0.15));
                    float regionLen = mix(0.72, 1.08, smoothstep(-0.24, 0.28, pSkin.y))
                                    * mix(0.82, 1.08, smoothstep(0.45, -0.35, pSkin.x));
                    float L = s.quillLength * regionLen * (0.76 + 0.36 * rnd2.z);
                    vec3 rootPos = pSkin - nR * 0.026;
                    vec3 midPt = rootPos + dir * (0.5 * L);
                    float qBound = length(p - midPt) - (0.54 * L + s.quillRadius * 1.4);
                    if (qBound > best.d) continue;
                    float rMid = s.quillRadius * (0.84 + 0.30 * rnd.x);
                    float u;
                    vec3 qTan;
                    float dq = sdQuillShaft(p, rootPos, dir, flowR - nR * 0.25, L, rMid, u, qTan);
                    if (dq < best.d) {
                        best.d = dq;
                        best.u = u;
                        best.id = qId;
                        best.axis = qTan;
                    }
                }
            }
        }
    }
    return best;
}

vec3 quillNormal(vec3 p, FurSpec s) {
    vec2 e = vec2(8.0e-4, -8.0e-4);
    return normalize(
        e.xyy * evalQuills(p + e.xyy, s).d +
        e.yyx * evalQuills(p + e.yyx, s).d +
        e.yxy * evalQuills(p + e.yxy, s).d +
        e.xxx * evalQuills(p + e.xxx, s).d
    );
}

float vnoise3(vec3 p) {
    vec3 i = floor(p), f = p - i;
    f = f * f * (3.0 - 2.0 * f);
    return mix(
        mix(mix(hash13(i), hash13(i + vec3(1, 0, 0)), f.x),
            mix(hash13(i + vec3(0, 1, 0)), hash13(i + vec3(1, 1, 0)), f.x), f.y),
        mix(mix(hash13(i + vec3(0, 0, 1)), hash13(i + vec3(1, 0, 1)), f.x),
            mix(hash13(i + vec3(0, 1, 1)), hash13(i + vec3(1, 1, 1)), f.x), f.y),
        f.z
    );
}

float fbm3(vec3 p) {
    float a = 0.5, s = 0.0;
    for (mediump int i = 0; i < 4; i++) {
        s += a * vnoise3(p);
        p = p * 2.03 + vec3(3.1, 1.7, 5.3);
        a *= 0.5;
    }
    return s;
}

void nearestStrand3D(vec3 p, float jitter, out float dist, out vec3 rndOut) {
    vec3 i = floor(p), f = p - i;
    float md = 8.0;
    vec3 bestR = vec3(0.5);
    for (mediump int z = -1; z <= 1; z++) {
        for (mediump int y = -1; y <= 1; y++) {
            for (mediump int x = -1; x <= 1; x++) {
                vec3 g = vec3(float(x), float(y), float(z));
                vec3 r = hash33(i + g);
                vec3 d = g + 0.5 + jitter * (r - 0.5) - f;
                float l2 = dot(d, d);
                if (l2 < md) {
                    md = l2;
                    bestR = r;
                }
            }
        }
    }
    dist = sqrt(md);
    rndOut = bestR;
}

vec4 furSample(vec3 p, vec3 n, float h, float hNorm, FurSpec s,
               out vec3 tangent, out vec3 albedo, out float rough, out mediump int compId) {
    vec3 flow = furFlowDir(p, n, s);
    vec3 side = normalize(cross(n, flow));
    float backSweep = h * 1.38 * (0.38 + 0.62 * hNorm * hNorm);
    vec3 pRoot = p - flow * backSweep;
    float dRoot = furBaseSDF(pRoot, s);
    pRoot -= n * dRoot;
    float clump = fbm3(pRoot * 7.2 + vec3(s.seed, 1.9, 3.4));
    vec3 clumpShift = side * ((clump - 0.5) * 0.042 * hNorm) + flow * ((clump - 0.5) * 0.018 * hNorm);
    float wavePh = hNorm * 5.0 + clump * local_TAU;
    vec3 pQuery = pRoot + clumpShift + side * (0.008 * sin(wavePh) * hNorm);
    float uFreq = 70.0 * sqrt(s.density);
    float dUnder; vec3 rUnder;
    nearestStrand3D(pQuery * uFreq + vec3(s.seed * 2.3), 0.85, dUnder, rUnder);
    float uLen = (0.44 + 0.30 * rUnder.x) * (0.84 + 0.30 * clump);
    float uRad = mix(0.54, 0.14, clamp(hNorm / max(uLen, 0.06), 0.0, 1.0));
    float occUnder = (hNorm < uLen) ? smoothstep(uRad + 0.16, uRad - 0.12, dUnder) : 0.0;
    float basePack = smoothstep(0.22, 0.02, hNorm) * 0.78;
    float densUnder = clamp(max(occUnder * 0.92, basePack), 0.0, 1.0);
    float gFreq1 = 50.0 * sqrt(s.density);
    float dG1; vec3 rG1;
    nearestStrand3D(pQuery * gFreq1 + vec3(11.3, 5.7, s.seed * 4.1), 0.88, dG1, rG1);
    float gFreq2 = 78.0 * sqrt(s.density);
    float dG2; vec3 rG2;
    nearestStrand3D(pQuery * gFreq2 + vec3(23.1, s.seed * 3.7, 9.4), 0.86, dG2, rG2);
    float tuftEnv = 0.74 + 0.34 * clump;
    float gLen1 = clamp((0.68 + 0.38 * rG1.x) * tuftEnv, 0.38, 1.05);
    float gLen2 = clamp((0.58 + 0.36 * rG2.x) * tuftEnv, 0.34, 1.00);
    float gRad1 = mix(0.44, 0.05, pow(clamp(hNorm / max(gLen1, 0.06), 0.0, 1.0), 1.15));
    float gRad2 = mix(0.40, 0.05, pow(clamp(hNorm / max(gLen2, 0.06), 0.0, 1.0), 1.15));
    float occG1 = (hNorm < gLen1 && rG1.z > 0.14) ? smoothstep(gRad1 + 0.13, gRad1 - 0.10, dG1) : 0.0;
    float occG2 = (hNorm < gLen2 && rG2.z > 0.22) ? smoothstep(gRad2 + 0.13, gRad2 - 0.10, dG2) : 0.0;
    float occGuard = max(occG1, occG2 * 0.90);
    vec3 rGuard = (occG1 >= occG2) ? rG1 : rG2;
    float gLen = (occG1 >= occG2) ? gLen1 : gLen2;
    bool isGuard = (occGuard > densUnder * 0.65) && (hNorm > 0.18);
    float density = clamp(max(densUnder * 0.90, occGuard), 0.0, 1.0);
    density *= smoothstep(1.03, 0.82, hNorm) * clamp(s.density, 0.35, 2.0);
    vec3 jitter = ((isGuard ? rGuard : rUnder) - 0.5);
    float lift = isGuard ? mix(0.68, 0.24, hNorm) : mix(0.84, 0.42, hNorm);
    tangent = normalize(flow + n * lift + side * (jitter.y * 0.30 + 0.12 * cos(wavePh)));
    if (s.colorMode == 1) {
        float v = isGuard ? mix(0.32, 0.56, smoothstep(0.50, 0.95, hNorm / max(gLen, 0.1))) : mix(0.22, 0.34, hNorm);
        albedo = vec3(v);
        rough = isGuard ? 0.18 : 0.38;
        compId = isGuard ? 2 : 1;
    } else if (s.colorMode == 2) {
        albedo = isGuard ? vec3(0.86, 0.56, 0.18) : vec3(0.16, 0.52, 0.68);
        rough = 0.30;
        compId = isGuard ? 2 : 1;
    } else {
        vec3 underCol = mix(vec3(0.038, 0.030, 0.024), vec3(0.088, 0.072, 0.056), rUnder.y) * mix(0.60, 1.0, hNorm);
        vec3 guardBase = mix(vec3(0.048, 0.038, 0.030), vec3(0.105, 0.084, 0.062), rGuard.y);
        vec3 guardTip = mix(vec3(0.56, 0.50, 0.30), vec3(0.78, 0.70, 0.44), rGuard.z);
        float tipBand = smoothstep(0.56, 0.86, hNorm / max(gLen, 0.1));
        vec3 guardCol = mix(guardBase, guardTip, tipBand);
        albedo = isGuard ? guardCol : underCol;
        rough = isGuard ? 0.18 : 0.40;
        compId = isGuard ? 2 : 1;
    }
    return vec4(albedo, density);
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
    float tilt = 0.04;
    vec3 R = vec3(F * 0.20 * chalf * gaussLobe(th + 2.0 * tilt, rough)) * norm;
    float nTT = exp(-7.5 * chalf * chalf) * 0.45 + pow(shalf, 14.0) * 0.65;
    vec3 TT = (1.0 - F) * (1.0 - F) * A1 * sqrt(A1) * 0.35 * nTT * gaussLobe(th - tilt, 0.65 * rough + 0.05) * norm;
    vec3 TRT = (1.0 - F) * (1.0 - F) * 0.12 * A1 * A1 * (0.4 + 0.6 * chalf) * gaussLobe(th - 3.0 * tilt, 2.0 * rough) * norm;
    float nl = clamp((dot(N, L) + 0.42) / 1.42, 0.0, 1.0);
    vec3 diff = albedo * (0.58 * nl + 0.42 * cI * nl) * 0.88;
    vec3 spec = clamp(R + TRT, 0.0, 1.2) * (compId == 2 ? 0.42 : 0.22);
    vec3 trans = clamp(TT, 0.0, 1.0) * scatter * 0.55;
    return diff * shadow + spec * shadow + trans;
}

vec3 shadeQuill(vec3 p, vec3 N, vec3 V, QuillHit q, FurSpec s,
                vec3 L1, vec3 C1, vec3 L2, vec3 C2, vec3 amb, float sh1, float sh2) {
    float tipBand = smoothstep(0.68 + 0.06 * q.id, 0.77 + 0.06 * q.id, q.u);
    float barbRings = sin(q.u * 140.0) * 0.5 + 0.5;
    float rootTint = smoothstep(0.0, 0.14, q.u);
    vec3 col;
    float rough;
    if (s.colorMode == 1) {
        col = mix(vec3(0.76), vec3(0.24), tipBand) * mix(0.78, 1.0, rootTint);
        rough = mix(0.22, 0.34, tipBand);
    } else if (s.colorMode == 2) {
        col = mix(vec3(0.95, 0.90, 0.62), vec3(0.72, 0.22, 0.28), tipBand);
        rough = 0.26;
    } else {
        vec3 shaftCol = mix(vec3(0.74, 0.69, 0.56), vec3(0.86, 0.82, 0.70), q.id);
        vec3 tipCol = mix(vec3(0.055, 0.042, 0.032), vec3(0.11, 0.082, 0.058), barbRings * 0.5 + q.id * 0.5);
        col = mix(shaftCol, tipCol, tipBand);
        col *= mix(vec3(0.62, 0.56, 0.48), vec3(1.0), rootTint);
        rough = mix(0.20, 0.36 + 0.08 * barbRings, tipBand);
    }
    float nl1 = max(dot(N, L1), 0.0);
    float nl2 = max(dot(N, L2), 0.0);
    vec3 H1 = normalize(L1 + V);
    vec3 H2 = normalize(L2 + V);
    float specPow = mix(42.0, 12.0, rough);
    float fres = 0.045 + 0.955 * pow(clamp(1.0 - max(dot(N, V), 0.0), 0.0, 1.0), 5.0);
    float sp1 = pow(max(dot(N, H1), 0.0), specPow) * (0.28 + 0.65 * fres) * nl1;
    float sp2 = pow(max(dot(N, H2), 0.0), specPow) * (0.22 + 0.50 * fres) * nl2;
    float backLit1 = pow(clamp(dot(V, -L1), 0.0, 1.0), 3.0) * (1.0 - tipBand) * 0.28;
    float backLit2 = pow(clamp(dot(V, -L2), 0.0, 1.0), 3.0) * (1.0 - tipBand) * 0.16;
    vec3 sssCol = (s.colorMode == 1) ? vec3(0.72) : vec3(0.92, 0.84, 0.64);
    float furOcc = mix(0.18, 1.0, smoothstep(0.08, 0.42, q.u));
    vec3 lit = col * (C1 * nl1 * sh1 * 0.85 + C2 * nl2 * sh2 * 0.70 + amb * 0.95 * furOcc)
             + vec3(1.0) * (C1 * sp1 * sh1 + C2 * sp2 * sh2)
             + sssCol * (C1 * backLit1 * sh1 + C2 * backLit2 * sh2);
    return lit;
}

float quillShadow(vec3 ro, vec3 rd, FurSpec s) {
    float vis = 1.0;
    float t = 0.015;
    for (mediump int i = 0; i < 14; i++) {
        vec3 p = ro + rd * t;
        float db = furBaseSDF(p, s);
        if (db < 0.0) return 0.0;
        if (db > s.quillLength * 1.15) break;
        float dq = evalQuills(p, s).d;
        vis = min(vis, clamp(10.0 * dq / max(t, 0.02), 0.0, 1.0));
        if (vis < 0.04) return 0.04;
        t += clamp(min(db, dq), 0.012, 0.07);
    }
    return vis;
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
        L1 = normalize(vec3(0.62, 0.74, 0.58));
        C1 = vec3(1.68, 1.60, 1.48);
        L2 = normalize(vec3(-0.72, 0.38, -0.58));
        C2 = vec3(0.58, 0.64, 0.74);
        amb = vec3(0.20, 0.21, 0.23);
    }
}

vec3 studioBackdrop(vec3 ro, vec3 rd, FurSpec s) {
    if (uBgColor.x >= 0.0) return uBgColor;
    float g = clamp(rd.y * 0.5 + 0.5, 0.0, 1.0);
    vec3 sky = mix(vec3(0.17, 0.18, 0.19), vec3(0.29, 0.30, 0.33), smoothstep(0.25, 0.9, g));
    if (rd.y < -0.001) {
        float tf = (-0.56 - ro.y) / rd.y;
        if (tf > 0.0 && tf < 18.0) {
            vec3 fp = ro + rd * tf;
            float r2 = dot(fp.xz, fp.xz);
            float sh = 1.0 - 0.52 * exp(-r2 * 1.15);
            vec3 flr = vec3(0.21, 0.205, 0.20) * sh;
            return mix(sky, flr, exp(-tf * 0.14));
        }
    }
    return sky;
}

vec3 furRender(inout GalleryState invocation, vec3 ro, vec3 rd, FurSpec s) {
    vec3 bg = studioBackdrop(ro, rd, s);
    float bRad = 0.96 + max(s.quillLength, s.furHeight) * 1.15;
    float b = dot(ro, rd);
    float c = dot(ro, ro) - bRad * bRad;
    float disc = b * b - c;
    if (disc < 0.0) return bg;
    float tNear = max(0.0, -b - sqrt(disc));
    float tFar = -b + sqrt(disc);
    if (tFar <= 0.0) return bg;
    float tSolid = tFar + 1.0;
    mediump int hitType = 0;
    QuillHit bestQ;
    bestQ.d = 1e4; bestQ.u = 0.0; bestQ.id = 0.0; bestQ.axis = vec3(0, 1, 0);
    float t = tNear;
    mediump int traceSteps = 0;
    for (mediump int i = 0; i < 84; i++) {
        traceSteps = i;
        vec3 p = ro + rd * t;
        float dEnv = furOuterBound(p, s);
        if (dEnv > 0.02) {
            t += dEnv * 0.90;
            if (t > tFar) break;
            continue;
        }
        float dSkin = furBaseSDF(p, s);
        QuillHit qh = evalQuills(p, s);
        float d = min(dSkin, qh.d);
        if (d < 0.0012) {
            tSolid = t;
            if (qh.d <= dSkin + 0.0005) {
                hitType = 1;
                bestQ = qh;
            } else {
                hitType = 2;
            }
            break;
        }
        t += clamp(d * 0.65, 0.0022, 0.038);
        if (t > tFar) break;
    }
    vec3 L1, C1, L2, C2, amb;
    getLights(s.lightMode, L1, C1, L2, C2, amb);
    vec3 accum = vec3(0.0);
    float trans = 1.0;
    float furMax = s.furHeight * 1.12;
    float tStop = min(tSolid, tFar);
    float tF = tNear;
    bool inFur = false;
    for (mediump int i = 0; i < 36; i++) {
        float d = furBaseSDF(ro + rd * tF, s) - furMax;
        if (d < 0.002) { inFur = true; break; }
        tF += max(d * 0.85, 0.006);
        if (tF >= tStop) break;
    }
    if (inFur && tF < tStop) {
        float jitter = hash12(invocation.galleryPixel.xy + fract(uTime) * 19.0);
        float stepF = clamp(s.furHeight / 34.0, 0.0022, 0.0055);
        tF += jitter * stepF;
        for (mediump int i = 0; i < 64; i++) {
            if (trans < 0.02 || tF >= tStop) break;
            vec3 p = ro + rd * tF;
            float dBase = furBaseSDF(p, s);
            if (dBase <= 0.0) break;
            if (dBase > furMax) {
                tF += max((dBase - furMax) * 0.75, stepF * 1.5);
                continue;
            }
            float hNorm = clamp(dBase / max(s.furHeight, 1e-4), 0.0, 1.0);
            vec3 n = baseNormal(p, s);
            vec3 T, alb;
            float rough;
            mediump int compId;
            vec4 samp = furSample(p, n, dBase, hNorm, s, T, alb, rough, compId);
            if (samp.a > 0.005) {
                float selfDepth = (1.0 - hNorm) * s.density;
                float nDotL1 = dot(n, L1);
                float sh1 = exp(-1.85 * selfDepth / max(0.30, nDotL1 + 0.35)) * smoothstep(-0.22, 0.25, nDotL1);
                float sh2 = exp(-1.35 * selfDepth) * smoothstep(-0.30, 0.35, dot(n, L2));
                float rimScat = smoothstep(0.35, 0.95, hNorm) * (1.0 - 0.55 * selfDepth);
                vec3 lit = furShadeFibre(T, n, L1, -rd, alb, rough, sh1, rimScat, compId) * C1
                         + furShadeFibre(T, n, L2, -rd, alb, rough, sh2, rimScat * 0.5, compId) * C2
                         + alb * amb * mix(0.42, 1.0, hNorm);
                if (uDebugMode == 1) lit = T * 0.5 + 0.5;
                else if (uDebugMode == 2) lit = compId == 2 ? vec3(0.86, 0.56, 0.18) : vec3(0.16, 0.52, 0.68);
                else if (uDebugMode == 3) lit = vec3(float(traceSteps) / 84.0, hNorm, 0.25);
                float sigmaT = samp.a * 34.0 * (0.135 / max(s.furHeight, 0.04));
                float alpha = 1.0 - exp(-sigmaT * stepF);
                accum += trans * alpha * lit;
                trans *= (1.0 - alpha);
            }
            tF += stepF;
        }
    }
    if (hitType == 1 && trans > 0.01) {
        vec3 pHit = ro + rd * tSolid;
        vec3 qN = quillNormal(pHit, s);
        float sh1 = quillShadow(pHit + qN * 0.003, L1, s);
        float sh2 = mix(0.35, 1.0, quillShadow(pHit + qN * 0.003, L2, s));
        vec3 qLit = shadeQuill(pHit, qN, -rd, bestQ, s, L1, C1, L2, C2, amb, sh1, sh2);
        if (uDebugMode == 1) qLit = qN * 0.5 + 0.5;
        else if (uDebugMode == 2) qLit = vec3(0.95, 0.90, 0.55);
        else if (uDebugMode == 3) qLit = vec3(float(traceSteps) / 84.0, bestQ.u, 0.85);
        accum += trans * qLit;
        trans = 0.0;
    } else if (hitType == 2 && trans > 0.01) {
        vec3 pHit = ro + rd * tSolid;
        vec3 n = baseNormal(pHit, s);
        vec3 skinCol = (s.colorMode == 1) ? vec3(0.16)
                     : (s.colorMode == 2) ? vec3(0.18, 0.19, 0.22)
                     : vec3(0.045, 0.038, 0.032);
        float nl1 = max(dot(n, L1), 0.0);
        float nl2 = max(dot(n, L2), 0.0);
        vec3 sLit = skinCol * (C1 * nl1 * 0.35 + C2 * nl2 * 0.30 + amb * 0.45);
        accum += trans * sLit;
        trans = 0.0;
    }
    return accum + trans * bg;
}

void galleryMain(inout GalleryState invocation) {
    vec2 res = max(uResolution, vec2(1.0));
    vec2 uv = (invocation.galleryPixel.xy - 0.5 * res) / res.y;
    vec3 camPos = length(uCamPos) > 1e-4 ? uCamPos : vec3(0.62, 0.44, 2.55);
    vec3 target = uCamTarget;
    float fov = uCamFov > 1.0 ? uCamFov : 35.0;
    camPos = galleryEye(camPos, target); vec3 fwd = normalize(target - camPos);
    vec3 right = normalize(cross(fwd, vec3(0.0, 1.0, 0.0)));
    vec3 up = cross(right, fwd);
    float f = 0.5 / tan(radians(fov) * 0.5);
    vec3 rd = normalize(fwd * f + right * uv.x + up * uv.y);
    FurSpec s = furSpecDefault();
    vec3 col = furRender(invocation, camPos, rd, s);
    if (uDebugMode == 0) {
        col = col / (col + vec3(0.88)) * 1.12;
        col = pow(clamp(col, 0.0, 1.0), vec3(1.0 / 2.2));
    }
    invocation.fragColor = vec4(col, 1.0);
}

void fragment() {
    GalleryState invocation;
    invocation.galleryPixel = vec4(vec2(FRAGCOORD.x, uResolution.y - FRAGCOORD.y), 0., 1.);
    galleryMain(invocation);
    COLOR = invocation.fragColor;
}
