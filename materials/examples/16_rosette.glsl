// Gallery specimen for 16_rosette.
const vec3 specimenEye = vec3(1.2, 1.64, 1.53), specimenTarget = vec3(0.0, 0.29, 0.0);
const float specimenRadius = 1.23, specimenFloor = -0.05;
const float specimenGloss = 38.0, specimenSpecular = 0.2;
float specimenDistance(vec3 p) { return succulentRosetteDist(p,.83,.69,34,succulentRosetteSpec()); }
vec3 specimenAlbedo(vec3 p,vec3 n,vec3 v) {
    Rosette leaf=succulentRosette(p,.83,.69,34);
    return succulentRosetteLook(leaf,p,succulentRosetteSpec()).albedo;
}
