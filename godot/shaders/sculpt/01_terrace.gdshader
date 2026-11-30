shader_type canvas_item;
render_mode unshaded, blend_disabled;

#include "lib/00_common.gdshaderinc"
#include "lib/01_terrace.gdshaderinc"
#include "surface.gdshaderinc"

void fragment() {
    vec2 uv = sampleChart(UV);
    vec2 p = uv * 1.7;
    float terrain = 0.36 * p.y + 0.45 * vnoise(p * 0.78) + 0.15 * sin(p.x * 1.6);
    Terrace t = terrace(terrain, p, terraceSpec());
    vec3 earth = mix(vec3(.27,.24,.11), vec3(.46,.54,.19), t.tread * (.5 + .5*t.rows));
    float flooded = smoothstep(.43, .58, t.id);
    float water = mix(t.h, max(t.h,t.water), flooded);
    vec3 pigment = mix(earth, vec3(.45,.62,.65), smoothstep(0.0, .008, water - t.h));
    COLOR = vec4(lightRelief(p, water, pigment, .24), 1.);
}
