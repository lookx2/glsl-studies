shader_type canvas_item;

render_mode unshaded, blend_disabled;

// Source: materials/lib/13_coral.glsl. See THIRD_PARTY_NOTICES.txt.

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

const float CORALFORK_WEBW = .8;

const float CORALFORK_DEG = .01745329252;

struct CoralForkSpec {
    float stems, laterals, angle, angleJitter, sector, lean, upturn;
    float height, lateralLength, budLength;
    float tipRadius, taper, pipe;
    float axialRadius, axialCalice, axialLength, septa;
    float density, coralliteRadius, protrude, tilt, lip, immature, crowd, wear, jitter;
    float web, crustRadius, crustThick, rootRadius, seed, bleach;
};

struct CoralFork {
    float d, polyp, tip;
    float branch, level, axial, azimuth, radius, age;
    float corallite, rim, pit, septa, relief, body;
    vec3 tangent;
};

struct CoralForkLook { vec3 albedo; float rough; float fuzz; };

struct CoralForkBr {
    vec3 o; vec2 h;
    float e0, e1, l1, rc, l2, L;
    float rt, id, level, k;
    vec3 fs, fa;
    vec4 cs;
};

struct CoralForkLoc { float rho, s, ang, psi; vec3 t; };

struct CoralForkCup { float d, bore, rim, pit, septa, id, rcRef; };

const vec4 coralData0[28] = vec4[28](
    vec4(1.0258903503417969, -0.800000011920929, -0.2237158715724945, 0.9770385026931763),
    vec4(2.8524537086486816, 5.013754367828369, -0.62203449010849, 0.7511543035507202),
    vec4(3.499574899673462, 8.586418151855469, -0.7631521821022034, 0.4515647888183594),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(5.345259666442871, 6.187746524810791, 1.5686838626861572, 0.6973442435264587),
    vec4(4.619643211364746, 10.085508346557617, -2.976273536682129, 0.3492417633533478),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(-0.28034189343452454, -0.800000011920929, 1.0118836164474487, -0.2669923007488251),
    vec4(-0.7386207580566406, 5.520174026489258, 2.6660239696502686, -0.9230508804321289),
    vec4(-0.8693178296089172, 8.498161315917969, 3.137770175933838, -0.24945442378520966),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(-3.5399763584136963, 6.960935592651367, 3.8334779739379883, -0.8763911128044128),
    vec4(-1.5252535343170166, 10.082178115844727, 5.68412446975708, -0.2810624837875366),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(-0.6530562043190002, -0.800000011920929, -0.8222028613090515, -0.621958315372467),
    vec4(-1.7867438793182373, 4.657789707183838, -2.2495243549346924, 0.32667794823646545),
    vec4(-2.1144840717315674, 7.4000959396362305, -2.66215181350708, -0.6357915997505188),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(-0.7752219438552856, 6.393519401550293, -5.176032066345215, 0.33323320746421814),
    vec4(-3.599203109741211, 8.65313720703125, -4.46462345123291, -0.6904977560043335),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0));

const vec4 coralData1[28] = vec4[28](
    vec4(-0.21306274831295013, 1.2326133251190186, 1.4070537090301514, 2.9706525802612305),
    vec4(0.6601266264915466, 0.08219277858734131, 0.9363386034965515, 1.2242357730865479),
    vec4(-0.8922383189201355, 0.34954285621643066, 1.0299111604690552, 1.0507502555847168),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.7167363166809082, -0.40056729316711426, 0.7446833848953247, 0.7369371652603149),
    vec4(-0.9370326399803162, -0.36534905433654785, 0.757009744644165, 0.7291200757026672),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.96369868516922, 1.2812745571136475, 1.4240851402282715, 3.0815916061401367),
    vec4(0.38467779755592346, 0.2338193655014038, 0.9894078969955444, 1.253600001335144),
    vec4(0.9683865308761597, 0.3351168632507324, 1.0248620510101318, 1.0625416040420532),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.4816000163555145, -0.4427785277366638, 0.7299094200134277, 0.7278918027877808),
    vec4(0.9596894979476929, -0.2459394931793213, 0.7988030910491943, 0.744572639465332),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(-0.7830503582954407, 1.2176399230957031, 1.40181303024292, 2.7256345748901367),
    vec4(-0.9451357126235962, 0.3056424856185913, 1.0145460367202759, 1.271714448928833),
    vec4(-0.7718607187271118, 0.3139911890029907, 1.0174680948257446, 1.058335781097412),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(-0.9428444504737854, -0.14780908823013306, 0.833148717880249, 0.7706668972969055),
    vec4(-0.723334550857544, -0.28627586364746094, 0.7846853733062744, 0.7461580038070679),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0));

