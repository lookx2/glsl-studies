shader_type canvas_item;

render_mode unshaded, blend_disabled;

// Source: fibres/lib/07_carbon_fibre_tow.glsl. See THIRD_PARTY_NOTICES.txt.

#include "res://shaders/gallery_view.gdshaderinc"

uniform vec2 uResolution;

uniform vec3 uCamPos = vec3(0.3, 1.05, 3.45);

uniform vec3 uCamTarget = vec3(0.08, 0, 0);

uniform float uCamFov = 35.0;

uniform mediump int uLightPreset;

uniform vec3 uLightDir;

uniform float uInternalLight = 0.3;

uniform float uExposure;

uniform mediump int uLightMask = 7;

uniform float uSeed;

uniform mediump int uDebugMode;

const float local_PI = 3.14159265359;

const float local_TAU = 6.28318530718;

const mediump int NUM_SPLITS = 38;

struct LightRig {
    vec3 keyDir; vec3 keyCol;
    vec3 fillDir; vec3 fillCol;
    vec3 rimDir; vec3 rimCol;
};

struct GalleryState {
    vec4 galleryPixel;
    vec4 fragColor;
};

float hash11(float p) {
    p = fract(p * 0.1031);
    p *= p + 33.33;
    p *= p + p;
    return fract(p);
}

void towSpine(float x, out vec3 c, out vec3 T, out vec3 B, out vec3 N) {
    float u = clamp((x + 1.10) / 2.05, 0.0, 1.0);
    float y = 0.14 * sin(x * 1.65 + 0.35) - 0.05 * x;
    float z = 0.11 * cos(x * 1.45 - 0.25) - 0.04;
    float dy = 0.14 * 1.65 * cos(x * 1.65 + 0.35) - 0.05;
    float dz = -0.11 * 1.45 * sin(x * 1.45 - 0.25);
    c = vec3(float(x), float(y), float(z));
    T = normalize(vec3(1.0, dy, dz));
    float twist = -0.58 + u * 1.65 + 0.12 * sin(u * local_PI * 2.0 + uSeed);
    vec3 up0 = vec3(0.0, 1.0, 0.0);
    vec3 b0 = normalize(cross(T, up0));
    vec3 n0 = cross(b0, T);
    float ct = cos(twist), st = sin(twist);
    B = b0 * ct + n0 * st;
    N = -b0 * st + n0 * ct;
}

float subBundleDist(vec2 wh, float halfW, float halfH) {
    vec2 q = abs(wh) - vec2(max(halfW - halfH, 0.0), 0.0);
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - halfH;
}

