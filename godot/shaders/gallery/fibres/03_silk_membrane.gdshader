shader_type canvas_item;

render_mode unshaded, blend_disabled;

// Source: fibres/lib/03_silk_membrane.glsl. See THIRD_PARTY_NOTICES.txt.

#include "res://shaders/gallery_view.gdshaderinc"

uniform vec2 uResolution;

uniform vec3 uCamPos = vec3(0.25, 0.32, 2.45);

uniform vec3 uCamTarget = vec3(0, 0, 0);

uniform float uCamFov = 36.0;

uniform mediump int uLightPreset;

uniform vec3 uLightDir;

uniform float uInternalLight = 0.85;

uniform float uExposure;

uniform mediump int uLightMask = 7;

uniform float uSeed;

uniform mediump int uDebugMode;

const float local_PI = 3.14159265359;

const float local_TAU = 6.28318530718;

struct LightRig {
    vec3 keyDir; vec3 keyCol;
    vec3 fillDir; vec3 fillCol;
    vec3 backDir; vec3 backCol;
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

float hash12(vec2 p) {
    vec3 q = fract(vec3(p.xyx) * 0.1031);
    q += dot(q, q.yzx + 33.33);
    return fract((q.x + q.y) * q.z);
}

float vnoise2(vec2 p) {
    vec2 i = floor(p), f = p - i;
    f = f * f * (3.0 - 2.0 * f);
    return mix(
        mix(hash12(i + vec2(0.0, 0.0)), hash12(i + vec2(1.0, 0.0)), f.x),
        mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), f.x),
        f.y
    );
}

float fbm2(vec2 p) {
    float s = 0.0, a = 0.5;
    mat2 rot = mat2(vec2(0.80, -0.60), vec2(0.60, 0.80));
    for (mediump int i = 0; i < 4; i++) {
        s += a * vnoise2(p);
        p = rot * p * 2.04 + vec2(13.1, 7.7);
        a *= 0.5;
    }
    return s;
}

float membraneZ(vec2 uv) {
    float saddle = 0.46 * (uv.x * uv.x - 0.85 * uv.y * uv.y);
    float billow = 0.14 * cos(uv.x * 1.9) * cos(uv.y * 1.9);
    float ripple = 0.025 * sin(uv.x * 5.2 + uv.y * 3.1) * exp(-0.8 * dot(uv, uv));
    return saddle + billow + ripple;
}

vec3 membraneNormal(vec2 uv) {
    float e = 0.004;
    float dzdx = (membraneZ(uv + vec2(e, 0.0)) - membraneZ(uv - vec2(e, 0.0))) / (2.0 * e);
    float dzdy = (membraneZ(uv + vec2(0.0, e)) - membraneZ(uv - vec2(0.0, e))) / (2.0 * e);
    return normalize(vec3(-dzdx, -dzdy, 1.0));
}

float membraneMask(vec2 uv) {
    float bx = abs(uv.x) - (0.50 + 0.36 * uv.y * uv.y);
    float by = abs(uv.y) - (0.40 + 0.34 * uv.x * uv.x);
    float box = max(bx, by);
    float r = length(uv);
    float wave = (fbm2(uv * 3.2 + vec2(uSeed * 2.3)) - 0.5) * 0.03;
    return max(box, r - 0.96) + wave;
}

vec2 boundaryPoint(float a) {
    vec2 d = vec2(cos(a), sin(a));
    float lo = 0.0, hi = 1.2;
    for (mediump int i = 0; i < 10; i++) {
        float m = 0.5 * (lo + hi);
        if (membraneMask(d * m) < 0.0) lo = m; else hi = m;
    }
    return d * lo;
}

float strandLayer(vec2 uv, float angle, float freq, float seed, out vec2 dir2) {
    float ca = cos(angle), sa = sin(angle);
    dir2 = vec2(ca, sa);
    vec2 perp = vec2(-sa, ca);
    float along = dot(uv, dir2);
    float across = dot(uv, perp);
    float wander = (fbm2(vec2(along * 2.2 + seed, across * 1.8 - seed)) - 0.5) * 0.28;
    float phase = (across + wander) * freq;
    float cell = floor(phase);
    float f = fract(phase) - 0.5;
    float h = hash11(cell * 1.91 + seed * 17.3);
    float thick = mix(0.14, 0.34, h);
    float strand = smoothstep(thick, thick * 0.18, abs(f));
    float modLen = 0.65 + 0.35 * vnoise2(vec2(along * 4.5 + cell * 0.7, cell * 1.3));
    return strand * modLen * mix(0.55, 1.0, hash11(cell * 3.37 + seed));
}

