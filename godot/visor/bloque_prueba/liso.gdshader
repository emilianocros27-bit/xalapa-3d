shader_type spatial;
#include "res://visor/bloque_prueba/comun.gdshaderinc"
// Cantera, molduras y concreto aparente.
varying vec3 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = vec2(mundo.x + mundo.z, mundo.y);
	float medio = texture(ruido, p * 0.21).r;
	float fino = texture(ruido, p * 1.3).r;
	vec3 color = pow(COLOR.rgb, vec3(2.2)) * 0.72 * (0.75 + 0.4 * medio);
	color = mix(color, color * vec3(0.38, 0.42, 0.34), smoothstep(0.50, 0.90, medio * 0.6 + fino * 0.4) * 0.6);
	ALBEDO = color;
	ROUGHNESS = 0.85;
	SPECULAR = 0.4;
	NORMAL = relieve(VERTEX, NORMAL, fino * 0.0018);
}
