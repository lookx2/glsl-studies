shader_type canvas_item;

render_mode unshaded, blend_disabled;

// Source: leaves/lib/07_fern_frond.glsl. See THIRD_PARTY_NOTICES.txt.

#include "res://shaders/gallery_view.gdshaderinc"

uniform vec2 uResolution;

uniform float uTime;

uniform float uWindStrength;

uniform vec3 uWindDirection;

uniform vec3 uWindWaveVector;

uniform vec3 uWindAnchorWorld;

uniform highp uint uWindID;

uniform vec3 uCamPos;

uniform vec3 uCamTarget;

uniform float uCamFov;

uniform mediump int uLightPreset;

uniform vec3 uLightDir;

uniform float uExposure;

uniform mediump int uDebugMode;

const float local_PI = 3.14159265359;

const vec3 fernMin = vec3(-.62,-.24,-1.04);

const vec3 fernMax = vec3(.62,.30,1.06);

const float fernSpan = 1.76;

struct GalleryState {
    vec3 fernAnchor;
    mat3 fernFrame;
    vec2 fernPose;
    vec2 pinnaResponse;
    vec3 fernPadding;
    float fernStep;
    vec4 galleryPixel;
    vec4 fragColor;
};

vec2 boxIntersect(vec3 ro, vec3 rd, vec3 bmin, vec3 bmax) {
    vec3 inv = 1.0 / (rd + vec3(lessThan(abs(rd), vec3(1e-7))) * 1e-7);
    vec3 t0 = (bmin - ro) * inv;
    vec3 t1 = (bmax - ro) * inv;
    vec3 tsm = min(t0, t1);
    vec3 tbg = max(t0, t1);
    return vec2(max(max(tsm.x, tsm.y), tsm.z), min(min(tbg.x, tbg.y), tbg.z));
}

float rachisX(float z) {
    float u = clamp((z + 0.95) / 1.91, 0.0, 1.0);
    return 0.055 * sin(u * local_PI * 1.15 - 0.35);
}

float rachisY(float z) {
    float u = clamp((z + 0.95) / 1.91, 0.0, 1.0);
    return 0.16 * sin(u * local_PI * 0.86) - 0.12 * u * u * u;
}

float windSpringHarmonic(float phase, float n) {
    float ratio = n / 3.35;
    float realPart = 1. - ratio * ratio;
    float loss = 2. * .24 * ratio;
    return (realPart * cos(n * phase) + loss * sin(n * phase))
           / (realPart * realPart + loss * loss);
}

vec3 windResponse(float seconds, float period, float intensity, float flutterPhase) {
    float strength = clamp(intensity, 0., 1.);
    if (strength == 0. || period <= 0.) return vec3(0.);
    float phase = 6.28318530718 * (mod(seconds, period) / period);
    float gust = .5 - .5 * cos(phase);
    gust *= gust;
    gust *= gust;
    float bend = (35. - 56.*windSpringHarmonic(phase,1.) + 28.*windSpringHarmonic(phase,2.)
                  - 8.*windSpringHarmonic(phase,3.) + windSpringHarmonic(phase,4.)) / 128.;
    float load = strength * gust;
    float flutter = smoothstep(.18, .76, load);
    return vec3(strength * bend,
                    .16 * load + .43 * flutter * sin(8.*phase + flutterPhase - .55),
                    flutter * sin(8.*phase + flutterPhase - 1.18));
}

float windTrait(highp uint id, highp uint stream) {
    highp uint x = id * 747796405u + stream * 2891336453u + 1u;
    x ^= x >> 16u;
    x *= 2246822519u;
    x ^= x >> 13u;
    x *= 3266489917u;
    x ^= x >> 16u;
    return float(x >> 8u) / 16777216.;
}

