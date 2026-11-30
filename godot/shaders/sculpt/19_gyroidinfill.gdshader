shader_type canvas_item;
render_mode unshaded, blend_disabled;

#include "lib/00_common.gdshaderinc"
#include "lib/19_gyroidinfill.gdshaderinc"
#include "surface.gdshaderinc"

// Cut a quadrant out of a printed cylinder after slicing it. This exposes the
// sparse interior behind the perimeters and the solid top and bottom skins.
float cutPrint(vec3 p, GyroidInfillSpec s) {
    float radial = length(p.xz) - .58;
    float face = min(p.x, p.z);
    float stock = max(radial, max(-p.y, p.y - .74));
    float bounds = max(stock, face);
    if (bounds > .012) return bounds;
    GyroidInfill g = gyroidInfillSliced(radial, .74-p.y, p.y, p, s);
    return max(g.d, bounds);
}

void fragment() {
    vec2 uv = screenChart(UV);
    vec3 ray = -normalize(orbitEye(vec3(.60, .44, .85), -1.5));
    vec3 right = normalize(cross(ray, vec3(0., 1., 0.)));
    vec3 up = cross(right, ray);
    vec3 origin = vec3(0., .37, 0.) - 1.5*ray + .73*(uv.x*right + uv.y*up);
    GyroidInfillSpec s = gyroidInfillSpec();
    s.density = .22;
    float t = 0.;
    vec3 col = backdrop(UV);
    for (int i = 0; i < 180; i++) {
        vec3 p = origin + t*ray;
        float distanceToPrint = cutPrint(p, s);
        if (distanceToPrint < .0006) {
            vec2 e = vec2(.0009, 0.);
            vec3 n = normalize(vec3(cutPrint(p+e.xyy,s)-cutPrint(p-e.xyy,s),
                                    cutPrint(p+e.yxy,s)-cutPrint(p-e.yxy,s),
                                    cutPrint(p+e.yyx,s)-cutPrint(p-e.yyx,s)));
            float layer = .90 + .10*cos(TAU*p.y/s.layerHeight);
            float cavity = .52 + .48*smoothstep(.30,.57,length(p.xz));
            if (p.y > .73) cavity = 1.;
            float light = .47 + .53*max(dot(n, normalize(vec3(-.3,.8,.7))), 0.);
            col = vec3(.94,.52,.22) * layer * light * cavity;
            break;
        }
        t += max(.0003, .84*distanceToPrint);
        if (t > 2.4) break;
    }
    COLOR = vec4(col,1.);
}
