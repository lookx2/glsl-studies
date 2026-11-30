shader_type canvas_item;

render_mode unshaded, blend_disabled;

// Source: materials/lib/08_ferrofluid.glsl. See THIRD_PARTY_NOTICES.txt.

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

struct FerroPeaks {
    float h; float tip; float field; float id;
    vec2 lattice; vec3 fieldDir; float amp; float hc; float lean; float meniscus; float rise;
};

struct FerrofluidSpec {
    float pitch, field, drive, amp, ampSat, sharp, tipRound, onset, tangent;
    float lean, leanMax, swirl, warp, warpScale, crowd, bulge;
    float level, poolRadius, contact;
    float magnetRadius, magnetThick, magnetDepth, seed;
};

const int FERROFLUID_N = 48;

const float FERROFLUID_G1 = 5.93;

const float ferrofluid_tA[48] = float[48](0.17914588749408722, 0.17918464541435242, 0.17930006980895996, 0.1794891208410263, 0.17974711954593658, 0.1800670474767685, 0.1804395318031311, 0.18085283041000366, 0.18129189312458038, 0.18173858523368835, 0.1821705549955368, 0.18256060779094696, 0.18287594616413116, 0.18307630717754364, 0.18311315774917603, 0.18292665481567383, 0.182443305850029, 0.1815725564956665, 0.18020135164260864, 0.1781882643699646, 0.17535527050495148, 0.17147621512413025, 0.16626238822937012, 0.15934135019779205, 0.15022613108158112, 0.13826556503772736, 0.12255540490150452, 0.10176248848438263, 0.07377789169549942, 0.03555593639612198, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0);

const float ferrofluid_tT[48] = float[48](0.0, 0.01662573032081127, 0.033246852457523346, 0.049859557300806046, 0.06645709276199341, 0.08303023129701614, 0.09956708550453186, 0.11605112999677658, 0.1324615329504013, 0.148772194981575, 0.16495166718959808, 0.18096253275871277, 0.19676189124584198, 0.2123011350631714, 0.22752675414085388, 0.24238108098506927, 0.25680309534072876, 0.27072978019714355, 0.2840973436832428, 0.2968427538871765, 0.30890554189682007, 0.320228636264801, 0.3307606279850006, 0.3404567241668701, 0.3492811620235443, 0.35720857977867126, 0.364226758480072, 0.37033799290657043, 0.3755612075328827, 0.37993231415748596, 0.38350334763526917, 0.38633987307548523, 0.3885168433189392, 0.390113890171051, 0.3912101089954376, 0.3918803334236145, 0.3921920359134674, 0.3922038674354553, 0.39196544885635376, 0.39151787757873535, 0.3908945322036743, 0.3901224732398987, 0.3892236351966858, 0.3882155120372772, 0.3871125876903534, 0.38592666387557983, 0.3846675157546997, 0.3833434581756592);

const float ferrofluid_tB[48] = float[48](0.019999997690320015, 0.0200029443949461, 0.020011726766824722, 0.020026132464408875, 0.020045826211571693, 0.020070305094122887, 0.020098883658647537, 0.020130695775151253, 0.02016461081802845, 0.020199235528707504, 0.02023284323513508, 0.02026328817009926, 0.020287971943616867, 0.020303690806031227, 0.020306581631302834, 0.020291944965720177, 0.020254122093319893, 0.020186351612210274, 0.020080599933862686, 0.019927460700273514, 0.019716152921319008, 0.01943461410701275, 0.019069958478212357, 0.018609290942549706, 0.018041133880615234, 0.017357515171170235, 0.016556626185774803, 0.01564558409154415, 0.014642470516264439, 0.013576607219874859, 0.012485947459936142, 0.011411854065954685, 0.010392339900135994, 0.009456057101488113, 0.008618952706456184, 0.007884502410888672, 0.007246557157486677, 0.006693392060697079, 0.006211377214640379, 0.005787456873804331, 0.005410452373325825, 0.005071414168924093, 0.004763479810208082, 0.004481492098420858, 0.004221594892442226, 0.003980901092290878, 0.003757200436666608, 0.0035487681161612272);