vec3 windInstanceSample(float seconds, float period, float intensity,
                        vec3 restAnchorWorld, vec3 waveVector, highp uint persistentID) {
    if (period <= 0. || intensity <= 0.) return vec3(0.);
    float cycles = mod(seconds, 3. * period) / period - dot(restAnchorWorld, waveVector);
    float envelope = .84 + .16*cos(2.09439510239 * cycles);
    float lag = .035 * (windTrait(persistentID, 0u) - .5);
    float flutterPhase = 6.28318530718 * windTrait(persistentID, 1u);
    vec3 response = windResponse((cycles-lag)*period, period,
                                 clamp(intensity, 0., 1.) * envelope, flutterPhase);
    response.x *= mix(.82, 1.18, windTrait(persistentID, 2u));
    response.yz *= mix(.75, 1.25, windTrait(persistentID, 3u));
    return response;
}

mat3 windFrame(vec3 axis, vec3 direction) {
    float axisLength = length(axis);
    vec3 z = axisLength > 0.0 ? axis / axisLength : vec3(0., 0., 1.);
    vec3 y = direction - z * dot(direction, z);
    if (dot(y, y) <= 1e-10 * dot(direction, direction)) {
        vec3 ref = abs(z.y) < .9 ? vec3(0., 1., 0.) : vec3(1., 0., 0.);
        y = ref - z * dot(ref, z);
    }
    y = normalize(y);
    return mat3(cross(y, z), y, z);
}

float windTransverseLoad(mat3 frame, vec3 direction) {
    float speed = length(direction);
    if (speed == 0.) return 0.;
    return min(1., length(cross(frame[2], direction / speed)));
}

float windMarchScale(float queryRadius, float span, vec2 pose) {
    if (span <= 0.) return 1.;
    float shear = (1.5 / span) * (abs(pose.x)
                + abs(pose.y) * (max(0., queryRadius) + abs(pose.x)));
    return 2. / (sqrt(4. + shear * shear) + shear);
}

void prepareFernWind(inout GalleryState invocation) {
    if (uWindStrength <= 0.) return;
    invocation.fernAnchor = vec3(rachisX(-.81),rachisY(-.81),-.81);
    vec3 flow = any(notEqual(uWindDirection,vec3(0.))) ? normalize(uWindDirection) : normalize(vec3(.44,.82,.26));
    invocation.fernFrame = windFrame(vec3(0.,0.,1.),flow);
    vec3 gust = windInstanceSample(uTime,5.,uWindStrength,uWindAnchorWorld,uWindWaveVector,uWindID);
    invocation.fernPose = vec2(.31*gust.x,.33*gust.y)*windTransverseLoad(invocation.fernFrame,flow);
    invocation.pinnaResponse = vec2(.20*flow.y*gust.x,.12*flow.x*gust.z);
    float amplitude = abs(invocation.pinnaResponse.x)+abs(invocation.pinnaResponse.y);
    float flexPad = .44*amplitude;
    vec2 extent = max(abs(fernMin.xy-invocation.fernAnchor.xy),abs(fernMax.xy-invocation.fernAnchor.xy));
    float turnPad = (length(extent)+flexPad)*min(2.,abs(invocation.fernPose.y));
    invocation.fernPadding = abs(invocation.fernFrame[1]*invocation.fernPose.x)+vec3(flexPad+turnPad,flexPad+turnPad,0.);
    invocation.fernStep = windMarchScale(length(extent+invocation.fernPadding.xy),fernSpan,invocation.fernPose)/(1.+1.5*amplitude);
}

float smin(float a, float b, float k) {
    float h = max(k - abs(a - b), 0.0) / k;
    return min(a, b) - h * h * k * 0.25;
}

vec2 windSection(float station, float span, vec2 pose) {
    return span > 0. ? pose * smoothstep(0., span, station) : vec2(0.);
}

vec2 windRotate(vec2 p, float angle) {
    float c = cos(angle), s = sin(angle);
    return mat2(vec2(c, s), vec2(-s, c)) * p;
}

