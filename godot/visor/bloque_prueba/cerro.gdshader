shader_type spatial;
#include "res://visor/bloque_prueba/comun.gdshaderinc"
varying vec3 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float a = texture(ruido, mundo.xz * 0.0045).r;
	float b = mix(a, texture(ruido, mundo.xz * 0.019 + 0.37).r, detalle(mundo.xz, 9.0));
	ALBEDO = mix(vec3(0.014, 0.034, 0.010), vec3(0.060, 0.090, 0.024), a * 0.4 + b * 0.6);
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
	NORMAL = relieve(VERTEX, NORMAL, b * 0.8);
}