void silkFilamentField(vec2 uv, float seed, out float opticalDepth,
                       out vec3 domTangent, out float relief, out float layerId) {
    vec2 d0, d1, d2;
    float s0 = strandLayer(uv, 0.32, 34.0, seed + 1.1, d0);
    float s1 = strandLayer(uv, -0.44, 38.0, seed + 5.7, d1);
    float s2 = strandLayer(uv, 1.28, 52.0, seed + 9.3, d2);
    float micro = fbm2(uv * 22.0 + vec2(seed * 3.1));
    float w1 = exp(-dot(uv - vec2(-0.24, 0.18), uv - vec2(-0.24, 0.18)) / 0.048);
    float w2 = exp(-dot(uv - vec2( 0.30, -0.14), uv - vec2( 0.30, -0.14)) / 0.062);
    float w3 = exp(-dot(uv - vec2(-0.04, -0.34), uv - vec2(-0.04, -0.34)) / 0.032);
    float thinZone = clamp(w1 * 0.92 + w2 * 0.85 + w3 * 0.78, 0.0, 0.95);
    float edgeDist = -membraneMask(uv);
    float rimRib = smoothstep(0.14, 0.0, edgeDist) * 0.65;
    float diagRib = exp(-abs(uv.x * 0.75 - uv.y * 0.66) * 8.0) * 0.38;
    float baseMat = mix(0.52, 0.07, thinZone) + micro * mix(0.28, 0.08, thinZone);
    float strands = (s0 * 0.58 + s1 * 0.54 + s2 * 0.36) * mix(1.0, 0.38, thinZone);
    opticalDepth = clamp(baseMat + strands + rimRib + diagRib, 0.04, 2.4);
    vec2 t2 = normalize(d0 * (s0 + 0.05) + d1 * (s1 + 0.03) + d2 * (s2 * 0.6));
    float e = 0.003;
    float dz = (membraneZ(uv + t2 * e) - membraneZ(uv - t2 * e)) / (2.0 * e);
    domTangent = normalize(vec3(t2.x, t2.y, dz));
    relief = clamp(strands * 0.75 + micro * 0.25, 0.0, 1.0);
    layerId = (s0 >= s1 && s0 >= s2) ? 0.22 : (s1 >= s2 ? 0.55 : 0.84);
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
    return vec3(length((ro + rd * t) - (a + ab * u)), t, u);
}

