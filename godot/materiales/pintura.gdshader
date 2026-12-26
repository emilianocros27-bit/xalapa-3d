shader_type spatial;
#include "res://materiales/comun.gdshaderinc"
// Pintura vial gastada: deja ver el asfalto donde pasan las llantas.

uniform vec3 tinta : source_color = vec3(0.8, 0.8, 0.77);

void vertex() {
	SITUAR
}

void fragment() {
	ALBEDO = mix(tinta * 0.87, vec3(0.075, 0.073, 0.070), 0.2) * 0.94;
	ROUGHNESS = 0.64;
	SPECULAR = 0.35;
	float cerca = cercania(VERTEX);
	if (cerca > 0.0) {
		vec2 p = mundo.xz;
		float fino = texture(ruido, p * 0.71).r;
		float grano = texture(ruido, p * 3.7).r;
		float gasto = smoothstep(0.50, 0.66, manchas(p, 0.21) * 0.6 + grano * 0.4);
		gasto = mix(0.25, gasto, detalle(p, 0.15));
		vec2 m = mojado(p, 1.0);
		vec3 color = mix(tinta * (0.72 + 0.3 * fino), vec3(0.075, 0.073, 0.070), gasto * 0.8);
		ALBEDO = mix(ALBEDO, color * mix(1.0, 0.6, max(m.y * 0.5, m.x)), cerca);
		ROUGHNESS = mix(ROUGHNESS, mix(mix(0.70, 0.40, m.y), 0.05, m.x), cerca);
		SPECULAR = mix(0.35, 0.5, m.x);
		NORMAL = normalize(mix(NORMAL, mix(relieve(VERTEX, NORMAL, grano * 0.004 - gasto * 0.002), NORMAL, m.x * 0.96), cerca));
	}
}