vec3 windRestPoint(vec3 point, vec3 anchor, mat3 frame, float span, vec2 pose) {
    if (span <= 0. || all(equal(pose, vec2(0.)))) return point;
    vec3 p = transpose(frame) * (point - anchor);
    if (p.z <= 0.) return point;
    vec2 section = windSection(p.z, span, pose);
    p.xy = windRotate(p.xy - vec2(0., section.x), -section.y);
    return anchor + frame * p;
}

vec3 fernRestPoint(inout GalleryState invocation, vec3 p) {
    return uWindStrength > 0. ? windRestPoint(p,invocation.fernAnchor,invocation.fernFrame,fernSpan,invocation.fernPose) : p;
}

float hash11(float p) {
    p = fract(p * 0.1031);
    p *= p + 33.33;
    p *= p + p;
    return fract(p);
}

float pinnaLift(inout GalleryState invocation, float station, float pinnaLength, float side, float lengthJitter) {
    float compliance = .84 + .15*clamp((lengthJitter-.955)/.09,0.,1.);
    return pinnaLength*compliance*(invocation.pinnaResponse.x+side*invocation.pinnaResponse.y)
           * smoothstep(0.,1.,station);
}

void evalPinnaSide(inout GalleryState invocation, vec3 p, float sideSign, inout float dPinnae, inout float bestVein, inout float bestThick, inout float bestSideY, inout float bestU) {
    const float Z0 = -0.58;
    const float Z1 = 0.90;
    const float PITCH = 0.098;
    float stagger = (sideSign > 0.0) ? 0.0 : 0.48 * PITCH;
    float sweepEstimate = mix(0.24, 0.62, clamp((p.z - Z0) / (Z1 - Z0), 0.0, 1.0));
    float baseZ = p.z - max(sideSign * (p.x - rachisX(p.z)), 0.0) * tan(sweepEstimate);
    float kCenter = clamp(floor((baseZ - Z0 - stagger) / PITCH + 0.5), 0.0, 15.0);
    for (mediump int dk = -1; dk <= 1; dk++) {
        float k = kCenter + float(dk);
        float zAttach = Z0 + stagger + k * PITCH;
        if (zAttach < Z0 - 0.02 || zAttach > Z1 + 0.02) continue;
        float uFrond = clamp((zAttach - Z0) / (Z1 - Z0), 0.0, 1.0);
        float lenEnv = sin(pow(uFrond, 0.62) * local_PI) * mix(0.68, 1.0, smoothstep(0.0, 0.18, uFrond));
        float jLen = 1.0 + (hash11(k * 13.7 + sideSign * 7.1) - 0.5) * 0.09;
        float L = max(0.42 * lenEnv * jLen, 0.032);
        float sweep = mix(0.24, 0.62, uFrond) + (hash11(k * 23.1 + sideSign * 3.7) - 0.5) * 0.06;
        float cs = cos(sweep), sn = sin(sweep);
        vec3 origin = vec3(rachisX(zAttach), rachisY(zAttach), zAttach);
        vec3 d = p - origin;
        float sx = d.x * sideSign;
        float s = sx * cs + d.z * sn;
        float w = d.z * cs - sx * sn;
        w -= 0.038 * (s / max(L, 0.05)) * (s / max(L, 0.05)) * L;
        float sNorm = clamp(s / L, 0.0, 1.0);
        float baseW = mix(0.034, 0.015, uFrond) * (1.0 - 0.84 * pow(sNorm, 1.15)) * smoothstep(-0.02, 0.08, sNorm);
        float nLobes = max(3.0, floor(L * 24.0));
        float lobePhase = sNorm * nLobes * local_PI;
        float pinnule = (0.5 + 0.5 * cos(lobePhase * 2.0)) * 0.34 * baseW * smoothstep(0.05, 0.18, sNorm) * smoothstep(-0.98, -0.78, -(sNorm));
        float auricle = (w > 0.0) ? 0.010 * exp(-pow(abs(sNorm - 0.10) / 0.08, 2.0)) * (1.0 - 0.6 * uFrond) : 0.0;
        float halfW = baseW + pinnule + auricle;
        float ds = max(-s - 0.008, s - L);
        float dw = abs(w) - halfW;
        float d2 = max(ds, dw);
        if (ds > 0.0 && dw > 0.0) d2 = length(vec2(ds, dw));
        d2 *= 0.85;
        float pinY = 0.028 * sin(sNorm * local_PI * 0.85) - 0.022 * sNorm * sNorm * (L / 0.42);
        float costaW = mix(0.0055, 0.0014, sNorm);
        float costa = exp(-(w * w) / (costaW * costaW)) * smoothstep(-1.0, -0.9, -(sNorm));
        float subV = exp(-pow(abs(sin(lobePhase)), 2.0) * 18.0) * smoothstep(0.003, 0.012, abs(w)) * 0.45;
        float vMask = max(costa, subV);
        float vH = costa * mix(0.0038, 0.0010, sNorm) + subV * 0.0010;
        float halfT = mix(0.0046, 0.0024, sNorm) + vH * 0.6;
        if (uWindStrength > 0.) pinY += pinnaLift(invocation, sNorm,L,sideSign,jLen);
        float dy = d.y - pinY;
        float ridge = vH * (dy >= 0.0 ? 0.35 : 1.05);
        float dSlab = abs(dy) - (halfT + ridge);
        vec2 box2 = vec2(d2, dSlab);
        float dPin = (min(max(box2.x, box2.y), 0.0) + length(max(box2, 0.0)) - 0.0012) * 0.82;
        if (dPin < dPinnae) {
            dPinnae = dPin;
            bestVein = vMask;
            bestThick = halfT * 2.0;
            bestSideY = sign(dy + 1e-6);
            bestU = uFrond;
        }
    }
}

