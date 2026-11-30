shader_type canvas_item;

render_mode unshaded, blend_disabled;

// Source: textiles/lib/01_stockinette_knit_loops.glsl. See THIRD_PARTY_NOTICES.txt.

#include "res://shaders/gallery_view.gdshaderinc"

uniform vec2 uResolution;

const float local_PI=3.14159265;

const float local_TAU=6.28318531;

struct Sample { float z; vec3 normal; float arc; float side; float radius; vec3 dye; float type; float alpha; };

const vec3 knots[10]=vec3[10](
 vec3(-.03,-.32,.09),vec3(-.18,-.04,.18),vec3(-.30,.32,.08),
 vec3(-.27,.55,-.12),vec3(.01,.61,-.20),vec3(.27,.54,-.12),
 vec3(.29,.32,.08),vec3(.16,-.06,.19),vec3(.057,-.31,.08),vec3(.425,-.42,-.17));

struct GalleryState {
    Sample hit;
    float shadowZ;
    float silhouette;
    vec2 pixel;
    float pixelWidth;
    vec4 galleryPixel;
    vec4 fragColor;
};

vec2 screen(inout GalleryState invocation){return (invocation.galleryPixel.xy-.5*uResolution)/max(1.,min(uResolution.x,uResolution.y));}

float rnd(vec2 id){
    uvec2 p=uvec2(ivec2(floor(id)));
    uint v=p.x*1597334677u ^ p.y*3812015801u ^ 1013904223u;
    v=(v^(v>>16u))*2246822519u;
    return float(v^(v>>13u))*(1./4294967296.);
}

float noiseAt(vec2 p){
    vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
    return mix(mix(rnd(i),rnd(i+vec2(float(1), float(0))),f.x),mix(rnd(i+vec2(float(0), float(1))),rnd(i+1.),f.x),f.y);
}

mat2 rot(float a){return mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));}

vec3 finish(inout GalleryState invocation, vec3 col,vec2 uv){
    return clamp(col*(1.-.12*smoothstep(.16,.9,length(uv)))+.009*(rnd(invocation.galleryPixel.xy)-.5),0.,1.);
}

void setup(inout GalleryState invocation, vec2 p,float aa){
    invocation.pixel=p;invocation.pixelWidth=max(.0001,aa);invocation.shadowZ=-8.;invocation.silhouette=0.;
    invocation.hit=Sample(-8.,vec3(0,0,1),0.,0.,1.,vec3(0),0.,1.);
}

float sq(float a){return a*a;}

float mask(float d,float aa){return 1.-smoothstep(-aa,aa,d);}

void capsule(inout GalleryState invocation, vec3 a,vec3 b,float r,float arc,vec3 dye,float kind){
    vec2 v=b.xy-a.xy;float len=max(.0001,length(v));vec2 dir=v/len,across=vec2(-dir.y,dir.x);
    vec2 local=invocation.pixel-a.xy;
    vec2 shadowLocal=local+vec2(-.67,.85)*r;
    float u=dot(shadowLocal,dir),st=clamp(u/len,0.,1.);
    float sd=length(shadowLocal-st*v);
    invocation.shadowZ=max(invocation.shadowZ,mix(a.z,b.z,st)+r*.95-max(0.,sd-r*.48)*2.4);
    u=dot(local,dir);
    float side=dot(local,across);
    vec2 nearest=local-clamp(u/len,0.,1.)*v;
    if(dot(nearest,nearest)>sq(r+invocation.pixelWidth))return;
    float dz=b.z-a.z;
    float lateral=sqrt(max(0.,r*r-side*side));
    float t=clamp((u+dz*lateral/sqrt(len*len+dz*dz))/len,0.,1.);
    vec3 center=mix(a,b,t);
    vec2 xy=invocation.pixel-center.xy;
    float dzHit=sqrt(max(0.,r*r-dot(xy,xy)));
    float z=center.z+dzHit;
    float alpha=mask(length(nearest)-r,invocation.pixelWidth);
    invocation.silhouette=max(invocation.silhouette,alpha);
    if(z<=invocation.hit.z || alpha<.18)return;
    vec3 n=normalize(vec3(xy,max(.0001,dzHit)));
    invocation.hit=Sample(z,n,arc+t*length(b-a),clamp(side/r,-1.,1.),r,dye,kind,mask(length(nearest)-r,invocation.pixelWidth));
}