const vec4 coralData2[28] = vec4[28](
    vec4(29.801828384399414, 6.683969020843506, 14.853263854980469, 0.33000001311302185),
    vec4(3.0951383113861084, 2.0069525241851807, 5.874887466430664, 0.33000001311302185),
    vec4(3.1553525924682617, 1.5731186866760254, 4.7706708908081055, 0.33000001311302185),
    vec4(0.0, 0.0, -1.0, 0.0),
    vec4(0.7432977557182312, 0.30349451303482056, 1.8916939496994019, 0.33000001311302185),
    vec4(0.9291819334030151, 0.5455057621002197, 2.3175013065338135, 0.33000001311302185),
    vec4(0.0, 0.0, -1.0, 0.0),
    vec4(37.76180648803711, 6.933581829071045, 15.407958984375, 0.33000001311302185),
    vec4(3.3068149089813232, 1.8002338409423828, 5.552425384521484, 0.33000001311302185),
    vec4(3.3022239208221436, 1.7213056087493896, 5.061540126800537, 0.33000001311302185),
    vec4(0.0, 0.0, -1.0, 0.0),
    vec4(0.8062791228294373, 0.4277362823486328, 2.101141929626465, 0.33000001311302185),
    vec4(0.893752932548523, 0.3966673016548157, 2.074981689453125, 0.33000001311302185),
    vec4(0.0, 0.0, -1.0, 0.0),
    vec4(25.89879035949707, 6.132678508758545, 13.628173828125, 0.33000001311302185),
    vec4(3.716867446899414, 1.9487195014953613, 5.855334758758545, 0.33000001311302185),
    vec4(2.7873706817626953, 1.3382599353790283, 4.357446670532227, 0.33000001311302185),
    vec4(0.0, 0.0, -1.0, 0.0),
    vec4(0.8939322829246521, 0.3011118173599243, 1.9486886262893677, 0.33000001311302185),
    vec4(0.7793170809745789, 0.27393120527267456, 1.8547075986862183, 0.33000001311302185),
    vec4(0.0, 0.0, -1.0, 0.0),
    vec4(0.0, 0.0, -1.0, 0.0),
    vec4(0.0, 0.0, -1.0, 0.0),
    vec4(0.0, 0.0, -1.0, 0.0),
    vec4(0.0, 0.0, -1.0, 0.0),
    vec4(0.0, 0.0, -1.0, 0.0),
    vec4(0.0, 0.0, -1.0, 0.0),
    vec4(0.0, 0.0, -1.0, 0.0));