const float ferrofluid_tR[48] = float[48](1.5999997854232788, 1.6002355813980103, 1.6009382009506226, 1.6020907163619995, 1.6036661863327026, 1.6056244373321533, 1.6079107522964478, 1.6104557514190674, 1.6131689548492432, 1.6159390211105347, 1.6186275482177734, 1.6210631132125854, 1.6230376958847046, 1.6242952346801758, 1.6245266199111938, 1.623355746269226, 1.6203298568725586, 1.614908218383789, 1.6064480543136597, 1.5941969156265259, 1.5772923231124878, 1.5547692775726318, 1.5255967378616333, 1.4887433052062988, 1.4432908296585083, 1.388601303100586, 1.3245301246643066, 1.2516467571258545, 1.1713976860046387, 1.08612859249115, 0.9988757967948914, 0.9129483103752136, 0.8313872218132019, 0.7564845681190491, 0.6895162463188171, 0.6307601928710938, 0.5797246098518372, 0.5354713797569275, 0.4969101846218109, 0.46299657225608826, 0.4328362047672272, 0.40571314096450806, 0.3810783922672272, 0.35851940512657166, 0.3377276062965393, 0.31847211718559265, 0.3005760610103607, 0.2839014530181885);

const float ferrofluid_tHr[48] = float[48](0.0, 0.018601631745696068, 0.037279434502124786, 0.056112051010131836, 0.07517797499895096, 0.09455759078264236, 0.11433450132608414, 0.1345946490764618, 0.1554282009601593, 0.17692922055721283, 0.1991969645023346, 0.22233539819717407, 0.24645423889160156, 0.2716682255268097, 0.2980968952178955, 0.32586345076560974, 0.35509246587753296, 0.38590607047080994, 0.41841837763786316, 0.4527260363101959, 0.4888964295387268, 0.5269476771354675, 0.5668255090713501, 0.6083710789680481, 0.6512867212295532, 0.6950997710227966, 0.7391399145126343, 0.7825358510017395, 0.8242537975311279, 0.8631794452667236, 0.8982407450675964, 0.9285451173782349, 0.9534921050071716, 0.9728346467018127, 0.9866670370101929, 0.9953603744506836, 0.999466598033905, 0.9996232986450195, 0.9964776039123535, 0.9906356930732727, 0.9826363921165466, 0.972941517829895, 0.9619377851486206, 0.9499443769454956, 0.9372219443321228, 0.9239819049835205, 0.910395622253418, 0.8966007232666016);

const float ferrofluid_tHz[48] = float[48](1.0, 0.999826967716217, 0.9993048310279846, 0.9984244704246521, 0.9971701502799988, 0.9955193400382996, 0.9934422969818115, 0.9909006953239441, 0.9878472089767456, 0.9842236042022705, 0.9799595475196838, 0.974970281124115, 0.969154417514801, 0.9623909592628479, 0.9545356035232544, 0.9454168081283569, 0.9348312020301819, 0.9225381016731262, 0.9082543849945068, 0.8916496634483337, 0.8723418116569519, 0.8498977422714233, 0.8238378763198853, 0.7936527132987976, 0.7588317394256592, 0.718913197517395, 0.6735519170761108, 0.622605562210083, 0.5662205815315247, 0.5048972368240356, 0.43950366973876953, 0.3712196350097656, 0.3014179468154907, 0.23150108754634857, 0.1627516895532608, 0.0962168350815773, 0.03265757858753204, -0.027446022257208824, -0.08385920524597168, -0.13653132319450378, -0.18554171919822693, -0.2310514897108078, -0.27326855063438416, -0.31241917610168457, -0.34873345494270325, -0.3824361264705658, -0.4137386977672577, -0.44283998012542725);

const vec4 ferrofluid_bnd = vec4(0.21058012545108795, 387.29425048828125, 1.5027103424072266, 1.278367280960083);

const vec4 ferrofluid_lev = vec4(0.01310166995972395, 0.02675020322203636, 0.02896619774401188, 0.30158013105392456);

const vec4 ferrofluid_bnd2 = vec4(3.454677104949951, 1.02207612991333, 0.31073540449142456, 0.17544767260551453);

const vec4 ferrofluid_prof = vec4(0.17544767260551453, 4.055611610412598, 0.0, 0.0);

const vec3 specimenEye = vec3(1.21, 0.98, 1.62), specimenTarget = vec3(0.0, 0.08, 0.0);

const float specimenRadius = 1.13, specimenFloor = -0.055;

const float specimenGloss = 92.0, specimenSpecular = 0.94;

uniform vec2 uResolution;

struct GalleryState {
    vec4 galleryPixel;
    vec4 fragColor;
};