void tube(inout GalleryState invocation, vec3 a,vec3 b,float r,float arc,vec3 dye,float kind){
    if(kind>.5){capsule(invocation, a,b,r,arc,dye,kind);return;}
    vec3 delta=b-a;
    float len=length(delta);if(len<.00001)return;
    vec3 axis=delta/len;
    vec3 crosswise=normalize(vec3(-axis.y,axis.x,.00001));
    vec3 front=normalize(cross(axis,crosswise));
    float projected=max(.00001,dot(delta.xy,delta.xy));
    float t=clamp(dot(invocation.pixel-a.xy,delta.xy)/projected,0.,1.);
    if(distance(invocation.pixel,mix(a.xy,b.xy,t))>r*3.0+invocation.pixelWidth)return;
    float turns=1.26/r;
    int spans=max(1,int(ceil(len*turns*1.50)));
    int center=int(floor(t*float(spans)));
    for(int j=-3;j<=3;j++){
        int idx=center+j;if(idx<0||idx>=spans)continue;
        float ta=float(idx)/float(spans),tb=float(idx+1)/float(spans);
        for(int ply=0;ply<3;ply++){
            float phase=float(ply)*local_TAU/3.;
            float fa=(arc+ta*len)*turns+phase,fb=(arc+tb*len)*turns+phase;
            vec3 pa=mix(a,b,ta)+.32*r*(crosswise*cos(fa)+front*sin(fa));
            vec3 pb=mix(a,b,tb)+.32*r*(crosswise*cos(fb)+front*sin(fb));
            capsule(invocation, pa,pb,.70*r,arc+ta*len,dye*(.94+.034*float(ply)),0.);
        }
        float ha=(arc+ta*len)/r,hb=(arc+tb*len)/r;
        float lift=.88+.20*sin(ha*.57)+.11*sin(ha*1.23);
        vec3 hairA=mix(a,b,ta)+r*lift*(crosswise*cos(ha*1.11+.7)+front*sin(ha*1.11+.7));
        vec3 hairB=mix(a,b,tb)+r*lift*(crosswise*cos(hb*1.11+.7)+front*sin(hb*1.11+.7));
        if(lift>.94 && invocation.pixelWidth<r*.15)
            capsule(invocation, hairA,hairB,max(.019*r,.31*invocation.pixelWidth),arc+ta*len,dye*1.24,-1.);
    }
}

float fb(vec2 p){
    mat2 m=mat2(vec2(1.74, 1.01), vec2(-1.01, 1.74));
    return .55*noiseAt(p)+.27*noiseAt(m*p+11.)+.13*noiseAt(m*m*p-7.)+.05*noiseAt(m*m*m*p+29.);
}

float sat(float a){return clamp(a,0.,1.);}

vec3 yarnColor(inout GalleryState invocation, vec3 background,float baseZ){
    float groundShadow=smoothstep(-.03,.40,invocation.shadowZ-baseZ);
    vec3 back=background*(1.-.28*groundShadow);
    if(invocation.hit.z < -7.)return back;
    vec3 n=invocation.hit.normal;
    float r=invocation.hit.radius;
    float angle=asin(clamp(invocation.hit.side,-.999,.999));
    float turn=invocation.hit.arc/r*2.55+angle*3.0;
    float ply=.5+.5*cos(turn);
    float groove=smoothstep(.60,.99,1.-ply);
    float fibril=invocation.hit.arc/r*3.1+angle*22.+1.44*sin(turn*.31)+1.3*noiseAt(vec2(invocation.hit.arc/r*1.5,angle*3.));
    float filterWeight=1.-smoothstep(.042,.17,invocation.pixelWidth/r);
    float furrow=.5+.5*cos(fibril);
    float grain=noiseAt(vec2(invocation.hit.arc/r*13.,angle*22.));
    vec3 light=normalize(vec3(-.58,.65,.56));
    float lam=max(0.,dot(n,light));
    float shadow=sat((invocation.shadowZ-invocation.hit.z-.012)*9.);
    vec3 c=invocation.hit.dye*(.49+.58*lam+.11*n.z)*(1.-.085*groove);
    c*=1.+filterWeight*(.105*(furrow-.5)+.14*(grain-.5));
    c+=vec3(.10,.087,.070)*(.30+.70*ply)*pow(max(0.,dot(n,normalize(light+vec3(0,0,1)))),6.);
    c+=.08*filterWeight*smoothstep(.84,.98,furrow)*(.6+.4*grain);
    if(invocation.hit.type<-.5)c=invocation.hit.dye*(.88+.17*lam);
    if(invocation.hit.type>.5){
        float wood=fb(vec2(invocation.hit.arc*1.1,invocation.hit.side*28.));
        c=invocation.hit.dye*(.47+.65*lam+.18*wood)+.19*pow(max(0.,dot(n,normalize(light+vec3(0,0,1)))),20.);
    }
    if(invocation.hit.type>1.5){
        float stripe=.5+.5*cos(4.4*angle+.3);
        c=invocation.hit.dye*(.38+.63*stripe+.18*lam)+.36*exp(-sq((angle+.5)/.13));
    }
    return mix(back,c*(1.-.29*shadow),invocation.silhouette);
}