const vec4 coralData3[28] = vec4[28](
    vec4(0.0, 0.0, 0.0, 6.110510349273682),
    vec4(1.0, 1.0, 0.2465631067752838, 3.642430305480957),
    vec4(2.0, 1.0, 0.2454368770122528, 2.9578158855438232),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(5.0, 2.0, 0.20354081690311432, -1000.0),
    vec4(6.0, 2.0, 0.20476733148097992, -1000.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(16.0, 0.0, 0.0, 6.552048206329346),
    vec4(17.0, 1.0, 0.24637582898139954, 3.4425036907196045),
    vec4(18.0, 1.0, 0.2455173134803772, 3.138154983520508),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(21.0, 2.0, 0.20414505898952484, -1000.0),
    vec4(22.0, 2.0, 0.20406967401504517, -1000.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(32.0, 0.0, 0.0, 5.75831937789917),
    vec4(33.0, 1.0, 0.24662509560585022, 3.630307674407959),
    vec4(34.0, 1.0, 0.2439749538898468, 2.7016170024871826),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(37.0, 2.0, 0.20370543003082275, -1000.0),
    vec4(38.0, 2.0, 0.20343394577503204, -1000.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0));

const vec4 coralData4[28] = vec4[28](
    vec4(9.744991302490234, -1000.0, 0.24317343533039093, 0.24095706641674042),
    vec4(-1000.0, -1000.0, 0.11508017033338547, 0.0),
    vec4(-1000.0, -1000.0, 0.11647128313779831, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(-1000.0, -1000.0, 0.0, 0.0),
    vec4(-1000.0, -1000.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(9.570435523986816, -1000.0, 0.24280424416065216, 0.2411150336265564),
    vec4(-1000.0, -1000.0, 0.11576444655656815, 0.0),
    vec4(-1000.0, -1000.0, 0.11567897349596024, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(-1000.0, -1000.0, 0.0, 0.0),
    vec4(-1000.0, -1000.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(8.551487922668457, -1000.0, 0.2432957887649536, 0.23809513449668884),
    vec4(-1000.0, -1000.0, 0.11526638269424438, 0.0),
    vec4(-1000.0, -1000.0, 0.11495933681726456, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(-1000.0, -1000.0, 0.0, 0.0),
    vec4(-1000.0, -1000.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0));

const vec4 coralData5[28] = vec4[28](
    vec4(0.0, 0.331773579120636, 0.9433590769767761, 0.16301189363002777),
    vec4(0.0, 0.9966240525245667, 0.0821002647280693, 0.5927408337593079),
    vec4(0.0, 0.9395293593406677, 0.34246835112571716, 0.514894962310791),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.9208399057388306, -0.3899407982826233, 0.7353025674819946),
    vec4(0.0, 0.9339991211891174, -0.3572753369808197, 0.7268928289413452),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.285493940114975, 0.9583805203437805, 0.14618544280529022),
    vec4(0.0, 0.9727885723114014, 0.23169463872909546, 0.5491847395896912),
    vec4(0.0, 0.9443718791007996, 0.32887953519821167, 0.519216775894165),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.9035646915435791, -0.42845168709754944, 0.7452347874641418),
    vec4(0.0, 0.9699090123176575, -0.24346765875816345, 0.6975647807121277),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.34586113691329956, 0.9382857084274292, 0.1681802123785019),
    vec4(0.0, 0.9536538124084473, 0.3009059429168701, 0.5280054807662964),
    vec4(0.0, 0.951108455657959, 0.30885714292526245, 0.5255216956138611),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.9890961050987244, -0.14727146923542023, 0.6725488901138306),
    vec4(0.0, 0.9593021273612976, -0.2823816239833832, 0.7076106071472168),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0));

const vec4 coralData6[28] = vec4[28](
    vec4(0.9866241216659546, 0.0, 0.0, 0.0),
    vec4(0.8053932785987854, 0.0, 0.0, 0.0),
    vec4(0.8572532534599304, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.6777390241622925, 0.0, 0.0, 0.0),
    vec4(0.6867509484291077, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.9892572164535522, 0.0, 0.0, 0.0),
    vec4(0.8357009887695312, 0.0, 0.0, 0.0),
    vec4(0.8546425700187683, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.6668021082878113, 0.0, 0.0, 0.0),
    vec4(0.716521680355072, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.9857562780380249, 0.0, 0.0, 0.0),
    vec4(0.8492409586906433, 0.0, 0.0, 0.0),
    vec4(0.850780189037323, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.7400527000427246, 0.0, 0.0, 0.0),
    vec4(0.7066025733947754, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0));

const vec4 coralFork_cS[28] = vec4[28](
    vec4(2.669527053833008, 6.413181304931641, -0.5821436643600464, 8.331010818481445),
    vec4(4.598285675048828, 6.49724006652832, 0.9122309684753418, 3.538411855697632),
    vec4(4.341098785400391, 10.12310791015625, -2.4506475925445557, 3.1486148834228516),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(5.9363861083984375, 6.215865135192871, 2.1762490272521973, 1.3159536123275757),
    vec4(4.977199077606201, 10.238792419433594, -3.9356131553649902, 1.5290067195892334),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(-0.6887503266334534, 6.736486434936523, 2.486018419265747, 8.59835433959961),
    vec4(-2.6795594692230225, 7.118018627166748, 3.474902629852295, 3.3768999576568604),
    vec4(-1.3273239135742188, 10.111923217773438, 4.914487361907959, 3.1425888538360596),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(-4.354819297790527, 7.011439323425293, 4.281255722045898, 1.416056752204895),
    vec4(-1.7862006425857544, 10.255352973937988, 6.575130462646484, 1.4137524366378784),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(-1.6492836475372314, 5.802235126495361, -2.076460838317871, 7.7102437019348145),
    vec4(-1.0876860618591309, 6.467628479003906, -4.272019386291504, 3.5369231700897217),
    vec4(-3.1758105754852295, 8.726552963256836, -3.9471335411071777, 2.8108773231506348),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(-0.4823126494884491, 6.5896759033203125, -6.00478458404541, 1.3555101156234741),
    vec4(-4.179345607757568, 8.742640495300293, -5.072354316711426, 1.3030767440795898),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0),
    vec4(0.0, 0.0, 0.0, 0.0));

struct CoralForkHit { float d, d1, d2; int nb; };

const vec3 specimenEye = vec3(1.65, 1.14, 2.35), specimenTarget = vec3(0.0, 0.76, 0.0);

const float specimenRadius = 1.66, specimenFloor = -0.015;

const float specimenGloss = 30.0, specimenSpecular = 0.14;

uniform vec2 uResolution;

struct GalleryState {
    vec4 galleryPixel;
    vec4 fragColor;
};

CoralForkSpec coralForkSpec() {
    return CoralForkSpec(3., 2., 70., 8., .5, 20., .65,
                         15., 5.6, 2.2,
                         .33, .03, 2.,
                         .2, .08, .9, .1,
                         12., .1, .16, 40., .5, 2., .2, .55, .25,
                         .5, 3.4, .3, 1.05, 0., 0.);
}

float hash11(float p) { p = fract(p * .1031); p *= p + 33.33; p *= p + p; return fract(p); }

float smin(float a, float b, float k) { float h = max(k - abs(a - b), 0.) / k; return min(a, b) - h * h * k * .25; }

float sat(float x) { return clamp(x, 0., 1.); }

float fallstep(float lo, float hi, float x) { return 1. - smoothstep(lo, hi, x); }

float coralFork_hash(float id, float k, float seed) { return hash11(id * 7.137 + k * 1.913 + seed * 13.37 + .1234); }

