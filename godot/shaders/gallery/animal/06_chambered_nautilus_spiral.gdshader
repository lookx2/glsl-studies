shader_type canvas_item;

render_mode unshaded, blend_disabled;

// Source: animal/lib/06_chambered_nautilus_spiral.glsl. See THIRD_PARTY_NOTICES.txt.

#include "res://shaders/gallery_view.gdshaderinc"

uniform vec2 uResolution;

const float local_PI=3.14159265359, local_TAU=6.28318530718;

const vec3 KEY=vec3(-.65,-.46,.78);

struct GalleryState {
    vec4 galleryPixel;
    vec4 fragColor;
};

vec2 screen(inout GalleryState invocation){return (2.*invocation.galleryPixel.xy-uResolution)/min(uResolution.y,.95*uResolution.x);}

float pixel(){return 2./min(uResolution.y,.95*uResolution.x);}

mat2 spin(float a){float c=cos(a),s=sin(a);return mat2(vec2(c, s), vec2(-s, c));}

vec3 chart(vec3 p){
    vec2 q=spin(.10)*(p.xy-vec2(-.12,.08));q.y/=.93;
    float a=mod(atan(q.y,q.x)+local_TAU,local_TAU),r=max(.002,length(q));
    float mouth=1.27*exp(.168*(a-local_TAU));
    return vec3(r,a,log(r/mouth)/(.168*local_TAU));
}

vec4 shellSection(vec3 p){
    vec3 q=chart(p);float r=q.x,a=q.y,turn=q.z,w=fract(turn);
    float mouth=1.27*exp(.168*(a-local_TAU));
    float progress=a/local_TAU+floor(turn)+1.;
    float h=sqrt(max(0.,sin(local_PI*w)));
    float septum=progress*18.9+.47*sin(w*local_PI)+.08*w;
    float aperture=smoothstep(11.42,11.57,septum);
    float chamber=pow(max(0.,sin(local_PI*fract(septum))),.43);
    float cavity=h*mix(chamber,1.,aperture);
    float top=.17+.011*sin(1.8*p.x+.9*p.y);
    float floorZ=top-.46*r*cavity;
    float sheet=max(p.z-floorZ,(-.031-.39*r*h)-p.z);
    float exterior=max(max((r-mouth)-.009,p.z-top),(-.033-.42*r*h)-p.z);
    float d=max(sheet,(r-mouth)-.003);
    float cutLip=min(w,1.-w)*r;
    float sept=abs(fract(septum+.5)-.5)*r;
    float solid=max(exterior,max(min(cutLip-(.0017+.010*r),(sept-(.0018+.014*r))*(1.-aperture)+aperture),-.04-p.z));
    return vec4(min(d,solid)*.42,top,w,aperture);
}

vec2 field(vec3 p){
    vec4 s=shellSection(p);float floorD=p.z+.32;
    return s.x<floorD?vec2(s.x,1.):vec2(floorD,0.);
}

vec3 backdrop(vec2 uv){return vec3(.18,.19,.185);}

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
    if(id<.5)return softLight(vec3(.23,.245,.23)*(.92+.09*grain(p.xy*18.)),n,v,l,.02,16.,sh);
    vec3 q=chart(p);vec4 s=shellSection(p);
    float top=s.y;float depth=top-p.z, r=q.x,w=s.z;
    float edge=1.-smoothstep(.003,.022,abs(depth));
    float nacre=.5+.5*sin(3.2*q.y+11.*w+6.*p.z+noise2(p.xy*12.));
    float lightBand=.5+.5*sin(25.*w+2.*sin(4.*q.y)-4.*p.z);
    vec3 inside=mix(vec3(.47,.413,.350),vec3(.89,.843,.734),.46+.35*nacre);
    inside+=vec3(-.070,.040,.095)*lightBand*nacre;
    float stripes=pow(.5+.5*cos(18.*q.y+3.4*p.z+1.5*sin(4.*q.y)),1.65);
    vec3 rind=mix(vec3(.88,.80,.65),vec3(.52,.236,.125),stripes*.87);
    vec3 paint=mix(inside,rind,smoothstep(-.11,-.018,q.z)*smoothstep(.02,.12,depth));
    paint=mix(paint,vec3(.96,.887,.718),edge*.94);
    paint+=vec3(.048,.057,.067)*s.w*pow(max(0.,dot(n,normalize(l+v))),9.);
    paint*=.95+.065*grain(p.xy*39.);
    return softLight(paint,n,v,l,.145,40.,sh);
}

vec3 surfaceNormal(vec3 p,float e){
    vec3 a=vec3(e,0,0);
    vec3 gradient=vec3(field(p+a).x-field(p-a).x,field(p+a.yxy).x-field(p-a.yxy).x,field(p+a.yyx).x-field(p-a.yyx).x);
    return dot(gradient,gradient)>1e-15?normalize(gradient):vec3(0.,0.,1.);
}

float sat(float x){return clamp(x,0.,1.);}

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

vec3 sampleFrame(vec2 uvScreen){return traceScene(spin(.18)*uvScreen,vec3(1.25,-1.82,3.65),vec3(-.05,-.02,-.02),.96);}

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
