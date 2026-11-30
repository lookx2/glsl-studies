vec3 studioEye() {
    vec3 target = vec3(0.0, -0.04, 0.0);
    return target + orbitEye(vec3(0.18, 0.22, 3.95) - target, -0.20);
}

#ifdef CACHED_LIGHT
// 32 Z slices tiled eight across. Keep interpolation within a slice at its edges.
uniform sampler2D lightField : filter_linear, repeat_disable;
vec3 voxelPosition(vec2 uv) {
    vec2 pixel = floor(uv * vec2(256.0, 128.0));
    vec2 tile = floor(pixel / 32.0);
    vec3 voxel = vec3(mod(pixel, 32.0), tile.x + 8.0 * tile.y);
    return (voxel * (2.0 / 31.0) - 1.0) * domainExtent();
}
vec2 sliceUV(vec2 xy, float z) {
    return (vec2(mod(z, 8.0), floor(z / 8.0)) * 32.0 + xy + 0.5) / vec2(256.0, 128.0);
}
vec3 readField(sampler2D field, vec3 p) {
    vec3 grid = clamp(p / domainExtent() * 0.5 + 0.5, vec3(0.0), vec3(1.0)) * 31.0;
    float z = floor(grid.z);
    return mix(textureLod(field, sliceUV(grid.xy, z), 0.0).rgb,
               textureLod(field, sliceUV(grid.xy, min(z + 1.0, 31.0)), 0.0).rgb, fract(grid.z));
}
#endif