float coralFork_arc(CoralForkBr b) { return b.rc * (b.e1 - b.e0); }

vec3 coralFork_at(CoralForkBr b, float s, out float ang) {
    vec2 d0 = b.cs.xy, A = b.l1 * d0, q;
    float arc = coralFork_arc(b);
    s = clamp(s, 0., b.L);
    if (s <= b.l1) { q = s * d0; ang = b.e0; }
    else {
        vec2 C = A + b.rc * vec2(-d0.y, d0.x);
        if (s <= b.l1 + arc && b.rc > 0.) { ang = b.e0 + (s - b.l1) / b.rc; q = C + b.rc * vec2(sin(ang), -cos(ang)); }
        else {
            vec2 B = b.rc > 0. ? C + b.rc * vec2(b.cs.w, -b.cs.z) : A;
            ang = b.e1; q = B + (s - b.l1 - arc) * b.cs.zw;
        }
    }
    return b.o + vec3(b.h.x * q.x, q.y, b.h.y * q.x);
}

CoralForkLoc coralFork_locate(CoralForkBr b, vec3 q) {
    vec3 v = q - b.o;
    vec2 q2 = vec2(dot(v.xz, b.h), v.y);
    float w = dot(v.xz, vec2(-b.h.y, b.h.x));
    vec2 d0 = b.cs.xy, d1 = b.cs.zw;
    float arc = coralFork_arc(b);
    float t = clamp(dot(q2, d0), 0., b.l1);
    vec2 bc = t * d0, A = b.l1 * d0, B = A;
    float bd = dot(q2 - bc, q2 - bc), bs = t, ba = b.e0;
    vec2 T2 = d0;
    if (b.rc > 0.) {
        vec2 C = A + b.rc * vec2(-d0.y, d0.x);
        B = C + b.rc * vec2(d1.y, -d1.x);
        vec2 m = q2 - C;
        if (dot(m, d0) > 0. && dot(m, d1) < 0.) {
            float lm = length(m);
            float dr = lm - b.rc;
            float dd = dr * dr;
            if (dd < bd) {
                float ph = atan(m.x, -m.y);
                vec2 mn = m / max(lm, 1e-6);
                bd = dd; bc = C + b.rc * mn; bs = b.l1 + b.rc * (ph - b.e0); ba = ph; T2 = vec2(-mn.y, mn.x);
            }
        }
    }
    t = clamp(dot(q2 - B, d1), 0., b.l2);
    vec2 c = B + t * d1;
    float dd = dot(q2 - c, q2 - c);
    if (dd < bd) { bd = dd; bc = c; bs = b.l1 + arc + t; ba = b.e1; T2 = d1; }
    vec2 o2 = q2 - bc;
    CoralForkLoc l;
    l.rho = sqrt(bd + w * w); l.s = bs; l.ang = ba;
    float nn = dot(o2, vec2(-T2.y, T2.x));
    l.psi = abs(nn) + abs(w) > 1e-7 ? atan(w, nn) : 0.;
    l.t = vec3(b.h.x * T2.x, T2.y, b.h.y * T2.x);
    return l;
}

float coralFork_radius(CoralForkBr b, float s, CoralForkSpec sp) {
    float s0 = clamp(s, 0., b.L), pe = max(sp.pipe, 1.);
    float a = (pe == 2. ? b.rt * b.rt : pow(b.rt, pe)) * (1. + max(sp.taper, 0.) * (b.L - s0));
    float wd = .8 * b.rt;
    a += b.fa.x * fallstep(b.fs.x - wd, b.fs.x + wd, s0)
       + b.fa.y * fallstep(b.fs.y - wd, b.fs.y + wd, s0)
       + b.fa.z * fallstep(b.fs.z - wd, b.fs.z + wd, s0);
    float r = pe == 2. ? sqrt(a) : pow(a, 1. / pe);
    float ax = min(sp.axialRadius, b.rt);
    float f = sat((b.L - s0 - .15) / max(sp.axialLength, .05));
    return mix(ax, r, f * f * (3. - 2. * f));
}

float coralFork_spacing(CoralForkSpec s) { return 1. / sqrt(max(s.density, 1e-3)); }

float coralFork_F(float s, float L, CoralForkSpec sp) {
    float Z = max(sp.immature, .1), z0 = L - Z, c = max(sp.crowd, 0.), sp0 = coralFork_spacing(sp);
    float x = max(s - z0, 0.);
    float e = x <= Z ? x * x / (2. * Z) : Z * .5 + (x - Z);
    return (s + c * e) / sp0;
}

float coralFork_dF(float s, float L, CoralForkSpec sp) {
    float Z = max(sp.immature, .1);
    return (1. + max(sp.crowd, 0.) * sat((s - L + Z) / Z)) / coralFork_spacing(sp);
}

