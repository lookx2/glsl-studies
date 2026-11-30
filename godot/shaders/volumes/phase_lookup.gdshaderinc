// The first two rows tabulate the ice-prism integral. The remaining rows
// contain the original study's water-droplet phase functions at 0.1° intervals.
uniform highp sampler2D phaseTable : filter_linear, repeat_disable;
vec3 phaseSample(float index, int row) {
    vec2 size = vec2(textureSize(phaseTable, 0));
    return textureLod(phaseTable, (vec2(index, float(row)) + 0.5) / size, 0.0).rgb;
}

vec3 prismPhase(float angle, int row) {
    float samples = float(textureSize(phaseTable, 0).x - 1);
    return phaseSample(angle * (samples / (0.5 * pi)), row);
}
