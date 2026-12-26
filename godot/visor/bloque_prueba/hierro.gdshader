shader_type spatial;
#include "res://visor/bloque_prueba/comun.gdshaderinc"

void fragment() {
	float n = texture(ruido, UV * 0.4 + COLOR.b).r;
	ALBEDO = mix(COLOR.rgb, vec3(0.10, 0.045, 0.02), smoothstep(0.58, 0.75, n) * 0.5);
	ROUGHNESS = 0.45 + 0.3 * n;
	SPECULAR = 0.5;
}