float coralFork_Finv(float f, float L, CoralForkSpec sp) {
    float Z = max(sp.immature, .1), z0 = L - Z, c = max(sp.crowd, 0.), y = f * coralFork_spacing(sp);
    if (y <= z0 || c < 1e-4) return y;
    float k = c / Z;
    float x = (-1. + sqrt(1. + 2. * k * (y - z0))) / k;
    if (x <= Z) return z0 + x;
    return (y + c * (z0 + .5 * Z)) / (1. + c);
}

float smax(float a, float b, float k) { return -smin(-a, -b, k); }

void coralFork_cup(vec3 lp, float rc, float H, float tana, vec3 a, vec3 nc, float lipc, float id, bool masks, inout CoralForkCup c) {
    if (rc <= 1e-5) return;
    float len = H / a.z;
    vec3 Bs = vec3(-.5 * H * tana, 0., 0.), local_E = Bs + a * len, B = Bs - a * rc;
    vec3 v = lp - B;
    float va = dot(v, a);
    float t = clamp(va, 0., len + rc);
    float rad = rc * (1. + .3 * fallstep(0., 1.2 * rc, t - rc));
    float d = length(v - a * t) - rad;
    d = smax(d, dot(lp - (local_E - a * lipc * rc), nc), .35 * rc);
    vec3 w = lp - local_E;
    float al = va - (len + rc);
    float rr = sqrt(max(dot(w, w) - al * al, 0.)), rb = .5 * rc;
    c.bore = min(c.bore, max(rr - rb, max(-al - len - .06, al - rc)));
    if (d < c.d) {
        c.d = d; c.id = id;
        if (masks) {
            float top = sat((va - rc) / max(len + rc, 1e-4));
            c.rim = smoothstep(.45, .95, top) * smoothstep(rb * .9, rb * 1.4, rr);
            c.pit = fallstep(rb * .9, rb * 1.25, rr) * smoothstep(-.4 * len - .05, .2 * rc, -al);
            c.pit *= smoothstep(.25, .7, rc / max(c.rcRef, 1e-4));
            vec3 perp = w - a * al;
            vec3 ex = vec3(a.z, 0., -a.x);
            float ang = atan(perp.y, dot(perp, ex));
            c.septa = c.pit * smoothstep(.55, .95, abs(cos(6. * ang))) * smoothstep(.4 * rb, rb, rr);
        }
    }
}

CoralForkBr specimenBranch(int index) { return CoralForkBr(vec3(coralData0[index].x, coralData0[index].y, coralData0[index].z), vec2(coralData0[index].w, coralData1[index].x), coralData1[index].y, coralData1[index].z, coralData1[index].w, coralData2[index].x, coralData2[index].y, coralData2[index].z, coralData2[index].w, coralData3[index].x, coralData3[index].y, coralData3[index].z, vec3(coralData3[index].w, coralData4[index].x, coralData4[index].y), vec3(coralData4[index].z, coralData4[index].w, coralData5[index].x), vec4(coralData5[index].y, coralData5[index].z, coralData5[index].w, coralData6[index].x)); }

float coralFork_exit(CoralForkBr b) { return b.level == 0. ? 0. : max(b.l1 - (b.level == 1. ? .5 : .3), 0.); }

int coralFork_nStems(CoralForkSpec s) { return int(clamp(floor(s.stems + .5), 1., 4.)); }

int coralFork_nLat(CoralForkSpec s) { return int(clamp(floor(s.laterals + .5), 0., 3.)); }

vec2 coralFork_locateDS(CoralForkBr b, vec3 q) {
    vec3 v = q - b.o;
    vec2 q2 = vec2(dot(v.xz, b.h), v.y);
    float w = dot(v.xz, vec2(-b.h.y, b.h.x));
    vec2 d0 = b.cs.xy, d1 = b.cs.zw;
    float arc = coralFork_arc(b);
    float t = clamp(dot(q2, d0), 0., b.l1);
    vec2 A = b.l1 * d0, B = A;
    vec2 dq = q2 - t * d0;
    float bd = dot(dq, dq), bs = t;
    if (b.rc > 0.) {
        vec2 C = A + b.rc * vec2(-d0.y, d0.x);
        B = C + b.rc * vec2(d1.y, -d1.x);
        vec2 m = q2 - C;
        if (dot(m, d0) > 0. && dot(m, d1) < 0.) {
            float lm = length(m);
            float dr = lm - b.rc;
            float dd = dr * dr;
            if (dd < bd) { bd = dd; bs = b.l1 + b.rc * (atan(m.x, -m.y) - b.e0); }
        }
    }
    t = clamp(dot(q2 - B, d1), 0., b.l2);
    dq = q2 - (B + t * d1);
    float dd = dot(dq, dq);
    if (dd < bd) { bd = dd; bs = b.l1 + arc + t; }
    return vec2(sqrt(bd + w * w), bs);
}