float towSDF(vec3 p, out vec3 outTan, out float outSubId, out float outCrevice, out float outFilamentCoord) {
    float xClamped = clamp(p.x, -1.12, 0.72);
    vec3 c, T, B, N;
    towSpine(xClamped, c, T, B, N);
    vec3 dVec = p - c;
    float dx = p.x - xClamped;
    float w = dot(dVec, B);
    float h = dot(dVec, N);
    float u = clamp((xClamped + 1.12) / 1.84, 0.0, 1.0);
    float countVar = 1.0 + 0.16 * sin(u * 7.5 + uSeed * 3.1) + 0.08 * cos(u * 13.0);
    float splay = smoothstep(0.50, 1.0, u);
    float splay2 = splay * splay;
    float bestD = 1e5;
    float secondD = 1e5;
    float bestId = 0.0;
    float bestFil = 0.0;
    vec3 bestTan = T;
    const float OFF[5] = float[5](-0.19, -0.095, 0.0, 0.092, 0.185);
    const float WID[5] = float[5](0.044, 0.052, 0.058, 0.048, 0.042);
    const float THK[5] = float[5](0.017, 0.021, 0.023, 0.019, 0.016);
    const float FAN_W[5] = float[5](-0.22, -0.10, 0.01, 0.11, 0.24);
    const float FAN_H[5] = float[5]( 0.08, -0.05, 0.03, -0.07, 0.06);
    const float END_U[5] = float[5]( 0.88, 0.96, 1.00, 0.93, 0.85);
    for (mediump int i = 0; i < 5; i++) {
        float fi = float(i);
        float jitter = (hash11(fi * 7.3 + uSeed * 11.7) - 0.5) * 0.025;
        float wCenter = OFF[i] * countVar + FAN_W[i] * splay2 + jitter * splay;
        float hCenter = FAN_H[i] * splay2 + 0.012 * sin(u * 5.0 + fi * 1.9);
        float tipFade = smoothstep(END_U[i], END_U[i] - 0.22, u);
        float hw = WID[i] * countVar * mix(0.62, 1.0, tipFade);
        float hh = THK[i] * mix(0.45, 1.0, tipFade);
        float xEnd = mix(-1.12, 0.72, END_U[i]);
        float endCap = max(p.x - xEnd, -1.12 - p.x);
        vec2 localWH = vec2(w - wCenter, h - hCenter);
        float d2 = subBundleDist(localWH, hw, hh);
        float dSub = (endCap > 0.0) ? length(vec2(max(d2, 0.0), endCap)) : max(d2, endCap);
        float filCoord = localWH.x * 260.0 + fi * 37.0 + sin(u * 6.0 + fi) * 2.0;
        float micro = sin(filCoord) * 0.0009 + sin(filCoord * 2.13 + 1.3) * 0.00045;
        dSub += micro;
        float dSplay = 2.0 * splay * (1.0 / 0.92);
        vec3 subTan = normalize(T + B * (FAN_W[i] * dSplay * 0.55) + N * (FAN_H[i] * dSplay * 0.55));
        if (dSub < bestD) {
            secondD = bestD;
            bestD = dSub;
            bestId = fi;
            bestFil = filCoord;
            bestTan = subTan;
        } else if (dSub < secondD) {
            secondD = dSub;
        }
    }
    float dClamp = 1e5;
    {
        vec3 c0, T0, B0, N0;
        towSpine(-1.05, c0, T0, B0, N0);
        vec3 q0 = p - c0;
        float lx = dot(q0, T0);
        float lw = dot(q0, B0);
        float lh = dot(q0, N0);
        float dBand = max(abs(lx) - 0.075, subBundleDist(vec2(lw, lh), 0.245, 0.042));
        dClamp = dBand;
        if (dClamp < bestD) {
            bestD = dClamp;
            bestId = 9.0;
            bestTan = B0;
        }
    }
    outTan = bestTan;
    outSubId = bestId;
    outCrevice = smoothstep(0.0, 0.032, secondD - bestD);
    outFilamentCoord = bestFil;
    return bestD;
}

float towSDFOnly(vec3 p) {
    vec3 t; float id, cr, fc;
    return towSDF(p, t, id, cr, fc);
}

vec3 towNormal(vec3 p) {
    vec2 e = vec2(0.0014, -0.0014);
    return normalize(
        e.xyy * towSDFOnly(p + e.xyy) +
        e.yyx * towSDFOnly(p + e.yyx) +
        e.yxy * towSDFOnly(p + e.yxy) +
        e.xxx * towSDFOnly(p + e.xxx)
    );
}

vec3 hash31(float p) {
    vec3 p3 = fract(vec3(p) * vec3(0.1031, 0.1030, 0.0973));
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.xxy + p3.yzz) * p3.zyx);
}