LightRig getLightRig() {
    LightRig rig;
    float mKey = ((uLightMask & 1) != 0) ? 1.0 : 0.0;
    float mFill = ((uLightMask & 2) != 0) ? 1.0 : 0.0;
    float mBack = ((uLightMask & 4) != 0) ? 1.0 : 0.0;
    float rearBoost = clamp(uInternalLight, 0.0, 2.0);
    if (uLightPreset == 1) {
        rig.keyDir = normalize(vec3(0.32, 0.42, 0.85));
        rig.keyCol = vec3(1.00, 0.95, 0.88) * 3.4 * mKey;
        rig.fillDir = normalize(vec3(-0.65, 0.30, 0.65));
        rig.fillCol = vec3(0.52, 0.62, 0.80) * 0.42 * mFill;
        rig.backDir = normalize(vec3(0.0, 0.1, -1.0));
        rig.backCol = vec3(0.0);
    } else if (uLightPreset == 2) {
        rig.keyDir = normalize(vec3(0.95, 0.24, 0.20));
        rig.keyCol = vec3(1.00, 0.90, 0.76) * 3.8 * mKey;
        rig.fillDir = normalize(vec3(-0.60, 0.35, 0.55));
        rig.fillCol = vec3(0.45, 0.58, 0.82) * 0.28 * mFill;
        rig.backDir = normalize(vec3(-0.85, -0.15, -0.50));
        rig.backCol = vec3(1.00, 0.86, 0.68) * 0.65 * mBack;
    } else if (uLightPreset == 3) {
        rig.keyDir = normalize(vec3(-0.22, -0.18, -0.96));
        rig.keyCol = vec3(1.00, 0.90, 0.74) * (3.4 + 1.2 * rearBoost) * mKey;
        rig.fillDir = normalize(vec3(0.35, 0.45, 0.82));
        rig.fillCol = vec3(0.42, 0.52, 0.72) * 0.18 * mFill;
        rig.backDir = normalize(vec3(0.18, 0.22, -0.96));
        rig.backCol = vec3(1.00, 0.84, 0.60) * (1.8 * rearBoost) * mBack;
    } else if (uLightPreset == 4) {
        vec3 ld = length(uLightDir) > 0.01 ? normalize(uLightDir) : normalize(vec3(0.35, 0.45, 0.8));
        rig.keyDir = ld;
        rig.keyCol = vec3(1.00, 0.94, 0.86) * 3.5 * mKey;
        rig.fillDir = normalize(vec3(-ld.x, 0.35, 0.60));
        rig.fillCol = vec3(0.46, 0.58, 0.78) * 0.32 * mFill;
        rig.backDir = normalize(vec3(-0.12, -0.10, -0.98));
        rig.backCol = vec3(1.00, 0.85, 0.64) * (1.8 * rearBoost) * mBack;
    } else {
        rig.keyDir = normalize(vec3(0.62, 0.48, 0.62));
        rig.keyCol = vec3(1.00, 0.95, 0.88) * 2.4 * mKey;
        rig.fillDir = normalize(vec3(-0.70, 0.30, 0.55));
        rig.fillCol = vec3(0.46, 0.58, 0.80) * 0.32 * mFill;
        rig.backDir = normalize(vec3(-0.16, -0.12, -0.98));
        rig.backCol = vec3(1.00, 0.86, 0.66) * (2.6 + 1.4 * rearBoost) * mBack;
    }
    return rig;
}

float hgPhase(float cosTheta, float g) {
    float g2 = g * g;
    return (1.0 - g2) / max(4.0 * local_PI * pow(max(1.0 + g2 - 2.0 * g * cosTheta, 0.01), 1.5), 1e-4);
}

vec3 shadeMembraneLight(vec3 N, vec3 T, vec3 V, vec3 L, vec3 lCol, float tau, float relief) {
    if (dot(lCol, lCol) < 1e-6) return vec3(0.0);
    vec3 Nf = dot(N, V) >= 0.0 ? N : -N;
    float nlFront = max(dot(Nf, L), 0.0);
    float nlBack = max(dot(-Nf, L), 0.0);
    vec3 silkAlbedo = vec3(0.74, 0.70, 0.62);
    vec3 sigmaT = vec3(0.85, 1.18, 1.72);
    vec3 beerTrans = exp(-sigmaT * tau * 1.25);
    vec3 H = normalize(L + V);
    float th = dot(T, H);
    float sinTH = sqrt(max(1.0 - th * th, 0.0));
    float specAniso = pow(sinTH, 26.0) * 0.30 + pow(sinTH, 90.0) * 0.25;
    float F = 0.045 + 0.955 * pow(1.0 - max(dot(Nf, V), 0.0), 4.0);
    float opaqueFrac = clamp(1.0 - exp(-tau * 1.65), 0.08, 1.0);
    vec3 frontRefl = (silkAlbedo * (nlFront / local_PI) * (0.65 + 0.35 * relief)
                   + vec3(specAniso) * (0.28 + 0.72 * F) * nlFront) * opaqueFrac;
    float phase = hgPhase(dot(-V, L), 0.55) * 0.9 + 0.12;
    vec3 trans = beerTrans * (0.35 + 0.65 * nlBack) * phase * (0.55 + 0.45 * (1.0 - relief * 0.55)) * 0.55;
    float backRim = pow(sinTH, 10.0) * nlBack * exp(-tau * 0.65) * 0.30;
    return (frontRefl + trans * (1.0 + backRim)) * lCol;
}