float coralFork_branchDistDS(CoralForkBr b, vec3 q, CoralForkSpec s, out float sOut) {
    vec2 ds = coralFork_locateDS(b, q);
    sOut = ds.y;
    float d = ds.x - coralFork_radius(b, ds.y, s);
    if (ds.y > b.L - 1.5 && s.axialCalice > 0.) {
        float ang;
        vec3 v = q - coralFork_at(b, b.L, ang);
        vec3 tT = vec3(b.h.x * b.cs.z, b.cs.w, b.h.y * b.cs.z), bn = vec3(-b.h.y, 0., b.h.x);
        float al = dot(v, tT);
        vec3 pp = v - tT * al;
        float rr = length(pp);
        float rcal = min(s.axialCalice, .5 * min(s.axialRadius, b.rt));
        float sep = max(s.septa, 0.) * rcal * smoothstep(.4 * rcal, rcal, rr)
                  * (.5 + .5 * cos(6. * atan(dot(pp, cross(tT, bn)), dot(pp, bn))));
        float bore = max(rr - rcal + sep, -al - 3.5 * rcal);
        d = smax(d, -bore, .25 * rcal);
    }
    return d;
}

float coralFork_lmax1(CoralForkSpec s) { return s.lateralLength * 1.1 * 1.1; }

float coralFork_rmax(CoralForkSpec s) {
    float pe = max(s.pipe, 1.), fac = (4. + s.taper * 40.) * 1.6;
    return pe == 2. ? s.tipRadius * sqrt(fac) : s.tipRadius * pow(fac, 1. / pe);
}

CoralForkHit coralFork_skeleton(vec3 q, float growth, CoralForkSpec s) {
    CoralForkHit h;
    h.d = 1e9; h.d1 = 1e9; h.d2 = 1e9; h.nb = -1;
    int n = coralFork_nStems(s), nL = coralFork_nLat(s);
    float webW = CORALFORK_WEBW;
    float lm1 = coralFork_lmax1(s), lm2 = max(s.budLength, 0.) * 1.15 * sat(growth), rmx = coralFork_rmax(s);
    float Lst = s.height * 1.1;
    float lbAll = length(q - vec3(0., .5 * Lst - .8, 0.)) - (.65 * Lst + s.rootRadius + lm1 + lm2 + rmx);
    if (lbAll > 8.) { h.d = lbAll; return h; }
    float ls;
    for (int i = 0; i < 4; i++) {
        if (i >= n) break;
        int i0 = i * 7;
        vec4 sp0 = coralFork_cS[i0];
        vec3 dv0 = q - sp0.xyz;
        float thr0 = max(h.d, h.d1 + webW) + sp0.w;
        if (thr0 > 0. && dot(dv0, dv0) > thr0 * thr0) continue;
        float dS = coralFork_branchDistDS(specimenBranch(i0), q, s, ls);
        if (dS < h.d1) { h.d2 = h.d1; h.d1 = dS; h.nb = i0; } else h.d2 = min(h.d2, dS);
        float dT = dS;
        for (int j = 0; j < 3; j++) {
            if (j >= nL) break;
            int il = i0 + 1 + j, ib = i0 + 4 + j;
            float kl = specimenBranch(il).k;
            vec4 spl = coralFork_cS[il];
            vec3 dvl = q - spl.xyz;
            float thrl = max(dT + kl, h.d1 + webW) + spl.w;
            if (thrl > 0. && dot(dvl, dvl) > thrl * thrl) continue;
            float dL = coralFork_branchDistDS(specimenBranch(il), q, s, ls);
            float rL = dL + max(coralFork_exit(specimenBranch(il)) - ls, 0.);
            if (rL < h.d1) { h.d2 = h.d1; h.d1 = rL; h.nb = il; } else h.d2 = min(h.d2, rL);
            if (specimenBranch(ib).L > 0.) {
                float kb = specimenBranch(ib).k;
                vec4 spb = coralFork_cS[ib];
                vec3 dvb = q - spb.xyz;
                float thrb = max(dL + kb, h.d1 + webW) + spb.w;
                if (thrb <= 0. || dot(dvb, dvb) < thrb * thrb) {
                    float dB = coralFork_branchDistDS(specimenBranch(ib), q, s, ls);
                    float rB = dB + max(coralFork_exit(specimenBranch(ib)) - ls, 0.);
                    if (rB < h.d1) { h.d2 = h.d1; h.d1 = rB; h.nb = ib; } else h.d2 = min(h.d2, rB);
                    dL = smin(dL, dB, kb);
                }
            }
            dT = smin(dT, dL, kl);
        }
        h.d = min(h.d, dT);
    }
    return h;
}