void evalFernFrond(inout GalleryState invocation, vec3 p, out float dTotal, out float part, out vec4 attr) {
    p = fernRestPoint(invocation, p);
    float zc = clamp(p.z, -0.94, 0.95);
    float uR = clamp((zc + 0.94) / 1.89, 0.0, 1.0);
    vec3 cl = vec3(rachisX(zc), rachisY(zc), zc);
    float rad = mix(0.017, 0.0032, pow(uR, 0.78));
    float dRachis = length(p - cl) - rad;
    float dPinnae = 1e5;
    float bestVein = 0.0;
    float bestThick = 0.007;
    float bestSideY = 1.0;
    float bestU = uR;
    {
        evalPinnaSide(invocation, p, 1.0, dPinnae, bestVein, bestThick, bestSideY, bestU);
        evalPinnaSide(invocation, p, -1.0, dPinnae, bestVein, bestThick, bestSideY, bestU);
    }
    dTotal = smin(dRachis, dPinnae, 0.0085);
    part = (dRachis < dPinnae) ? 1.0 : 0.0;
    attr = vec4(bestVein, bestSideY, bestThick, bestU);
}

vec3 aces(vec3 x) {
    const float a = 2.51, b = 0.03, c = 2.43, d = 0.59, e = 0.14;
    return clamp((x * (a * x + b)) / (x * (c * x + d) + e), 0.0, 1.0);
}