vec3 acesToneMap(vec3 x) {
    const float a = 2.51, b = 0.03, c = 2.43, d = 0.59, e = 0.14;
    return clamp((x * (a * x + b)) / (x * (c * x + d) + e), 0.0, 1.0);
}

void galleryMain(inout GalleryState invocation) {
    vec2 uvScreen = (invocation.galleryPixel.xy - 0.5 * uResolution) / max(uResolution.y, 1.0);
    vec3 ro = uCamPos;
    ro = galleryEye(ro, uCamTarget); vec3 fw = normalize(uCamTarget - ro);
    vec3 rt = normalize(cross(fw, vec3(0.0, 1.0, 0.0)));
    vec3 up = cross(rt, fw);
    float fovRad = radians(uCamFov > 1.0 ? uCamFov : 36.0);
    float fLen = 0.5 / tan(0.5 * fovRad);
    vec3 rd = normalize(fw * fLen + rt * uvScreen.x + up * uvScreen.y);
    float pxScale = (2.0 * tan(0.5 * fovRad)) / max(uResolution.y, 1.0);
    LightRig rig = getLightRig();
    vec3 V = -rd;
    vec3 bg = mix(vec3(0.012, 0.013, 0.017), vec3(0.024, 0.026, 0.034), clamp(uvScreen.y + 0.5, 0.0, 1.0));
    float rearLampSpot = pow(max(dot(rd, -rig.backDir), 0.0), 18.0) * length(rig.backCol) * 0.04;
    bg += vec3(1.0, 0.88, 0.72) * rearLampSpot;
    float tHit = -1.0;
    vec3 pHit = vec3(0.0);
    {
        float b = dot(ro, rd);
        float c = dot(ro, ro) - 1.45 * 1.45;
        float disc = b * b - c;
        if (disc > 0.0) {
            float tStart = max(0.05, -b - sqrt(disc));
            float tEnd = -b + sqrt(disc);
            float tPrev = tStart;
            float fPrev = (ro + rd * tStart).z - membraneZ((ro + rd * tStart).xy);
            const mediump int STEPS = 72;
            float dt = (tEnd - tStart) / float(STEPS);
            for (mediump int i = 1; i <= STEPS; i++) {
                float tCur = tStart + dt * float(i);
                vec3 pCur = ro + rd * tCur;
                float fCur = pCur.z - membraneZ(pCur.xy);
                if (fPrev * fCur <= 0.0) {
                    float ta = tPrev, tb = tCur, fa = fPrev;
                    for (mediump int k = 0; k < 5; k++) {
                        float tm = 0.5 * (ta + tb);
                        vec3 pm = ro + rd * tm;
                        float fm = pm.z - membraneZ(pm.xy);
                        if (fa * fm <= 0.0) { tb = tm; } else { ta = tm; fa = fm; }
                    }
                    float tCand = 0.5 * (ta + tb);
                    vec3 pCand = ro + rd * tCand;
                    if (membraneMask(pCand.xy) < 0.03) {
                        tHit = tCand;
                        pHit = pCand;
                        break;
                    }
                }
                tPrev = tCur; fPrev = fCur;
            }
        }
    }
    vec3 col = bg;
    float memAlpha = 0.0;
    vec3 dbgTan = vec3(0.0);
    float dbgId = 0.0;
    float dbgTau = 0.0;
    if (tHit > 0.0) {
        float edgeD = membraneMask(pHit.xy);
        float edgeAA = smoothstep(0.025, -0.025, edgeD);
        vec3 N = membraneNormal(pHit.xy);
        float tau, relief, layerId;
        vec3 T;
        silkFilamentField(pHit.xy, uSeed, tau, T, relief, layerId);
        vec3 B = normalize(cross(N, T));
        float rGrad = (fbm2(pHit.xy * 26.0 + vec2(0.05, 0.0)) - fbm2(pHit.xy * 26.0 - vec2(0.05, 0.0)));
        vec3 Np = normalize(N + B * rGrad * 0.45);
        vec3 memCol = shadeMembraneLight(Np, T, V, rig.keyDir, rig.keyCol, tau, relief)
                    + shadeMembraneLight(Np, T, V, rig.fillDir, rig.fillCol, tau, relief)
                    + shadeMembraneLight(Np, T, V, rig.backDir, rig.backCol, tau, relief);
        memAlpha = edgeAA * clamp(1.0 - exp(-tau * 1.95), 0.10, 0.98);
        col = mix(bg, memCol, memAlpha);
        dbgTan = T;
        dbgId = layerId;
        dbgTau = tau;
    }
    vec3 strayAccum = vec3(0.0);
    float strayAlpha = 0.0;
    for (mediump int i = 0; i < 24; i++) {
        float fi = float(i);
        vec3 pA, pB;
        float r = 0.0011;
        if (i < 4) {
            float a = (fi + 0.5) * 0.5 * local_PI + (hash11(fi * 2.3 + uSeed) - 0.5) * 0.08;
            vec2 c2 = boundaryPoint(a);
            pA = vec3(c2, membraneZ(c2));
            vec2 dir = normalize(c2);
            pB = pA + vec3(dir * 0.9, 0.25 * (hash11(fi * 7.7) - 0.3));
            r = 0.0022;
        } else {
            float side = floor(hash11(fi * 3.17 + uSeed * 7.1) * 4.0);
            float a0 = side * 0.5 * local_PI + 0.25 * local_PI + (hash11(fi * 5.71 + uSeed * 3.3) - 0.5) * 1.05;
            float a1 = a0 + (0.22 + 0.30 * hash11(fi * 9.13)) * (hash11(fi * 1.7) > 0.5 ? 1.0 : -1.0);
            vec2 b0 = boundaryPoint(a0), b1 = boundaryPoint(a1);
            pA = vec3(b0, membraneZ(b0));
            pB = vec3(b1, membraneZ(b1));
        }
        vec3 res = raySegClosest(ro, rd, pA, pB);
        if (tHit < 0.0 || res.y < tHit + 0.02) {
            float pxW = res.y * pxScale;
            float halfW = max(r, 0.55 * pxW);
            float cov = smoothstep(halfW + 0.65 * pxW, halfW - 0.65 * pxW, res.x) * pow(clamp(2.0 * r / max(pxW, 1e-5), 0.0, 1.0), 0.75);
            if (cov > 0.004) {
                vec3 tStray = normalize(pB - pA);
                vec3 nS = normalize(cross(tStray, vec3(0.0, 0.0, 1.0)) + vec3(0.0, 0.0, 0.1));
                vec3 sCol = shadeMembraneLight(nS, tStray, V, rig.keyDir, rig.keyCol, 0.18, 0.5)
                          + shadeMembraneLight(nS, tStray, V, rig.fillDir, rig.fillCol, 0.18, 0.5)
                          + shadeMembraneLight(nS, tStray, V, rig.backDir, rig.backCol, 0.15, 0.5);
                float w = cov * (1.0 - strayAlpha);
                strayAccum += sCol * w;
                strayAlpha = clamp(strayAlpha + w, 0.0, 1.0);
                if (dbgId == 0.0 && cov > 0.15) {
                    dbgTan = tStray;
                    dbgId = 0.95;
                    dbgTau = 0.15;
                }
            }
        }
    }
    col = col * (1.0 - strayAlpha) + strayAccum;
    if (uDebugMode == 1) {
        invocation.fragColor = vec4((tHit > 0.0 || strayAlpha > 0.15) ? dbgTan * 0.5 + 0.5 : vec3(0.04), 1.0);
        return;
    } else if (uDebugMode == 2) {
        vec3 idCol = dbgId > 0.0 ? 0.5 + 0.45 * cos(local_TAU * (dbgId + vec3(0.0, 0.33, 0.67))) : vec3(0.04);
        invocation.fragColor = vec4(idCol, 1.0);
        return;
    } else if (uDebugMode == 3) {
        float tv = clamp(dbgTau * 0.55, 0.0, 1.0);
        invocation.fragColor = vec4((tHit > 0.0 || strayAlpha > 0.1) ? vec3(tv, 1.0 - tv, 0.25) : vec3(0.04), 1.0);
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