CoralFork coralFork_core(vec3 q, float growth, CoralForkSpec s, float hSub, int mode, float dcr) {
    CoralForkHit h = coralFork_skeleton(q, growth, s);
    CoralFork r;
    r.d = dcr < 1e8 ? smin(dcr, h.d, .9) : h.d;
    r.polyp = 0.; r.rim = 0.; r.pit = 0.; r.septa = 0.; r.corallite = -1.; r.body = 0.;
    r.branch = -1.; r.level = 0.; r.axial = 0.; r.azimuth = 0.; r.radius = 0.; r.age = 1e3; r.tip = 0.; r.relief = 0.;
    r.tangent = vec3(0., 1., 0.);
    if (dcr < h.d) r.body = 1.;
    if (h.d1 > 1e8 || mode == 2) return r;
    CoralForkBr b = specimenBranch(h.nb);
    CoralForkLoc l = coralFork_locate(b, q);
    r.branch = b.id; r.level = b.level; r.axial = l.s; r.azimuth = l.psi;
    r.radius = coralFork_radius(b, l.s, s); r.age = b.L - l.s; r.tangent = l.t;
    r.tip = fallstep(0., 1.8, r.age);
    float wa = sat((h.d2 - h.d1) / CORALFORK_WEBW), wb = sat((hSub - .3) / 1.3);
    float W = wa * wa * (3. - 2. * wa) * wb * wb * (3. - 2. * wb);
    r.relief = W;
    if (mode == 1 && r.body < .5 && r.age < 1.2 && s.axialCalice > 0.) {
        float ang;
        vec3 v = q - coralFork_at(b, b.L, ang);
        vec3 tT = vec3(b.h.x * b.cs.z, b.cs.w, b.h.y * b.cs.z), bn = vec3(-b.h.y, 0., b.h.x);
        vec3 pp = v - tT * dot(v, tT);
        float rr = length(pp);
        float rcal = min(s.axialCalice, .5 * min(s.axialRadius, b.rt));
        float ra = min(s.axialRadius, b.rt);
        float pit = fallstep(.9 * rcal, 1.3 * rcal, rr) * fallstep(.5, 1.2, r.age);
        r.pit = pit;
        r.rim = smoothstep(1.1 * rcal, 1.6 * rcal, rr) * fallstep(.85 * ra, 1.1 * ra, rr) * fallstep(.3, .6, r.age);
        float sa = atan(dot(pp, cross(tT, bn)), dot(pp, bn));
        r.septa = pit * smoothstep(.6, .95, .5 + .5 * cos(6. * sa)) * smoothstep(.4 * rcal, rcal, rr);
        r.polyp = pit;
    }
    if (mode == 2 || s.density <= 0. || s.coralliteRadius <= 0.) return r;
    float sp0 = coralFork_spacing(s), spmin = sp0 / (1. + max(s.crowd, 0.));
    float jit = clamp(s.jitter, 0., .5);
    float win = (1.5 - .5 * jit) * spmin * .85;
    float rcB = min(min(s.coralliteRadius, .38 * sp0), .857 * win / (1.3 * 1.15 * 1.12));
    float rcm = rcB * 1.15 * 1.12;
    float tana = tan(clamp(s.tilt, 0., 60.) * CORALFORK_DEG);
    float prB = min(max(s.protrude, 0.), 2. * max(win - 1.3 * rcm, 0.) / max(tana, 1e-3) / 1.2);
    vec3 ax = normalize(vec3(tana, 0., 1.));
    float lip = sat(s.lip);
    vec3 nc = normalize(ax + vec3(.9 * lip, 0., -.4 * lip));
    float lipc = .25 + .35 * lip;
    float Hm = prB * 1.2;
    float reach = rcm * 1.3;
    float Lmin = max(min((1.5 - .5 * jit) * spmin - reach - .5 * Hm * tana, (1.5 - .5 * jit) * .857 * spmin - reach), .02);
    float Lskip = max(1.2 * sp0, Lmin);
    float z = l.rho - r.radius;
    float sT = Hm + rcm;
    if (z - sT >= Lskip) { r.d = min(r.d, z - sT); return r; }
    float u = coralFork_F(l.s, b.L, s), k0 = floor(u);
    float xs = 1. / coralFork_dF(l.s, b.L, s);
    float clear = .15 + .2 * max(s.axialLength, .2);
    float Lloc = (min(u - k0 + 1.5, k0 + 2.5 - u) - .5 * jit) * xs - reach - .5 * Hm * tana;
    CoralForkCup c;
    c.d = 1e9; c.bore = 1e9; c.rim = 0.; c.pit = 0.; c.septa = 0.; c.id = -1.;
    c.rcRef = rcB;
    for (int dki = 0; dki < 3; dki++) {
        int dk = dki == 0 ? 0 : (dki == 1 ? -1 : 1);
        float k = k0 + float(dk);
        float sk = coralFork_Finv(k + .5, b.L, s);
        if (sk < -.5 * sp0) continue;
        float rk = coralFork_radius(b, sk, s);
        float spk = 1. / coralFork_dF(sk, b.L, s);
        float nk = max(3., floor(local_TAU * rk / spk + .5));
        float off = fract(k * .381966 + coralFork_hash(b.id, 13., s.seed));
        float ag = b.L - sk;
        float size = mix(.6, 1., smoothstep(clear, clear + max(s.immature, .1), ag)) * smoothstep(.6 * clear, clear, ag);
        float wearF = 1. - sat(s.wear) * smoothstep(4., 10., ag);
        float cpos = l.psi * nk / local_TAU - off, j0 = floor(cpos + .5);
        float xk = (abs(u - k - .5) - .5 * jit) * xs - reach - .5 * Hm * tana;
        if (nk > 3.5) Lloc = min(Lloc, max(xk, (min(cpos - j0 + 2., j0 + 2. - cpos) - .5 * jit) * l.rho * local_TAU / nk - reach));
        if (size * W <= 1e-5) continue;
        float rcScale = rcB * size * W * mix(1., 1.12, 1. - wearF);
        float rcMax = rcScale * 1.15;
        float hScale = prB * size * sqrt(size) * wearF * W;
        float tauOverNk = local_TAU / nk;
        for (int dji = 0; dji < 3; dji++) {
            int dj = dji == 0 ? 0 : (dji == 1 ? -1 : 1);
            float jj = j0 + float(dj), jm = mod(jj, nk);
            float hid = b.id * 131. + k * 17.3 + jm;
            float h2 = coralFork_hash(hid, 22., s.seed);
            float pc = (jj + off + jit * (h2 - .5)) * tauOverNk;
            float dp = l.psi - pc; dp -= local_TAU * floor(dp / local_TAU + .5);
            float ly = l.rho * dp;
            float ay = abs(ly);
            if (ay - 1.3 * rcMax >= c.d && ay - .5 * rcMax >= c.bore) continue;
            float h1 = coralFork_hash(hid, 21., s.seed);
            float h3 = coralFork_hash(hid, 23., s.seed), h4 = coralFork_hash(hid, 24., s.seed);
            float uc = k + .5 + jit * (h1 - .5);
            vec3 lp = vec3((u - uc) * xs, ly, z);
            float rc = rcScale * (.85 + .3 * h3);
            float H = hScale * (.8 + .4 * h4);
            coralFork_cup(lp, rc, H, tana, ax, nc, lipc, mode == 1 ? hash11(hid + s.seed) : 0., mode == 1, c);
        }
    }
    float gW = (Hm + 1.3 * rcm) * (18. * wa * (1. - wa) / CORALFORK_WEBW + 6. * wb * (1. - wb) / 1.3);
    c.d /= 1. + gW;
    r.d = max(min(min(r.d, c.d), max(z - sT, clamp(Lloc, Lmin, Lskip))), -c.bore);
    if (mode == 0 || r.body > .5) return r;
    float near = fallstep(.01, .05, c.d);
    if (c.d < .05) r.corallite = c.id;
    r.rim = max(r.rim, c.rim * near); r.pit = max(r.pit, c.pit * near); r.septa = max(r.septa, c.septa * near);
    r.polyp = r.pit;
    return r;
}

