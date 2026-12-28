shader_type spatial;
#include "res://materiales/comun.gdshaderinc"
#include "res://materiales/ondas.gdshaderinc"
// Concreto colado en losas: arroyo, banqueta, andador, escalones y guarnición.

uniform vec3 claro : source_color = vec3(0.5, 0.49, 0.46);
uniform float losa = 1.25;
uniform float encharca = 0.4;

void vertex() {
	SITUAR
}

void fragment() {
	ALBEDO = claro * 0.81;
	ROUGHNESS = 0.82;
	SPECULAR = 0.3;
	float cerca = cercania(VERTEX);
	if (cerca > 0.0) {
		// Las caras verticales se mapean con la altura para no estirar el dibujo.
		bool vertical = normalize(normal_mundo).y < 0.5;
		vec2 p = vertical ? vec2(mundo.x + mundo.z, mundo.y) : mundo.xz;
		float medio = manchas(p, 0.083);
		float fino = texture(ruido, p * 0.71).r;
		float grano = texture(ruido, p * 3.7).r;

		float ancho = max(fwidth(p.x), fwidth(p.y));
		vec2 orilla = (0.5 - abs(fract(p / losa) - 0.5)) * losa;
		float d = vertical ? orilla.x : min(orilla.x, orilla.y);
		float junta = (1.0 - smoothstep(0.006, 0.014 + ancho, d)) * detalle(p, 0.12);
		vec3 color = claro * mix(0.60, 1.08, medio * 0.6 + fino * 0.4);
		color *= mix(1.0, 0.88 + 0.24 * azar(floor(p / losa)), detalle(p, losa));
		float musgo = max(junta * 0.8, smoothstep(0.58, 0.76, medio) * 0.4);
		color = mix(color, vec3(0.035, 0.050, 0.018), musgo);

		vec2 m = mojado(p + 29.0, encharca);
		ALBEDO = mix(ALBEDO, color * mix(1.0, 0.6, max(m.y * 0.5, m.x)), cerca);
		ROUGHNESS = mix(ROUGHNESS, mix(mix(0.88, 0.50, m.y * 0.8), 0.06, m.x), cerca);
		SPECULAR = mix(0.3, 0.5, m.x);
		NORMAL = normalize(mix(NORMAL, mix(relieve(VERTEX, NORMAL, grano * 0.002 - junta * 0.010), NORMAL, m.x * 0.96), cerca));
		NORMAL = ondas(NORMAL, p, m.x * cerca * detalle(p, 0.12), VIEW_MATRIX);
	}
}
