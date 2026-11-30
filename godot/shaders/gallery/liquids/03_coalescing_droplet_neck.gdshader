shader_type canvas_item;

render_mode unshaded, blend_disabled;

// Source: liquids/lib/03_coalescing_droplet_neck.glsl. See THIRD_PARTY_NOTICES.txt.

#include "res://shaders/gallery_view.gdshaderinc"

uniform vec2 uResolution;

uniform float uTime;

struct GalleryState {
    vec4 galleryPixel;
    vec4 fragColor;
};

float pixel() { return 2.0/min(uResolution.x,uResolution.y); }

vec2 screen(inout GalleryState invocation) { return (invocation.galleryPixel.xy-.5*uResolution)*pixel(); }

vec4 finish(vec3 color) {
    return vec4(clamp(color,0.0,1.0),1.0);
}

float gauss(float v) { return exp(-v*v); }

vec3 studio(vec3 r) {
    vec3 c=mix(vec3(.067,.083,.096),vec3(.44,.57,.67),smoothstep(-.5,.85,r.y));
    float left=dot(r,normalize(vec3(-.64,.72,.23)));
    float back=dot(r,normalize(vec3(.41,.43,-.80)));
    c+=vec3(.94,1.02,1.06)*smoothstep(.82,.90,left);
    c+=vec3(1.01,.79,.51)*smoothstep(.92,.975,back);
    c*=1.0-.66*smoothstep(.89,.97,dot(r,normalize(vec3(.89,.24,.30))));
    return c;
}

vec3 cameraRay(vec2 uv,vec3 eye,vec3 target,float scale) {
    vec3 f=normalize(target-eye), right=normalize(cross(f,vec3(0,1,0)));
    return normalize(f+scale*(right*uv.x+cross(right,f)*uv.y));
}

float liquid(vec3 p,float stage) {
    vec3 a=vec3(-.378+.23*stage,-.098+.095*stage,.027);
    vec3 b=vec3(.373-.26*stage,-.083+.084*stage,-.022);
    float dA=length(p-a)-(.429-.007*stage);
    float dB=length(p-b)-(.347+.015*stage);
    float blend=.047+.275*stage;
    float t=clamp(.5+.5*(dB-dA)/blend,0.0,1.0);
    return mix(dB,dA,t)-blend*t*(1.0-t);
}

vec3 waterNormal(vec3 p,float stage) {
    vec2 e=vec2(.00065,0);
    return normalize(vec3(liquid(p+e.xyy,stage)-liquid(p-e.xyy,stage),
                          liquid(p+e.yxy,stage)-liquid(p-e.yxy,stage),
                          liquid(p+e.yyx,stage)-liquid(p-e.yyx,stage)));
}

float hash(vec2 v) {
    vec3 p=fract(v.xyx*vec3(.1031,.1030,.0973));
    p+=dot(p,p.yzx+33.33);
    return fract((p.x+p.y)*p.z);
}

float noise2(vec2 p) {
    vec2 i=floor(p), f=fract(p);
    f=f*f*(3.0-2.0*f);
    return mix(mix(hash(i),hash(i+vec2(float(1), float(0))),f.x),
               mix(hash(i+vec2(float(0), float(1))),hash(i+1.0),f.x),f.y);
}

float fbm(vec2 p) {
    mat2 octave=mat2(vec2(1.73, 1.12), vec2(-1.12, 1.73));
    float value=0.0, weight=.53;
    for(mediump int i=0;i<4;i++){
        value+=weight*noise2(p); p=octave*p+vec2(9.4,17.1); weight*=.50;
    }
    return value;
}

float inside(float d) { return 1.0-smoothstep(-.65*pixel(),.65*pixel(),d); }

