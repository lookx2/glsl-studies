shader_type canvas_item;

render_mode unshaded, blend_disabled;

// Source: construction/lib/05_exposed_plywood_plies.glsl. See THIRD_PARTY_NOTICES.txt.

#include "res://shaders/gallery_view.gdshaderinc"

uniform vec2 uResolution;

const float local_PI=3.14159265359;

const float GROUND=-0.005;

struct Hit {float d; mediump int id;};

struct Finish {vec3 pigment; float roughness; float metallic; float relief;};

struct GalleryState {
    float pixelSize;
    vec4 galleryPixel;
    vec4 fragColor;
};

float hash(vec2 p){
    vec3 q=fract(vec3(p.xyx)*vec3(.1031,.11369,.13787));
    q+=dot(q,q.yzx+19.19);
    return fract((q.x+q.y)*q.z);
}

float noise(vec2 p){
    vec2 i=floor(p), f=fract(p); f=f*f*(3.-2.*f);
    return mix(mix(hash(i),hash(i+vec2(float(1), float(0))),f.x),
               mix(hash(i+vec2(float(0), float(1))),hash(i+1.),f.x),f.y);
}

float grainNoise(vec2 p){return .58*noise(p)+.29*noise(p*2.13+7.)+.13*noise(p*4.43-3.);}

Finish finish(vec3 pigment,float rough,float metal,float relief){
    return Finish(clamp(pigment,.006,1.),rough,metal,relief);
}

float slab(float d,float v,float h){
    vec2 q=vec2(d,abs(v)-h);
    return min(max(q.x,q.y),0.)+length(max(q,0.));
}

float laminate(vec2 p){
    vec2 q=vec2(abs(p.x),p.y);
    q-=vec2(.84,.80);
    return length(max(q,0.))+min(max(q.x,q.y),0.)-.58;
}

Hit model(vec3 p){
    float l=laminate(p.xy);
    float d=max(abs(l)-.182,-p.y);
    d=slab(d,p.z,.93)-.005;
    float scallop=.19*exp(-1.3*(p.x-.25)*(p.x-.25));
    float bevel=p.z+scallop*(l/.182)-.93;
    d=max(d,bevel*.70);
    return Hit(d,1);
}

float fibreLength(vec2 p){
    vec2 q=vec2(abs(p.x),p.y);
    float u=q.x<.84 && q.y>.8?q.x:
            q.y<.80?.84+.58*local_PI*.5+.80-q.y:
            .84+.58*atan(q.x-.84,q.y-.80);
    return sign(p.x)*u;
}

Finish sampleFinish(inout GalleryState invocation, vec3 p,vec3 n,mediump int id){
    float l=laminate(p.xy),u=fibreLength(p.xy);
    float band=clamp((l+.183)/.366,0.,.99999)*13.;
    float sheet=floor(band);
    float along=mod(sheet,2.)<.5?u:p.z;
    float across=mod(sheet,2.)<.5?p.z:u;
    float pores=noise(vec2(along*8.+sheet,across*83.));
    float ribbon=grainNoise(vec2(along*.73,across*12.+.54*sin(along*1.72))+sheet);
    float exposed=1.-smoothstep(.170,.182,abs(l));
    vec3 pale=vec3(.88,.73,.50),russet=vec3(.62,.389,.205);
    float cutOrientation=abs(n.z)*mod(sheet,2.);
    vec3 c=mix(pale,russet,exposed*(.13+.64*cutOrientation+.12*hash(vec2(sheet,3.))));
    float glue=1.-smoothstep(.023,.117+min(.15,invocation.pixelSize*9.),min(fract(band),1.-fract(band)));
    c*=.78+.24*ribbon+.09*pores;
    c=mix(c,vec3(.32,.225,.14),glue*exposed*.62);
    return finish(c,mix(.32,.58,exposed),0.,.12*ribbon+.12*pores+.11*glue);
}

bool interval(vec3 ro,vec3 rd,float margin,out float enter,out float leave){
    vec3 safeDir=mix(vec3(.000001),rd,greaterThan(abs(rd),vec3(.000001)));
    vec3 a=(vec3(-1.7,-.12,-1.05)-margin-ro)/safeDir,b=(vec3(1.7,1.68,1.05)+margin-ro)/safeDir;
    vec3 lo=min(a,b),hi=max(a,b);
    enter=max(0.,max(lo.x,max(lo.y,lo.z)));
    leave=min(hi.x,min(hi.y,hi.z));
    return leave>=enter;
}

vec3 surfaceNormal(inout GalleryState invocation, vec3 p){
    float e=max(.0007,invocation.pixelSize*.12);
    vec2 k=vec2(1.,-1.)*e;
    return normalize(k.xyy*model(p+k.xyy).d+k.yyx*model(p+k.yyx).d+
                     k.yxy*model(p+k.yxy).d+k.xxx*model(p+k.xxx).d);
}

float shadow(vec3 p,vec3 l){
    float start,end;
    if(!interval(p,l,.95,start,end))return 1.;
    float t=max(.018,start),visible=1.;
    for(mediump int i=0;i<76;i++){
        if(t>end)break;
        float d=model(p+l*t).d;
        if(d<.001)return 0.;
        visible=min(visible,4.0*d/max(.025,t));
        t+=clamp(d*.9,.009,.48);
    }
    return smoothstep(.0,1.,visible);
}