CoralFork coralFork(vec3 p, float scale, float growth, CoralForkSpec s) {
    float sc = 10. / max(scale, 1e-4);
    vec3 q = p * sc;
    CoralFork r = coralFork_core(q, growth, s, q.y, 1, 1e9);
    r.d /= sc;
    r.tangent = normalize(r.tangent);
    return r;
}

CoralFork coralFork(vec3 p, float scale, float growth) { return coralFork(p, scale, growth, coralForkSpec()); }

float specimenDistance(vec3 p) { return coralFork(p,1.,.92).d; }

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

CoralForkLook coralForkLook(CoralFork c, CoralForkSpec s, vec3 q) {
    float n1 = vnoise(q * 2.1), n2 = vnoise(q * 9.), n3 = vnoise(q * 37.);
    vec3 tissue = mix(vec3(.47, .31, .15), vec3(.66, .49, .26), .65 * n1 + .35 * n2);
    tissue *= (.92 + .16 * n3) * mix(.85, 1., c.relief);
    vec3 tipC = mix(vec3(.88, .84, .78), vec3(.86, .80, .84), n2);
    vec3 col = mix(tissue, tipC, c.tip * c.tip * (3. - 2. * c.tip));
    col = mix(col, mix(col, vec3(.88, .80, .64), .75), c.rim * (1. - .5 * c.tip));
    col = mix(col, mix(vec3(.30, .19, .10), vec3(.55, .45, .40), c.tip), c.pit);
    col = mix(col, col * .65, c.septa);
    vec3 skel = vec3(.93, .92, .88) * (.93 + .1 * n2);
    skel = mix(skel, vec3(.62, .60, .56), .7 * c.pit);
    col = mix(col, skel, sat(s.bleach));
    CoralForkLook lk;
    lk.albedo = col;
    lk.rough = mix(.62, .8, c.pit) + .1 * sat(s.bleach);
    lk.fuzz = (1. - sat(s.bleach)) * (1. - c.pit);
    return lk;
}

vec3 specimenAlbedo(vec3 p,vec3 n,vec3 v) {
    CoralFork branch=coralFork(p,1.,.92);
    return coralForkLook(branch,coralForkSpec(),p*10.).albedo;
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