void getLighting(out vec3 keyDir, out vec3 keyCol, out vec3 fillDir, out vec3 fillCol, out vec3 backDir, out vec3 backCol, out vec3 bgTop, out vec3 bgBot) {
    bgTop = vec3(0.095, 0.120, 0.105);
    bgBot = vec3(0.036, 0.046, 0.040);
    if (uLightPreset == 1) {
        keyDir = normalize(vec3(-0.15, -0.65, -0.74));
        keyCol = vec3(3.5, 3.25, 2.65);
        fillDir = normalize(vec3(0.4, 0.8, 0.45));
        fillCol = vec3(0.42, 0.52, 0.56);
        backDir = keyDir;
        backCol = keyCol * 1.25;
    } else if (uLightPreset == 2) {
        keyDir = normalize(vec3(0.92, 0.24, 0.30));
        keyCol = vec3(2.9, 2.7, 2.35);
        fillDir = normalize(vec3(-0.6, 0.55, -0.55));
        fillCol = vec3(0.32, 0.38, 0.44);
        backDir = normalize(vec3(-0.7, -0.25, -0.65));
        backCol = vec3(0.7, 0.65, 0.5);
    } else if (uLightPreset == 3) {
        keyDir = normalize(vec3(0.45, -0.78, 0.42));
        keyCol = vec3(2.4, 2.3, 2.05);
        fillDir = normalize(vec3(-0.5, 0.6, -0.4));
        fillCol = vec3(0.55, 0.62, 0.68);
        backDir = normalize(vec3(-0.2, 0.85, -0.45));
        backCol = vec3(1.1, 1.05, 0.85);
    } else if (uLightPreset == 4 && length(uLightDir) > 0.01) {
        keyDir = normalize(uLightDir);
        keyCol = vec3(2.5, 2.4, 2.15);
        fillDir = normalize(vec3(-0.5, 0.65, 0.55));
        fillCol = vec3(0.45, 0.52, 0.58);
        backDir = -keyDir;
        backCol = vec3(0.9, 0.85, 0.7);
    } else {
        keyDir = normalize(vec3(0.55, 0.78, 0.30));
        keyCol = vec3(2.55, 2.42, 2.18);
        fillDir = normalize(vec3(-0.72, 0.48, 0.50));
        fillCol = vec3(0.48, 0.56, 0.60);
        backDir = normalize(vec3(-0.22, -0.55, -0.80));
        backCol = vec3(1.55, 1.48, 1.15);
    }
}

float hash21(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(
        mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
        mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
        f.y
    );
}

vec3 leafNormal(inout GalleryState invocation, vec3 p, float eps) {
    float d0, d1, d2, d3, pt;
    vec4 a;
    vec2 e = vec2(eps, -eps);
    evalFernFrond(invocation, p + e.xyy, d0, pt, a);
    evalFernFrond(invocation, p + e.yyx, d1, pt, a);
    evalFernFrond(invocation, p + e.yxy, d2, pt, a);
    evalFernFrond(invocation, p + e.xxx, d3, pt, a);
    return normalize(e.xyy * d0 + e.yyx * d1 + e.yxy * d2 + e.xxx * d3);
}

float softShadow(inout GalleryState invocation, vec3 ro, vec3 rd, float mint, float maxt) {
    float res = 1.0;
    float t = mint;
    float h, pt;
    vec4 a;
    for (mediump int i = 0; i < (uWindStrength > 0. ? 96 : 18); i++) {
        evalFernFrond(invocation, ro + rd * t, h, pt, a);
        if (h < 0.0005) return 0.0;
        res = min(res, 10.0 * h / t);
        t += uWindStrength > 0. ? min(.07,h*invocation.fernStep) : clamp(h, 0.006, 0.07);
        if (t > maxt) break;
    }
    return clamp(res, 0.0, 1.0);
}

