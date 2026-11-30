// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-volumes-examples-experiment-render
// Scene output is linear radiance. Apply the same exposure curve across studies.
void fragment() {
    vec2 uv = volumeCoordinates(UV) + uOrbit;
    vec3 radiance = max(experiment(uv), vec3(0.0));
    COLOR = vec4(pow(radiance / (1.0 + radiance), vec3(1.0 / 2.2)), 1.0);
}