float occlusion(vec3 p,vec3 n){
    float blocked=0.,w=1.;
    for(mediump int i=1;i<=4;i++){
        float d=.038*float(i*i);
        blocked+=w*max(0.,(d-model(p+n*d).d)/d);
        w*=.54;
    }
    return clamp(1.-.43*blocked,.28,1.);
}

vec3 studio(vec3 r,float rough){
    float sky=smoothstep(-.25,.91,r.y);
    vec3 env=mix(vec3(.10,.095,.099),vec3(.63,.72,.84),sky);
    float card=dot(r,normalize(vec3(-.75,.75,.50)));
    float edge=.085+.45*rough;
    env+=vec3(2.6,2.25,1.78)*smoothstep(.52-edge,.52+edge,card)*
         (1.-smoothstep(.65-edge,.65+edge,abs(r.x+.38*r.z)));
    env+=vec3(1.55,1.75,2.1)*smoothstep(.70-edge,.70+edge,dot(r,normalize(vec3(.8,.42,-.56))));
    return env;
}

vec3 renderSample(inout GalleryState invocation, vec2 screen){
    vec3 eye=normalize(galleryEye(vec3(2.3,3.0,7.8),vec3(0.))),right=normalize(cross(vec3(0,1,0),eye)),up=cross(eye,right);
    vec3 film=clamp(uResolution.y/max(1.,uResolution.x),.85,1.)*1.82*(screen.x*right+screen.y*up);
    vec3 ro=vec3(0.,.77,0.)+eye*9.+film;
    vec3 rd=normalize(-eye+film*.019);
    float floorT=(GROUND-ro.y)/rd.y;
    float nearT,farT,t=0.;bool found=false;Hit hit=Hit(1.,0);
    if(interval(ro,rd,0.,nearT,farT)){
        t=nearT;
        for(mediump int i=0;i<156;i++){
            if(t>min(floorT,farT))break;
            hit=model(ro+t*rd);
            if(hit.d<max(.00075,invocation.pixelSize*.10)){found=true;break;}
            t+=max(.0006,hit.d*.76);
        }
    }
    vec3 p=ro+rd*(found?t:floorT),n=vec3(0,1,0);
    Finish f;
    float ao=1.;
    if(found){
        n=surfaceNormal(invocation, p);
        f=sampleFinish(invocation, p,n,hit.id);
        ao=occlusion(p,n);
        vec3 tangent=normalize(cross(n,abs(n.y)<.8?vec3(0,1,0):vec3(1,0,0)));
        vec3 bitangent=cross(n,tangent);
        float delta=clamp(invocation.pixelSize*.62,.002,.016);
        float du=sampleFinish(invocation, p+delta*tangent,n,hit.id).relief-f.relief;
        float dv=sampleFinish(invocation, p+delta*bitangent,n,hit.id).relief-f.relief;
        n=normalize(n-.0027*(du*tangent+dv*bitangent)/delta);
    }else{
        float grit=grainNoise(p.xz*4.3);
        vec3 c=vec3(.35,.39,.39)*(.80+.024*grit+.21*exp(-.095*dot(p.xz+vec2(.9,-1.3),p.xz+vec2(.9,-1.3))));
        f=finish(c,.91,0.,0.);
        ao=1.-.16*exp(-2.7*max(0.,model(p).d));
    }
    vec3 l=normalize(vec3(-3.,5.,4.)),v=-rd,h=normalize(l+v);
    float nl=max(0.,dot(n,l)),nv=clamp(dot(n,v),.01,1.);
    float vis=1.;
    if(nl>0.){
        vec3 origin=p+n*.006;
        vis=.52*shadow(origin,normalize(l+vec3(-.065,0.,.055)))+
            .48*shadow(origin,normalize(l+vec3(.075,.02,-.045)));
    }
    float bounce=.21+.29*max(n.y,0.)+.14*max(dot(n,normalize(vec3(.8,.1,-.6))),0.);
    vec3 base=pow(f.pigment,vec3(2.2));
    vec3 diffuse=base*(1.-f.metallic)*(bounce*vec3(.88,.95,1.08)*ao+
                 nl*vis*vec3(1.12,1.02,.88)*1.10);
    float fres=.034+.966*pow(1.-nv,5.);
    vec3 F=mix(vec3(fres),mix(base,vec3(1.),.35*pow(1.-nv,4.)),f.metallic);
    float nh=max(dot(n,h),0.),rough=f.roughness;
    vec3 reflected=studio(reflect(rd,n),rough);
    vec3 spec=F*(reflected*mix(.26,1.,f.metallic)*mix(.48,1.,ao)
                 +vis*nl*(1.4-rough)*pow(nh,mix(130.,9.,rough)));
    return diffuse+spec;
}

void galleryMain(inout GalleryState invocation){
    float shorter=max(1.,min(uResolution.x,uResolution.y));
    invocation.pixelSize=2.*1.82/shorter;
    vec2 uv=(2.*invocation.galleryPixel.xy-uResolution)/shorter;
    vec2 jitter=vec2(.47,.27)/shorter;
    vec3 c=.5*(renderSample(invocation, uv-jitter)+renderSample(invocation, uv+jitter));
    c=c/(1.+.27*c);
    invocation.fragColor=vec4(pow(max(c,0.),vec3(1./2.2)),1.);
}

void fragment() {
    GalleryState invocation;
    invocation.galleryPixel = vec4(vec2(FRAGCOORD.x, uResolution.y - FRAGCOORD.y), 0., 1.);
    galleryMain(invocation);
    COLOR = invocation.fragColor;
}
