shader_type canvas_item;

render_mode unshaded, blend_disabled;

// Source: animal/lib/08_sea_urchin_spine_sockets.glsl. See THIRD_PARTY_NOTICES.txt.

#include "res://shaders/gallery_view.gdshaderinc"

uniform vec2 uResolution;

const float local_PI=3.14159265359, local_TAU=6.28318530718;

const vec3 KEY=vec3(-.70,-.31,.77);

struct GalleryState {
    vec4 galleryPixel;
    vec4 fragColor;
};

vec2 screen(inout GalleryState invocation){return (2.*invocation.galleryPixel.xy-uResolution)/min(uResolution.y,.95*uResolution.x);}

float pixel(){return 2./min(uResolution.y,.95*uResolution.x);}

mat2 spin(float a){float c=cos(a),s=sin(a);return mat2(vec2(c, s), vec2(-s, c));}

vec3 testSpace(vec3 p){
    vec3 q=(p-vec3(.03,.0,.01))/vec3(1.15,1.09,.77);
    q.yz=spin(-.28)*q.yz;return q;
}

float gauss(float x){return exp(-x*x);}

vec4 plates(vec3 dir){
    float a=atan(dir.y,dir.x),lat=acos(clamp(dir.z,-1.,1.));
    float unit=a*5./local_TAU+.029*sin(lat*3.);
    float u=fract(unit+.5)-.5,side=sign(u);
    float f=lat*4.25+.36*step(0.,u);
    vec2 v=vec2((abs(u)-.215)*1.255*sin(lat),(fract(f)-.5)/4.25);
    float r=length(v)*7.7;
    vec2 secondary=vec2(atan(v.y,v.x)*12./local_TAU,r);
    float beads=gauss((r-.91)/.093)*pow(.5+.5*cos(local_TAU*secondary.x),2.);
    float collar=gauss((r-.325)/.081);
    float cone=gauss(r/.44),head=gauss(r/.203),pit=gauss(r/.060);
    float pore=length(vec2((abs(abs(u)-.439)-.023)*sin(lat)*1.255,(fract(lat*12.4+.19*side)-.5)/12.4));
    float holes=gauss(pore/.0145);
    float suture=gauss((abs(fract(f)-.5)-.497)/.023)*smoothstep(.03,.13,abs(u));
    float areole=gauss(r/.68);
    float height=.033*cone+.026*head+.006*collar+.007*beads-.014*pit-.010*holes-.004*suture;
    float cap=smoothstep(.17,.32,lat);
    float apicalPores=gauss((lat-.132)/.022)*pow(.5+.5*cos(5.*a),13.);
    float apicalRim=gauss((lat-.060)/.020);
    float disc=-.024*gauss(lat/.051)+.009*apicalRim-.012*apicalPores;
    return vec4(mix(disc,height,cap),areole*cap,mix(apicalPores,holes+.72*pit,cap),beads*cap);
}

vec2 field(vec3 p){
    vec3 q=testSpace(p);float radius=length(q);
    vec4 s=plates(q/max(radius,.001));
    float shell=(radius-1.)*.72-s.x;
    float sand=p.z+.71;
    return shell<sand?vec2(shell*.77,1.):vec2(sand,0.);
}

vec3 backdrop(vec2 uv){return vec3(.235,.227,.212);}

float sat(float x){return clamp(x,0.,1.);}

float rand(vec2 cell){
    uvec2 k=uvec2(ivec2(cell)); uint h=k.x*1597334677u+k.y*3812015801u+1136930381u;
    h=(h^(h>>16u))*2246822519u;return float(h^(h>>13u))/4294967295.;
}

float noise2(vec2 p){
    vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f);
    return mix(mix(rand(i),rand(i+vec2(float(1), float(0))),f.x),mix(rand(i+vec2(float(0), float(1))),rand(i+1.),f.x),f.y);
}

float grain(vec2 p){return .52*noise2(p)+.30*noise2(3.7*p)+.18*noise2(12.6*p);}

