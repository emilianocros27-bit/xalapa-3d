shader_type spatial;
#include "res://materiales/comun.gdshaderinc"
// Vidrio de ventana visto de día: oscuro y con reflejo suave. En las ventanas
// repetidas, el azar de cada una decide si se ve la cortina de adentro.

uniform vec3 color : source_color = vec3(0.08, 0.10, 0.11);

varying flat float quien;

void vertex() {
	SITUAR
	// INSTANCE_CUSTOM = (azar del edificio, ancho, alto, tipo). Coches y lugares, sin cortina.
	bool ventana = INSTANCE_CUSTOM.y > 0.0 && INSTANCE_CUSTOM.w < 2.5;
	quien = ventana ? azar(floor(MODEL_MATRIX[3].xz * 3.0) + floor(MODEL_MATRIX[3].y * 2.0) * 7.0) : 0.0;
}

void fragment() {
	vec3 tela = mix(vec3(0.20, 0.19, 0.165), vec3(0.15, 0.10, 0.075), step(0.85, quien));
	vec3 base = mix(color, tela, 0.75 * step(0.62, quien));
	ALBEDO = base;
	ROUGHNESS = 0.16;
	SPECULAR = 0.45;
	float cerca = cercania(VERTEX);
	if (cerca > 0.0) {
		vec2 p = vec2(mundo.x + mundo.z, mundo.y);
		float polvo = manchas(p, 0.12);
		ALBEDO = base * mix(1.0, 0.8 + 0.4 * polvo, cerca);
		ROUGHNESS = mix(0.16, 0.12 + 0.10 * polvo, cerca);
		float onda = texture(ruido, p * 0.06).r * 0.006 * detalle(p, 0.5);
		NORMAL = normalize(mix(NORMAL, relieve(VERTEX, NORMAL, onda), cerca));
	}
}