vec3 evalSplitFilament(mediump int id, float s, float seed, out vec3 tangent, out float rad) {
    float fid = float(id);
    vec3 r1 = hash31(fid * 3.17 + seed * 17.3 + 1.9);
    vec3 r2 = hash31(fid * 7.41 + seed * 23.1 + 5.3);
    mediump int sub = id % 5;
    const float OFF[5] = float[5](-0.19, -0.095, 0.0, 0.092, 0.185);
    const float FAN_W[5] = float[5](-0.22, -0.10, 0.01, 0.11, 0.24);
    const float FAN_H[5] = float[5]( 0.08, -0.05, 0.03, -0.07, 0.06);
    bool isStray = (id < 8);
    float xStart = isStray ? mix(-0.65, 0.05, r1.x) : mix(0.10, 0.45, r1.x);
    float len = isStray ? mix(0.55, 0.95, r1.y) : mix(0.58, 0.98, r1.y);
    vec3 c0, T0, B0, N0;
    towSpine(xStart, c0, T0, B0, N0);
    float u0 = clamp((xStart + 1.12) / 1.84, 0.0, 1.0);
    float sp0 = smoothstep(0.50, 1.0, u0);
    float w0 = OFF[sub] + FAN_W[sub] * sp0 * sp0 + (r1.z - 0.5) * 0.055;
    float h0 = FAN_H[sub] * sp0 * sp0 + (r2.x - 0.5) * 0.022;
    vec3 p0 = c0 + B0 * w0 + N0 * h0;
    float xMid = min(xStart + len * 0.48, 0.72);
    vec3 cM, TM, BM, NM;
    towSpine(xMid, cM, TM, BM, NM);
    float peelW = (r2.y - 0.5) * (isStray ? 0.18 : 0.34) + FAN_W[sub] * 0.45;
    float peelH = (r2.z - 0.5) * (isStray ? 0.12 : 0.24) + FAN_H[sub] * 0.45;
    vec3 p1 = p0 + T0 * (len * 0.48) + BM * (peelW * 0.35) + NM * (peelH * 0.35);
    vec3 p2 = p0 + normalize(TM + BM * (peelW * 0.55) + NM * (peelH * 0.55)) * len
            + vec3(0.0, (r1.z - 0.5) * 0.08, (r2.x - 0.5) * 0.08);
    float om = 1.0 - s;
    vec3 pos = om * om * p0 + 2.0 * om * s * p1 + s * s * p2;
    vec3 dpos = 2.0 * om * (p1 - p0) + 2.0 * s * (p2 - p1);
    tangent = normalize(dpos + vec3(1e-6));
    float rBase = isStray ? 0.0028 : mix(0.0038, 0.0020, r2.z);
    rad = rBase * mix(1.0, 0.42, s * s);
    return pos;
}

vec3 raySegClosest(vec3 ro, vec3 rd, vec3 a, vec3 b) {
    vec3 ab = b - a;
    vec3 ao = ro - a;
    float ab2 = dot(ab, ab);
    float rdab = dot(rd, ab);
    float rdao = dot(rd, ao);
    float abao = dot(ab, ao);
    float denom = max(ab2 - rdab * rdab, 1e-8);
    float u = clamp((abao - rdab * rdao) / denom, 0.0, 1.0);
    float t = max(u * rdab - rdao, 0.0);
    u = clamp((abao + t * rdab) / max(ab2, 1e-8), 0.0, 1.0);
    vec3 diff = (ro + rd * t) - (a + ab * u);
    return vec3(length(diff), t, u);
}

float fibreCoverage(float dist, float rad, float pxWorld) {
    float halfW = max(rad, 0.55 * pxWorld);
    float edge = smoothstep(halfW + 0.65 * pxWorld, halfW - 0.65 * pxWorld, dist);
    float thin = clamp((2.0 * rad) / max(pxWorld, 1e-5), 0.0, 1.0);
    return edge * pow(thin, 0.78);
}