vec3 shadeLeaf(inout GalleryState invocation, vec3 ro, vec3 rd, float t, float part, vec4 attr, float pxScale) {
    vec3 p = ro + rd * t;
    float eps = clamp(t * pxScale * 0.72, 0.00045, 0.0025);
    vec3 N = leafNormal(invocation, p, eps);
    vec3 V = -rd;
    float side = attr.y;
    vec3 Nf = faceforward(N, rd, N);
    float veinMask = attr.x;
    float thick = attr.z;
    float uFrond = attr.w;
    float detailFade = clamp(1.0 - pxScale * t * 180.0, 0.0, 1.0);
    vec3 rest = fernRestPoint(invocation, p);
    float micro = (vnoise(rest.xz * 95.0) - 0.5) * detailFade;
    if (uDebugMode == 1) return Nf * 0.5 + 0.5;
    if (uDebugMode == 2) {
        if (part > 0.5) return vec3(0.85, 0.55, 0.20);
        return side > 0.0 ? vec3(0.14, 0.75, 0.30) : vec3(0.22, 0.48, 0.85);
    }
    if (uDebugMode == 3) return vec3(veinMask, clamp(thick * 45.0, 0.0, 1.0), uFrond);
    vec3 keyDir, keyCol, fillDir, fillCol, backDir, backCol, bgTop, bgBot;
    getLighting(keyDir, keyCol, fillDir, fillCol, backDir, backCol, bgTop, bgBot);
    vec3 topCol = mix(vec3(0.065, 0.20, 0.055), vec3(0.13, 0.30, 0.075), uFrond);
    vec3 botCol = mix(vec3(0.14, 0.27, 0.11), vec3(0.20, 0.34, 0.13), uFrond);
    vec3 veinCol = vec3(0.22, 0.36, 0.12);
    float stipeT = smoothstep(-0.94, -0.35, rest.z);
    vec3 rachisCol = mix(vec3(0.18, 0.14, 0.07), vec3(0.22, 0.34, 0.11), stipeT);
    vec3 albedo = mix(botCol, topCol, step(0.0, side));
    albedo = mix(albedo, veinCol, veinMask * 0.42);
    albedo += micro * 0.022;
    if (part > 0.5) albedo = rachisCol + micro * 0.02;
    float rough = (side > 0.0) ? mix(0.32, 0.45, veinMask) : 0.64;
    if (part > 0.5) rough = 0.56;
    float F0 = (side > 0.0) ? 0.040 : 0.022;
    float sh = softShadow(invocation, p + Nf * 0.004, keyDir, 0.008, 1.2);
    float NoL = max(dot(Nf, keyDir), 0.0);
    float NoV = max(dot(Nf, V), 1e-4);
    vec3 H = normalize(keyDir + V);
    float NoH = max(dot(Nf, H), 0.0);
    float VoH = max(dot(V, H), 0.0);
    float a2 = rough * rough * rough * rough;
    float denom = NoH * NoH * (a2 - 1.0) + 1.0;
    float D = a2 / (local_PI * denom * denom + 1e-5);
    float F = F0 + (1.0 - F0) * pow(1.0 - VoH, 5.0);
    float kG = (rough + 1.0); kG = kG * kG * 0.125;
    float G = (NoV / (NoV * (1.0 - kG) + kG)) * (NoL / (NoL * (1.0 - kG) + kG));
    vec3 spec = vec3(D * F * G / (4.0 * NoV * NoL + 1e-4)) * NoL * keyCol * sh;
    vec3 diff = (albedo / local_PI) * (1.0 - F) * NoL * keyCol * sh;
    vec3 fill = (albedo / local_PI) * max(dot(Nf, fillDir), 0.0) * fillCol;
    vec3 sigma = vec3(20.0, 8.5, 46.0) * (part > 0.5 ? 7.0 : 1.0);
    float pathLen = thick / max(abs(dot(Nf, backDir)), 0.35);
    vec3 trans = exp(-sigma * pathLen);
    float backWrap = max(dot(-Nf, backDir), 0.0) * 0.78 + 0.22 * pow(max(dot(V, -backDir), 0.0), 3.0);
    float keyBackWrap = max(dot(-Nf, keyDir), 0.0) * 0.45;
    vec3 sss = albedo * trans * (backCol * backWrap * 0.85 + keyCol * keyBackWrap * 0.35);
    sss *= mix(1.0, 0.52, veinMask);
    vec3 amb = albedo * mix(vec3(0.05, 0.068, 0.05), vec3(0.13, 0.16, 0.14), Nf.y * 0.5 + 0.5);
    return amb + diff + spec + fill + sss;
}

