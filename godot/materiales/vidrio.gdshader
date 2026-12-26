shader_type spatial;
#include "res://materiales/comun.gdshaderinc"
// Vidrio de ventana visto de día: oscuro, refleja el cielo y ondula apenas.

uniform vec3 color : source_color = vec3(0.08, 0.10, 0.11);

void vertex() {
	SITUAR
}

void fragment() {
	ALBEDO = color;
	ROUGHNESS = 0.08;
	SPECULAR = 0.6;
	float cerca = cercania(VERTEX);
	if (cerca > 0.0) {
		vec2 p = vec2(mundo.x + mundo.z, mundo.y);
		float polvo = manchas(p, 0.4);
		ALBEDO = color * mix(1.0, 0.7 + 0.8 * polvo, cerca);
		ROUGHNESS = mix(0.08, 0.05 + 0.16 * polvo, cerca);
		float onda = texture(ruido, p * 0.23).r * 0.012 * detalle(p, 0.5);
		NORMAL = normalize(mix(NORMAL, relieve(VERTEX, NORMAL, onda), cerca));
	}
}
