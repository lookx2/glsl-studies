shader_type canvas_item;
render_mode unshaded, blend_disabled;

#include "lib/00_common.gdshaderinc"
#include "lib/02_polish.gdshaderinc"
#include "surface.gdshaderinc"

void fragment() {
    vec2 uv = sampleChart(UV);
    vec2 p = uv * .65;
    vec3 grain = voronoi2(p * 13.0, .94);
    float chip = smoothstep(.04, .16, grain.x);
    float raw = .036 * (fbm(p * 9.) - .46) + .012 * chip;
    Polish r = polish(vec3(p.x, raw, p.y), polishSpec());
    vec3 aggregate = mix(vec3(.21,.24,.24), vec3(.77,.47,.35), grain.z);
    vec3 base = mix(vec3(.71,.69,.64), aggregate, chip * smoothstep(.52,.70,grain.z));
    COLOR = vec4(lightRelief(p, r.h, base * (1.0 - .2*r.scratch), .16 + .68*r.land), 1.);
}