LightRig getLightRig() {
    LightRig rig;
    float mKey = ((uLightMask & 1) != 0) ? 1.0 : 0.0;
    float mFill = ((uLightMask & 2) != 0) ? 1.0 : 0.0;
    float mRim = ((uLightMask & 4) != 0) ? 1.0 : 0.0;
    float rimBoost = clamp(uInternalLight, 0.0, 2.0);
    if (uLightPreset == 1) {
        rig.keyDir = normalize(vec3(0.28, 0.62, 0.73));
        rig.keyCol = vec3(1.00, 0.98, 0.96) * 3.6 * mKey;
        rig.fillDir = normalize(vec3(-0.68, 0.32, 0.66));
        rig.fillCol = vec3(0.55, 0.68, 0.88) * 0.55 * mFill;
        rig.rimDir = normalize(vec3(0.0, 0.2, -1.0));
        rig.rimCol = vec3(0.0);
    } else if (uLightPreset == 2) {
        rig.keyDir = normalize(vec3(0.94, 0.24, 0.24));
        rig.keyCol = vec3(1.00, 0.94, 0.86) * 4.2 * mKey;
        rig.fillDir = normalize(vec3(-0.75, 0.35, 0.55));
        rig.fillCol = vec3(0.42, 0.56, 0.78) * 0.35 * mFill;
        rig.rimDir = normalize(vec3(-0.88, 0.22, -0.42));
        rig.rimCol = vec3(0.85, 0.92, 1.00) * 0.65 * mRim;
    } else if (uLightPreset == 3) {
        rig.keyDir = normalize(vec3(-0.20, 0.42, -0.88));
        rig.keyCol = vec3(0.95, 0.98, 1.00) * (3.8 + 1.4 * rimBoost) * mKey;
        rig.fillDir = normalize(vec3(0.35, 0.35, 0.86));
        rig.fillCol = vec3(0.45, 0.56, 0.72) * 0.30 * mFill;
        rig.rimDir = normalize(vec3(0.42, -0.25, -0.87));
        rig.rimCol = vec3(0.92, 0.95, 1.00) * (1.8 + 0.9 * rimBoost) * mRim;
    } else if (uLightPreset == 4) {
        vec3 ld = length(uLightDir) > 0.01 ? normalize(uLightDir) : normalize(vec3(0.35, 0.6, 0.7));
        rig.keyDir = ld;
        rig.keyCol = vec3(1.00, 0.98, 0.96) * 3.8 * mKey;
        rig.fillDir = normalize(vec3(-ld.x, 0.38, 0.58));
        rig.fillCol = vec3(0.50, 0.64, 0.86) * 0.45 * mFill;
        rig.rimDir = normalize(vec3(-ld.x * 0.5, 0.35, -0.85));
        rig.rimCol = vec3(0.90, 0.95, 1.00) * (1.4 * rimBoost) * mRim;
    } else {
        rig.keyDir = normalize(vec3(0.38, 0.66, 0.64));
        rig.keyCol = vec3(1.00, 0.97, 0.94) * 3.5 * mKey;
        rig.fillDir = normalize(vec3(-0.72, 0.25, 0.64));
        rig.fillCol = vec3(0.48, 0.62, 0.86) * 0.48 * mFill;
        rig.rimDir = normalize(vec3(-0.32, 0.48, -0.82));
        rig.rimCol = vec3(0.88, 0.94, 1.00) * (2.2 + 1.2 * rimBoost) * mRim;
    }
    return rig;
}

float softShadowTow(vec3 p, vec3 L) {
    float t = 0.014;
    float res = 1.0;
    for (mediump int i = 0; i < 18; i++) {
        float d = towSDFOnly(p + L * t);
        if (d < 0.001) return 0.05;
        res = min(res, 12.0 * d / t);
        t += clamp(d, 0.012, 0.12);
        if (t > 1.0) break;
    }
    return clamp(res, 0.05, 1.0);
}

vec3 shadeCarbon(vec3 p, vec3 T, vec3 N, vec3 V, float rough, float filJitter, float ao, bool isCylinder, LightRig rig) {
    vec3 albedo = vec3(0.014, 0.015, 0.017) * (0.85 + 0.30 * filJitter);
    vec3 F0 = vec3(0.17, 0.185, 0.21);
    vec3 col = vec3(0.0);
    for (mediump int i = 0; i < 3; i++) {
        vec3 L = (i == 0) ? rig.keyDir : (i == 1 ? rig.fillDir : rig.rimDir);
        vec3 lc = (i == 0) ? rig.keyCol : (i == 1 ? rig.fillCol : rig.rimCol);
        if (dot(lc, lc) < 1e-6) continue;
        float sh = (i == 0) ? softShadowTow(p + N * 0.004, L) : 1.0;
        vec3 H = normalize(L + V);
        float th = dot(T, H);
        float sinTH = sqrt(max(1.0 - th * th, 0.0));
        float beta1 = rough * (0.85 + 0.30 * filJitter);
        float beta2 = beta1 * 2.6;
        float lobe1 = exp(-0.5 * (th * th) / (beta1 * beta1)) / (beta1 * 2.5066);
        float lobe2 = exp(-0.5 * (th * th) / (beta2 * beta2)) / (beta2 * 2.5066);
        float geom = 1.0;
        float fresnelDot = max(dot(H, V), 0.0);
        if (isCylinder) {
            float cI = sqrt(max(1.0 - dot(L, T) * dot(L, T), 0.0));
            geom = cI;
            fresnelDot = max(dot(L, H), 0.0);
        } else {
            float nl = max(dot(N, L), 0.0);
            float wrapNL = clamp((dot(N, L) + 0.22) / 1.22, 0.0, 1.0);
            geom = mix(nl, wrapNL, 0.45);
        }
        vec3 F = F0 + (1.0 - F0) * pow(1.0 - fresnelDot, 5.0);
        vec3 spec = F * (0.48 * lobe1 + 0.16 * lobe2) * geom * (0.78 + 0.44 * filJitter) * (isCylinder ? 0.55 : 1.0);
        vec3 diff = albedo * geom * 0.32;
        col += (diff + spec) * lc * sh * ao;
    }
    float nv = isCylinder ? sqrt(max(1.0 - dot(V, T) * dot(V, T), 0.0)) : max(dot(N, V), 0.02);
    vec3 envF = F0 + (1.0 - F0) * pow(1.0 - nv, 4.0);
    col += envF * vec3(0.018, 0.022, 0.028) * ao;
    return col;
}