vec3 cubic(vec3 a,vec3 b,vec3 c,vec3 d,float t){
    return b+.5*t*((c-a)+t*((2.*a-5.*b+4.*c-d)+t*(3.*b-a-3.*c+d)));
}

vec3 cloth(inout GalleryState invocation, vec2 p,vec3 color,float rate){
    vec2 f=p*rate;
    float w=invocation.pixelWidth*rate;
    float weft=sin(local_TAU*f.y+.37*sin(local_TAU*f.x*.5));
    float warp=cos(local_TAU*f.x+.29*sin(f.y*local_PI));
    float structure=(.045*weft+.045*warp+.035*weft*warp)*(1.-smoothstep(.13,.56,w));
    return color*(.92+.12*fb(p*1.7)+structure);
}

vec3 loopKnot(int i,vec2 id){
    float next=floor(float(i)/10.);
    vec3 a=knots[(i+10)%10];a.x+=next*.82;
    if(id.y==0. && a.y>.19){a.z+=.31*sign(a.x)*smoothstep(.10,.43,a.y);a.y+=.20*smoothstep(.19,.59,a.y);a.z-=.048;}
    a.xy+=id*vec2(.82,.62);
    a.x+=.043*sin(1.14*a.y+.32*a.x)+.022*sin(2.1*a.y-1.8*a.x);
    a.y+=.034*sin(2.3*a.x+id.y*.18);
    return a;
}

void galleryMain(inout GalleryState invocation){
    vec2 uv=screen(invocation),p=rot(-.175)*uv*4.7;p.y-=1.03;
    setup(invocation, p,4.7/max(1.,min(uResolution.x,uResolution.y)));
    vec3 base=cloth(invocation, p,vec3(.69,.62,.51),29.);
    tube(invocation, vec3(-15,.45,-.055),vec3(15,.45,-.055),.128,0.,vec3(.72,.441,.235),1.);
    vec2 cell=floor(p/vec2(.82,.62)+.5);
    for(int j=-1;j<=1;j++)for(int i=-1;i<=1;i++){
        vec2 id=cell+vec2(float(i), float(j));if(id.y>0.)continue;
        vec3 dye=mix(vec3(.48,.139,.090),vec3(.76,.29,.164),.47+.18*rnd(id)+.27*noiseAt(id*.37+9.));
        if(mod(id.y+24.,13.)<2.)dye=mix(dye,vec3(.79,.46,.32),.63);
        float run=id.x*2.04;
        for(int k=0;k<10;k++){
            vec3 a=loopKnot(k,id),b=loopKnot(k+1,id),prev=a;
            for(int m=1;m<=3;m++){
                vec3 now=cubic(loopKnot(k-1,id),a,b,loopKnot(k+2,id),float(m)/3.);
                tube(invocation, prev,now,.122,run,dye,0.);run+=length(now-prev);prev=now;
            }
        }
    }
    invocation.fragColor=vec4(finish(invocation, yarnColor(invocation, base,-.35),uv),1);
}

void fragment() {
    GalleryState invocation;
    invocation.galleryPixel = vec4(galleryPlane(vec2(FRAGCOORD.x, uResolution.y - FRAGCOORD.y), uResolution), 0., 1.);
    galleryMain(invocation);
    COLOR = invocation.fragColor;
}