vec3 plate(vec2 p,float stage) {
    float milling=fbm(p*vec2(4.1,103.0)), patina=fbm(p*4.2);
    vec3 col=mix(vec3(.385,.262,.191),vec3(.685,.508,.364),.18+.45*milling+.35*patina);
    float mark=floor(p.x/.148+.50);
    float tick=abs(p.x-.148*mark);
    float height=(mod(mark,5.0)<.1)?.228:.112;
    float line=max(tick-.0027,abs(p.y+.042-height*.5)-height*.5);
    float rule=abs(p.y+.042)-.0026;
    float engraving=min(line,rule);
    col*=1.0-.57*inside(engraving);
    col+=vec3(.065,.053,.037)*exp(-abs(engraving-.004)*290.0);
    float footprint=liquid(vec3(p.x,.0,p.y),stage);
    float shadow=liquid(vec3(p.x-.042,0,p.y+.028),stage);
    col*=1.0-.16*exp(-abs(shadow)*12.0)-.36*exp(-abs(footprint)*63.0);
    float contactLight=gauss((footprint-.018)/.010)*smoothstep(-.20,.48,p.x+.69*p.y);
    col+=vec3(.18,.146,.092)*contactLight;
    return col;
}

vec3 renderDrop(vec2 uv,float stage) {
    vec3 eye=vec3(.32,1.30,3.22);
    eye = galleryEye(eye, vec3(-.035,.16,0)); vec3 ray=cameraRay(uv,eye,vec3(-.035,.16,0),.274);
    float floorT=-eye.y/min(ray.y,-.01);
    vec3 floorP=eye+ray*floorT;
    float t=max(0.0,length(eye)-1.04);
    for(mediump int i=0;i<68;i++){
        float d=liquid(eye+ray*t,stage);
        if(d<.0005 || t>=floorT) break;
        t+=max(d*.90,.0004);
    }
    vec3 at=eye+t*ray;
    if(t>=floorT || liquid(at,stage)>.0010) return plate(floorP.xz,stage);
    vec3 n=waterNormal(at,stage);
    vec3 rr=refract(ray,n,1.0/1.333);
    vec3 substrate=at+rr*(-at.y/min(rr.y,-.001));
    float path=length(substrate-at);
    vec3 seen=plate(substrate.xz,stage)*exp(-vec3(.33,.16,.09)*path);
    if(liquid(substrate,stage)>.0){
        float tr=.004;
        for(mediump int j=0;j<48;j++){
            float depth=-liquid(at+tr*rr,stage);
            if(depth<.0005 || tr>=path) break;
            tr+=max(.001,depth*.90);
        }
        vec3 exitP=at+tr*rr, outN=waterNormal(exitP,stage);
        vec3 away=refract(rr,-outN,1.333);
        if(dot(away,away)<.01) away=reflect(rr,-outN);
        if(away.y<-.018)
            seen=plate((exitP+away*(-exitP.y/away.y)).xz,stage)*.91;
        else seen=studio(away)*.85;
    }
    float f=.023+.95*pow(1.0-max(dot(-ray,n),0.0),4.8);
    vec3 reflection=studio(reflect(ray,n));
    vec3 reflectDir=reflect(ray,n);
    float strip=gauss((reflectDir.x+.33*reflectDir.z+.29)/.125)*smoothstep(.41,.64,reflectDir.y);
    float warm=gauss((reflectDir.x-.52*reflectDir.z-.63)/.17)*smoothstep(.03,.48,reflectDir.y);
    vec3 body=mix(seen,reflection,f);
    body+=vec3(.50,.56,.56)*strip+vec3(.27,.191,.114)*warm;
    body+=vec3(.034,.046,.049)*path;
    return body;
}

void galleryMain(inout GalleryState invocation) {
    float stage=.13+.87*(1.0-exp(-.42*max(0.0,uTime)));
    vec2 p=screen(invocation);
    vec3 c=.5*(renderDrop(p+vec2(.24,-.20)*pixel(),stage)+renderDrop(p-vec2(.24,-.20)*pixel(),stage));
    invocation.fragColor=finish(c);
}

void fragment() {
    GalleryState invocation;
    invocation.galleryPixel = vec4(vec2(FRAGCOORD.x, uResolution.y - FRAGCOORD.y), 0., 1.);
    galleryMain(invocation);
    COLOR = invocation.fragColor;
}