FerrofluidSpec ferrofluidSpec() {
    return FerrofluidSpec(.182, 1., 1.6, 1.5, .5, 1., .1, .25, .35,
                          1., .4, .2, .1, 4., .1, .02,
                          .1, .78, 35.,
                          .5, .2, .095, 0.);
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

mat2 rot2(float a) { float c = cos(a), s = sin(a); return mat2(vec2(c, s), vec2(-s, c)); }

float ferrofluid_profile(float w, float c, float e) {
    float rho = sqrt(max(1. - w, 0.) + e * e) - e, rm = sqrt(1. + e * e) - e;
    float lo = exp(-c * rm);
    return (exp(-c * rho) - lo) / (1. - lo);
}

float ferrofluid_wave(vec2 q) {
    const float k = 7.2551975;
    const vec2 e1 = vec2(0., 1.), e2 = vec2(-.8660254, -.5), e3 = vec2(.8660254, -.5);
    return clamp((cos(k * dot(e1, q)) + cos(k * dot(e2, q)) + cos(k * dot(e3, q)) + 1.5) / 4.5, 0., 1.);
}

float ferrofluid_cr(float y0, float y1, float y2, float y3, float f) {
    return y1 + .5 * f * (y2 - y0 + f * (2. * y0 - 5. * y1 + 4. * y2 - y3 + f * (3. * (y1 - y2) + y3 - y0)));
}

float ferrofluid_dcr(float y0, float y1, float y2, float y3, float f) {
    return .5 * (y2 - y0) + f * (2. * y0 - 5. * y1 + 4. * y2 - y3) + 1.5 * f * f * (3. * (y1 - y2) + y3 - y0);
}

float ferrofluid_lip(float rr, float A, float dA0, float dB0, float t, float z, float r, float lamE, FerrofluidSpec s) {
    float Rp = max(s.poolRadius, 1e-3), lc = max(ferrofluid_lev.z, 1e-5), mh = ferrofluid_lev.y, zcap = ferrofluid_lev.w;
    float m = ferrofluid_bnd2.w, gt = ferrofluid_bnd.z, lmax = max(s.leanMax, 0.);
    float dA = min(dA0 + ferrofluid_bnd.y * rr, ferrofluid_bnd2.x);
    float dB = min(dB0 + ferrofluid_bnd.w * rr + mh / lc * exp(-max(Rp - r - rr, 0.) / lc), ferrofluid_bnd2.y);
    float Ab = min(ferrofluid_bnd.x, A + dA * rr);
    float tb = min(lmax, abs(t) + gt * rr);
    float jx = 1. + min(z + rr, zcap) * gt + tb * (dB + dA * m);
    float J = (1. + abs(s.swirl) * (r + rr + zcap * lmax) / Rp) * (1. + 6. * abs(s.warp) / max(s.warpScale, 1e-3));
    float Lw = ferrofluid_prof.y * J / lamE;
    float Lx = dB + dA * max(m, 1. - m) + Ab * Lw * jx;
    float Ly = Ab * Lw * tb;
    return sqrt(Lx * Lx + (1. + Ly) * (1. + Ly));
}

float ferrofluidDist(vec3 p, FerrofluidSpec s, out FerroPeaks o) {
    float Rp = max(s.poolRadius, 1e-3), dr = Rp / float(FERROFLUID_N - 1);
    float lam = max(s.pitch, 1e-4);
    float r = length(p.xz);
    float x = clamp(r / dr, 0., float(FERROFLUID_N - 1) - 1e-3);
    int i1 = int(floor(x)); float f = x - float(i1);
    int i0 = max(i1 - 1, 0), i2 = min(i1 + 1, FERROFLUID_N - 1), i3 = min(i1 + 2, FERROFLUID_N - 1);
    float A = max(ferrofluid_cr(ferrofluid_tA[i0], ferrofluid_tA[i1], ferrofluid_tA[i2], ferrofluid_tA[i3], f), 0.);
    float t = ferrofluid_cr(ferrofluid_tT[i0], ferrofluid_tT[i1], ferrofluid_tT[i2], ferrofluid_tT[i3], f);
    float bul = ferrofluid_cr(ferrofluid_tB[i0], ferrofluid_tB[i1], ferrofluid_tB[i2], ferrofluid_tB[i3], f);
    float R = ferrofluid_cr(ferrofluid_tR[i0], ferrofluid_tR[i1], ferrofluid_tR[i2], ferrofluid_tR[i3], f);
    vec2 hd = vec2(ferrofluid_cr(ferrofluid_tHr[i0], ferrofluid_tHr[i1], ferrofluid_tHr[i2], ferrofluid_tHr[i3], f), ferrofluid_cr(ferrofluid_tHz[i0], ferrofluid_tHz[i1], ferrofluid_tHz[i2], ferrofluid_tHz[i3], f));
    if (r < 1e-4) t = 0.;
    float lc = max(ferrofluid_lev.z, 1e-5), mh = ferrofluid_lev.y, zcap = ferrofluid_lev.w;
    float men = exp(-max(Rp - r, 0.) / lc);
    float base = s.level - ferrofluid_lev.x + bul + mh * men;
    vec2 rh = r > 1e-5 ? p.xz / r : vec2(0.);
    float m = ferrofluid_bnd2.w;
    float u = p.y - (base - A * m), bw = .3 * lam;
    float z = u <= 0. ? 0. : (u < 2. * bw ? u * u / (4. * bw) : u - bw);
    z = min(z, zcap);
    vec2 xs = p.xz - rh * t * z;
    float lamE = lam / (1. + max(s.crowd, 0.) * max(s.field * s.drive - 1., 0.));
    float ang = s.swirl * length(xs) / Rp;
    vec2 q = rot2(ang) * xs / lamE;
    vec2 nq = q / max(s.warpScale, 1e-3) + s.seed * vec2(17.1, 31.7);
    q += s.warp * vec2(vnoise(nq) - .5, vnoise(nq + vec2(43.2, 9.7)) - .5) * 2.;
    float wv = ferrofluid_wave(q);
    float c = max(s.sharp, .25), e = clamp(s.tipRound, .005, 1.);
    float P = ferrofluid_profile(wv, c, e);
    float h = base + A * (P - m);
    float fd = p.y - h;
    float dA0 = abs(ferrofluid_dcr(ferrofluid_tA[i0], ferrofluid_tA[i1], ferrofluid_tA[i2], ferrofluid_tA[i3], f)) / dr;
    float dB0 = abs(ferrofluid_dcr(ferrofluid_tB[i0], ferrofluid_tB[i1], ferrofluid_tB[i2], ferrofluid_tB[i3], f)) / dr;
    float afd = abs(fd);
    float rr = afd / ferrofluid_lip(0., A, dA0, dB0, t, z, r, lamE, s);
    for (int k = 0; k < 3; k++) rr = sqrt(rr * afd / ferrofluid_lip(rr, A, dA0, dB0, t, z, r, lamE, s));
    float d = sign(fd) * min(rr, afd / ferrofluid_lip(rr, A, dA0, dB0, t, z, r, lamE, s));
    d = max(d, p.y - ferrofluid_bnd2.z);
    vec2 lat = vec2(q.x - q.y / 1.7320508, q.y * 1.1547005);
    vec2 c0 = floor(lat);
    vec2 best = c0; float bd = 1e9;
    for (int j = 0; j < 4; j++) {
        vec2 cl = c0 + vec2(float(j & 1), float(j >> 1));
        vec2 dv = vec2(cl.x + .5 * cl.y, cl.y * .8660254) - q;
        float dd = dot(dv, dv);
        if (dd < bd) { bd = dd; best = cl; }
    }
    float ampM = A / max(max(s.amp, 0.) * lam, 1e-6);
    o.h = h;
    o.tip = smoothstep(.45, .9, P) * smoothstep(0., .08, ampM);
    o.field = R / max(s.drive, 1e-6);
    o.id = hash12(best + 7.3 * s.seed);
    o.lattice = lat;
    o.fieldDir = normalize(vec3(rh.x * hd.x, hd.y, rh.y * hd.x) + vec3(0., 1e-6, 0.));
    o.amp = clamp(ampM, 0., 1.);
    o.hc = R;
    o.lean = t;
    o.meniscus = men;
    o.rise = h - s.level;
    return d;
}

float specimenDistance(vec3 p) {
    FerroPeaks samplePeak;
    return max(ferrofluidDist(p,ferrofluidSpec(),samplePeak),length(p.xz)-.83);
}

vec3 specimenAlbedo(vec3 p,vec3 n,vec3 v) {
    vec3 r=reflect(-v,n);
    float strip=exp(-22.*abs(r.x+.32*r.z-.45));
    return vec3(.012,.018,.021)+strip*vec3(.30,.32,.35);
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