vec3 softLight(vec3 paint,vec3 n,vec3 view,vec3 key,float spec,float polish,float shadow){
    float lit=max(0.,dot(n,key));
    vec3 halfVector=normalize(key+view);
    vec3 ambient=mix(vec3(.22,.22,.24),vec3(.56,.59,.60),.5+.5*n.z);
    vec3 light=ambient+vec3(.79,.72,.61)*lit*shadow;
    float glint=pow(max(0.,dot(n,halfVector)),polish)*spec*shadow;
    return paint*light+glint*vec3(1.,.93,.80);
}

vec3 colorHit(vec3 p,vec3 n,vec3 v,vec3 l,float sh,float id){
    if(id<.5)return softLight(vec3(.34,.325,.287)*(.81+.28*grain(p.xy*25.)),n,v,l,.03,20.,sh);
    vec3 q=normalize(testSpace(p));vec4 s=plates(q);float a=atan(q.y,q.x);
    float grit=grain(q.xy*88.+q.z*14.);
    vec3 cortex=mix(vec3(.46,.335,.305),vec3(.74,.62,.51),.30+.28*cos(5.*a)+.37*grit);
    vec3 calcite=mix(vec3(.74,.633,.49),vec3(.95,.85,.66),grit);
    vec3 color=mix(cortex,calcite,sat(s.y*.96+s.w*.73));
    color*=1.-.37*sat(s.z);
    float lat=acos(clamp(q.z,-1.,1.));
    color=mix(vec3(.29,.212,.188),color,smoothstep(.044,.062,lat));
    return softLight(color,n,v,l,.10,27.,sh);
}

vec3 surfaceNormal(vec3 p,float e){
    vec3 a=vec3(e,0,0);
    return normalize(vec3(field(p+a).x-field(p-a).x,field(p+a.yxy).x-field(p-a.yxy).x,field(p+a.yyx).x-field(p-a.yyx).x));
}

float visibility(vec3 p,vec3 light,float bias){
    float travel=bias,illumination=1.;
    for(int j=0;j<28;j++){
        float clearance=field(p+light*travel).x;
        illumination=min(illumination,13.*max(0.,clearance)/travel);
        travel+=clamp(clearance*.83,.008,.20);
        if(travel>1.65||illumination<.02)break;
    }
    return mix(.38,1.,sat(illumination));
}

vec3 traceScene(vec2 uv,vec3 eye,vec3 target,float zoom){
    vec3 view=normalize(galleryEyeZ(eye-target));
    vec3 right=normalize(cross(vec3(0,0,1),view)),up=cross(view,right);
    vec3 origin=target+view*3.7+zoom*(uv.x*right+uv.y*up);
    float travel=0.; vec2 hit=vec2(1.,0.);
    for(int i=0;i<210;i++){
        hit=field(origin-view*travel);
        if(hit.x<.0008||travel>13.)break;
        travel+=clamp(hit.x*.74,.0006,.40);
    }
    vec3 p=origin-view*travel;
    if(travel>13.)return backdrop(uv);
    vec3 normal=surfaceNormal(p,.0018);
    vec3 key=normalize(KEY);
    float shadow=visibility(p+normal*.004,key,.013);
    return colorHit(p,normal,view,key,shadow,hit.y);
}

vec3 sampleFrame(vec2 uvScreen){return traceScene(spin(-.12)*uvScreen,vec3(.68,-2.8,2.1),vec3(-.04,-.14,.27),.94);}

void galleryMain(inout GalleryState invocation){
    vec2 uv=screen(invocation);
    const vec2 taps[4]=vec2[4](vec2(-.36,-.13),vec2(.13,-.36),vec2(.36,.13),vec2(-.13,.36));
    vec3 sum=vec3(0.);
    for(int i=0;i<4;i++)sum+=sampleFrame(uv+pixel()*taps[i]);
    invocation.fragColor=vec4(.25*sum,1.);
}

void fragment() {
    GalleryState invocation;
    invocation.galleryPixel = vec4(vec2(FRAGCOORD.x, uResolution.y - FRAGCOORD.y), 0., 1.);
    galleryMain(invocation);
    COLOR = invocation.fragColor;
}
