shader_type spatial;
#include "res://visor/bloque_prueba/comun.gdshaderinc"
varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec2 p = vec2((local.x + local.z) * 0.9, local.y * 0.22);
	float n = texture(ruido, p).r;
	vec3 color = mix(vec3(0.030, 0.022, 0.016), vec3(0.12, 0.10, 0.08), n);
	ALBEDO = mix(color, vec3(0.045, 0.07, 0.022), smoothstep(0.5, 0.7, texture(ruido, p * 0.3).r) * 0.8);
	ROUGHNESS = 0.92;
	NORMAL = relieve(VERTEX, NORMAL, n * 0.05);
}