void galleryMain(inout GalleryState invocation) {
    prepareFernWind(invocation);
    vec2 res = (uResolution.x > 1.0 && uResolution.y > 1.0) ? uResolution : vec2(960.0, 720.0);
    vec2 uv = (invocation.galleryPixel.xy - 0.5 * res) / res.y;
    vec3 camPos = (length(uCamPos) > 0.001) ? uCamPos : vec3(1.15, 2.28, -1.64);
    vec3 camTar = (length(uCamPos) > 0.001) ? uCamTarget : vec3(0.0, 0.01, -0.10);
    float fov = (uCamFov > 1.0) ? uCamFov : 36.0;
    camPos = galleryEye(camPos, camTar); vec3 ww = normalize(camTar - camPos);
    vec3 up = abs(ww.y) > 0.98 ? vec3(0.0, 0.0, 1.0) : vec3(0.0, 1.0, 0.0);
    vec3 uu = normalize(cross(ww, up));
    vec3 vv = cross(uu, ww);
    float fl = 0.5 / tan(radians(fov) * 0.5);
    vec3 rd = normalize(uu * uv.x + vv * uv.y + ww * fl);
    float pxScale = 1.0 / (res.y * fl);
    vec3 keyDir, keyCol, fillDir, fillCol, backDir, backCol, bgTop, bgBot;
    getLighting(keyDir, keyCol, fillDir, fillCol, backDir, backCol, bgTop, bgBot);
    vec3 col = mix(bgBot, bgTop, smoothstep(-0.45, 0.55, uv.y)) * (1.0 - 0.25 * dot(uv, uv));
    vec2 box = boxIntersect(camPos, rd, fernMin-invocation.fernPadding, fernMax+invocation.fernPadding);
    if (box.y > max(box.x, 0.0)) {
        float t = max(box.x, 0.001);
        float tMax = box.y;
        float prevT = t;
        vec4 attr = vec4(0.0);
        float dHit = 1e5, part = 0.0;
        bool found = false;
        for (mediump int i = 0; i < (uWindStrength > 0. ? 768 : 128); i++) {
            evalFernFrond(invocation, camPos + rd * t, dHit, part, attr);
            if (dHit < 0.0005) { found = true; break; }
            prevT = t;
            t += uWindStrength > 0. ? min(.022,dHit*invocation.fernStep) : max(dHit, 0.0022);
            if (t > tMax) break;
        }
        if (found) {
            if (dHit < 0.0) {
                float lo = prevT, hi = t;
                for (mediump int j = 0; j < 5; j++) {
                    float mid = 0.5 * (lo + hi);
                    float dm, pm; vec4 ma;
                    evalFernFrond(invocation, camPos + rd * mid, dm, pm, ma);
                    if (dm < 0.0) hi = mid; else lo = mid;
                }
                t = 0.5 * (lo + hi);
                evalFernFrond(invocation, camPos + rd * t, dHit, part, attr);
            }
            col = shadeLeaf(invocation, camPos, rd, t, part, attr, pxScale);
        }
    }
    if (uDebugMode == 0) {
        float expMul = (uExposure > 0.001) ? uExposure : 1.0;
        col = pow(aces(col * expMul), vec3(1.0 / 2.2));
    }
    invocation.fragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
}

void fragment() {
    GalleryState invocation;
    invocation.fernPose = vec2(0.);
    invocation.pinnaResponse = vec2(0.);
    invocation.fernPadding = vec3(0.);
    invocation.fernStep = 1.;
    invocation.galleryPixel = vec4(vec2(FRAGCOORD.x, uResolution.y - FRAGCOORD.y), 0., 1.);
    galleryMain(invocation);
    COLOR = invocation.fragColor;
}
