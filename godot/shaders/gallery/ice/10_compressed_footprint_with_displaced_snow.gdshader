shader_type canvas_item;

render_mode unshaded, blend_disabled;

// Source: ice/lib/10_compressed_footprint_with_displaced_snow.glsl. See THIRD_PARTY_NOTICES.txt.

#include "res://shaders/gallery_view.gdshaderinc"

uniform vec2 uResolution;

uniform float uPressure;

const float local_PI=3.14159265;

const float local_TAU=6.28318531;

struct GalleryState {
    vec4 galleryPixel;
    vec4 fragColor;
};

float pixel(){return 2./min(uResolution.x,uResolution.y);}

vec2 viewport(inout GalleryState invocation){return (2.*invocation.galleryPixel.xy-uResolution)*(.5*pixel());}

float sat(float x){return clamp(x,0.,1.);}

float hash(vec2 p){
    vec3 q=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
    q+=dot(q,q.yzx+33.33);
    return fract((q.x+q.y)*q.z);
}

float noise2(vec2 p){
    vec2 i=floor(p),f=fract(p);
    f=f*f*(3.-2.*f);
    return mix(mix(hash(i),hash(i+vec2(float(1), float(0))),f.x),
               mix(hash(i+vec2(float(0), float(1))),hash(i+1.),f.x),f.y);
}

float fbm(vec2 p){
    mat2 turn=mat2(vec2(.8, .6), vec2(-.6, .8));
    return .55*noise2(p)+.27*noise2(turn*p*2.13+5.)
         +.13*noise2(p*4.57-9.)+.05*noise2(turn*p*9.12);
}

float gauss(float x){return exp(-x*x);}

float ellipse(vec2 p,vec2 r){return (length(p/r)-1.)*min(r.x,r.y);}

float box(vec2 p,vec2 r,float roundness){
    vec2 d=abs(p)-r+roundness;
    return length(max(d,0.))+min(max(d.x,d.y),0.)-roundness;
}

float outline(vec2 p){
    float toe=ellipse(p-vec2(-.015,.31),vec2(.318,.465));
    float waist=ellipse(p-vec2(.051,-.085),vec2(.208,.353));
    float heel=box(p-vec2(.047,-.425),vec2(.205,.227),.116);
    float d=min(toe,min(waist,heel));
    return d;
}

float lugs(vec2 p){
    float nearest=1.;
    for(mediump int j=0;j<4;j++){
        float y=.074+.149*float(j);
        for(mediump int i=0;i<2;i++){
            float side=2.*float(i)-1.;
            vec2 q=p-vec2(.151*side-.014,y+.017*side);
            q.x*=side;
            q=mat2(vec2(.91, -.415), vec2(.415, .91))*q;
            nearest=min(nearest,box(q,vec2(.105,.042),.014));
        }
    }
    for(mediump int i=0;i<3;i++){
        vec2 heel=p-vec2(.047,-.342-.102*float(i));
        nearest=min(nearest,box(heel,vec2(.157,.030),.016));
    }
    return max(nearest,outline(p)+.033);
}

float chunks(vec2 p){
    vec2 g=p*17.,id=floor(g),q=fract(g)-.5;
    q+=.26*(vec2(hash(id),hash(id+4.))-.5);
    float r=.19+.22*hash(id+8.);
    return sqrt(max(0.,r*r-dot(q,q)))*smoothstep(.25,.69,hash(id+21.));
}

vec2 boot(vec2 world){
    float stepIndex=floor((world.y+1.14)/2.28);
    vec2 p=world-vec2(.49*mod(stepIndex,2.),2.28*stepIndex);
    p.x*=1.-2.*mod(stepIndex,2.);
    return mat2(vec2(.936, -.352), vec2(.352, .936))*p;
}

float terrain(vec2 world){
    vec2 p=boot(world);
    float undisturbed=.067*fbm(world*3.)+.010*noise2(world*34.);
    float d=outline(p)+.030*(noise2(p*20.)-.5)+.012*(noise2(p*53.)-.5);
    float cut=1.-smoothstep(-.060,.023,d);
    float weight=1.+min(0.,uPressure)+.30*max(0.,uPressure);
    vec2 outward=normalize(vec2(p.x-.024,.38*p.y)+vec2(.0001));
    vec2 source=p-outward*.054*weight*gauss((d-.035)/.12);
    float pressure=.137+.045*gauss((p.y+.45)*4.)+.023*gauss((p.y-.39)*3.);
    float tread=1.-smoothstep(-.009,.008,lugs(p)+.009*(noise2(p*45.)-.5));
    float floorZ=-pressure-.038*tread+.007*fbm(p*43.);
    float toe=gauss((p.y-.72)/.24)*gauss((p.x+.085)/.25);
    float heel=gauss((p.y+.57)/.19)*smoothstep(-.09,.20,p.x);
    float push=.18+.67*smoothstep(.25,.70,noise2(p*8.)+.17*p.x)+.70*toe+.52*heel;
    float bank=.093*push*gauss((d-.051-.029*noise2(p*19.))/.060);
    bank+=.15*chunks(source)*gauss((d-.09-.048*toe)/(.105+.048*toe))*push;
    floorZ+=.081*chunks(source+2.3)*gauss((d+.048)/.045)*(1.-smoothstep(.32,.78,push));
    return mix(undisturbed, mix(undisturbed+bank,floorZ,cut),clamp(weight,0.,1.3));
}

vec3 shade(vec2 screen){
    vec2 uv=screen*1.06-vec2(0.,.02),drift=vec2(.12,.39);
    float high=.31,low=high;
    for(mediump int i=0;i<42;i++){
        low=high-.018;
        if(low<=terrain(uv-low*drift))break;
        high=low;
    }
    for(mediump int i=0;i<6;i++){
        float m=(low+high)*.5;
        if(m>terrain(uv-m*drift))high=m;else low=m;
    }
    float h=(low+high)*.5;
    vec2 p=uv-h*drift;
    float compact=1.-smoothstep(-.17,-.03,h);
    float grit=noise2(p*107.)+.45*noise2(p*177.);
    vec3 pos=vec3(p,h+.0032*grit*(1.-.7*compact));
    vec3 n=normalize(cross(dFdx(pos),galleryDy(pos)));
    vec3 sun=normalize(vec3(-.65,.43,.81));
    float diffuse=max(dot(n,sun),0.);
    float shadow=0.;
    for(mediump int i=1;i<=7;i++){
        float run=.022*float(i)*float(i)*.55;
        shadow=max(shadow,sat((terrain(p+sun.xy*run)-h-sun.z*run-.009)/(.018+.13*run)));
    }
    vec3 base=mix(vec3(.91,.94,.96),vec3(.77,.84,.89),compact);
    vec3 c=base*(vec3(.61,.69,.77)*(.96-.08*shadow+.08*n.z+.03*grit)
          +vec3(.39,.34,.28)*diffuse*(1.-.75*shadow));
    c+=.065*smoothstep(.99,1.29,grit)*diffuse*(1.-shadow);
    return c;
}

void galleryMain(inout GalleryState invocation){
    vec2 p=viewport(invocation), offset=pixel()*vec2(.24,.17);
    invocation.fragColor=vec4(.5*(shade(p-offset)+shade(p+offset)),1.);
}

void fragment() {
    GalleryState invocation;
    invocation.galleryPixel = vec4(galleryPlane(vec2(FRAGCOORD.x, uResolution.y - FRAGCOORD.y), uResolution), 0., 1.);
    galleryMain(invocation);
    COLOR = invocation.fragColor;
}
