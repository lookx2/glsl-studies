// Gallery specimen for 20_gills.
const vec3 specimenEye = vec3(1.44, -0.38, 1.75), specimenTarget = vec3(0.0, -0.53, 0.0);
const float specimenRadius = 1.34, specimenFloor = -1.65;
const float specimenGloss = 27.0, specimenSpecular = 0.15;
float specimenDistance(vec3 p) { return mushroomGills(p,vec2(.79,.28),56.,.74).d; }
vec3 specimenAlbedo(vec3 p,vec3 n,vec3 v) {
    MushroomGills g=mushroomGills(p,vec2(.79,.28),56.,.74);
    return mix(mix(vec3(.33,.18,.11),vec3(.71,.53,.37),g.gill),vec3(.86,.78,.67),g.stem);
}