vec3 shadeClamp(vec3 p, vec3 N, vec3 V, LightRig rig) {
    vec3 albedo = vec3(0.022, 0.024, 0.028);
    vec3 col = vec3(0.0);
    for (mediump int i = 0; i < 3; i++) {
        vec3 L = (i == 0) ? rig.keyDir : (i == 1 ? rig.fillDir : rig.rimDir);
        vec3 lc = (i == 0) ? rig.keyCol : (i == 1 ? rig.fillCol : rig.rimCol);
        if (dot(lc, lc) < 1e-6) continue;
        float nl = max(dot(N, L), 0.0);
        vec3 H = normalize(L + V);
        float spec = pow(max(dot(N, H), 0.0), 28.0) * 0.06 * nl;
        col += (albedo * (nl / local_PI) + vec3(spec)) * lc;
    }
    return col;
}

vec3 acesToneMap(vec3 x) {
    const float a = 2.51, b = 0.03, c = 2.43, d = 0.59, e = 0.14;
    return clamp((x * (a * x + b)) / (x * (c * x + d) + e), 0.0, 1.0);
}

void galleryMain(inout GalleryState invocation) {
    vec2 uv = (invocation.galleryPixel.xy - 0.5 * uResolution) / max(uResolution.y, 1.0);
    vec3 ro = uCamPos;
    ro = galleryEye(ro, uCamTarget); vec3 fw = normalize(uCamTarget - ro);
    vec3 rt = normalize(cross(fw, vec3(0.0, 1.0, 0.0)));
    vec3 up = cross(rt, fw);
    float fovRad = radians(uCamFov > 1.0 ? uCamFov : 35.0);
    float fLen = 0.5 / tan(0.5 * fovRad);
    vec3 rd = normalize(fw * fLen + rt * uv.x + up * uv.y);
    float pxScale = (2.0 * tan(0.5 * fovRad)) / max(uResolution.y, 1.0);
    LightRig rig = getLightRig();
    vec3 bg = mix(vec3(0.022, 0.025, 0.031), vec3(0.044, 0.049, 0.058), clamp(uv.y + 0.5, 0.0, 1.0));
    bg *= clamp(1.0 - 0.22 * dot(uv, uv), 0.65, 1.0);
    float tTow = 1e5;
    bool hitTow = false;
    vec3 towCol = bg;
    vec3 bestTan = vec3(0.0);
    float bestId = 0.0;
    float bestCrev = 1.0;
    {
        vec3 oc = ro - vec3(-0.05, 0.0, 0.0);
        float b = dot(oc, rd);
        float c = dot(oc, oc) - 1.55 * 1.55;
        float disc = b * b - c;
        if (disc > 0.0) {
            float t = max(0.01, -b - sqrt(disc));
            float tMax = -b + sqrt(disc);
            for (mediump int i = 0; i < 88; i++) {
                vec3 p = ro + rd * t;
                float d = towSDFOnly(p);
                if (d < 0.00055) {
                    tTow = t;
                    hitTow = true;
                    break;
                }
                t += d * 0.86;
                if (t > tMax) break;
            }
        }
    }
    if (hitTow) {
        vec3 pHit = ro + rd * tTow;
        vec3 T; float subId, crev, filCoord;
        towSDF(pHit, T, subId, crev, filCoord);
        vec3 N = towNormal(pHit);
        if (subId > 8.0) {
            towCol = shadeClamp(pHit, N, -rd, rig);
            bestTan = N;
            bestId = 0.08;
        } else {
            float fIdx = floor(filCoord * 0.35);
            float fJit = hash11(fIdx * 1.73 + subId * 19.1 + uSeed * 5.3);
            vec3 B = normalize(cross(T, N));
            vec3 Tmicro = normalize(T + B * ((fJit - 0.5) * 0.06));
            float ao = mix(0.28, 1.0, crev);
            towCol = shadeCarbon(pHit, Tmicro, N, -rd, 0.115, fJit, ao, false, rig);
            bestTan = Tmicro;
            bestId = 0.20 + 0.12 * subId;
            bestCrev = crev;
        }
    }
    vec3 accumCol = vec3(0.0);
    float accumAlpha = 0.0;
    float bestT = tTow;
    {
        vec3 oc = ro - vec3(0.42, 0.0, 0.0);
        float b = dot(oc, rd);
        float c = dot(oc, oc) - 1.35 * 1.35;
        if (b * b - c > 0.0) {
            vec3 V = -rd;
            for (mediump int i = 0; i < NUM_SPLITS; i++) {
                vec3 tPrev; float rPrev;
                vec3 pPrev = evalSplitFilament(i, 0.0, uSeed, tPrev, rPrev);
                float bestD = 1e5, bestTSeg = 1e5, bestRad = rPrev;
                vec3 bestTDir = tPrev;
                for (mediump int seg = 1; seg <= 4; seg++) {
                    float s1 = float(seg) * 0.25;
                    vec3 tCur; float rCur;
                    vec3 pCur = evalSplitFilament(i, s1, uSeed, tCur, rCur);
                    vec3 res = raySegClosest(ro, rd, pPrev, pCur);
                    if (res.x < bestD) {
                        bestD = res.x;
                        bestTSeg = res.y;
                        bestTDir = normalize(mix(tPrev, tCur, res.z));
                        bestRad = mix(rPrev, rCur, res.z);
                    }
                    pPrev = pCur; tPrev = tCur; rPrev = rCur;
                }
                if (bestTSeg < tTow + 0.008) {
                    float pxW = bestTSeg * pxScale;
                    float cov = fibreCoverage(bestD, bestRad, pxW);
                    if (cov > 0.006) {
                        vec3 pF = ro + rd * bestTSeg;
                        float jit = hash11(float(i) * 4.31 + uSeed * 9.7);
                        vec3 fCol = shadeCarbon(pF, bestTDir, V, V, 0.105, jit, 1.0, true, rig);
                        float w = cov * (1.0 - accumAlpha);
                        accumCol += fCol * w;
                        accumAlpha = clamp(accumAlpha + w, 0.0, 1.0);
                        if (bestTSeg < bestT && cov > 0.22) {
                            bestT = bestTSeg;
                            bestTan = bestTDir;
                            bestId = 0.72 + 0.26 * jit;
                        }
                    }
                }
            }
        }
    }
    vec3 col = towCol * (1.0 - accumAlpha) + accumCol;
    if (uDebugMode == 1) {
        vec3 nVis = (bestT < 1e4) ? bestTan * 0.5 + 0.5 : vec3(0.05);
        invocation.fragColor = vec4(nVis, 1.0);
        return;
    } else if (uDebugMode == 2) {
        vec3 idCol = bestId > 0.0 ? 0.5 + 0.45 * cos(local_TAU * (bestId + vec3(0.0, 0.33, 0.67))) : vec3(0.04);
        invocation.fragColor = vec4(idCol, 1.0);
        return;
    } else if (uDebugMode == 3) {
        vec3 dbg = hitTow ? vec3(bestCrev, accumAlpha, 0.25) : vec3(0.0, accumAlpha, 0.05);
        invocation.fragColor = vec4(dbg, 1.0);
        return;
    }
    float expScale = uExposure > 0.05 ? uExposure : 1.0;
    col = acesToneMap(max(col * expScale, 0.0));
    col = pow(col, vec3(1.0 / 2.2));
    invocation.fragColor = vec4(col, 1.0);
}

void fragment() {
    GalleryState invocation;
    invocation.galleryPixel = vec4(vec2(FRAGCOORD.x, uResolution.y - FRAGCOORD.y), 0., 1.);
    galleryMain(invocation);
    COLOR = invocation.fragColor;
}
