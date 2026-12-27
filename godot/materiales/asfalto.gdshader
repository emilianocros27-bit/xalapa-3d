shader_type spatial;
#include "res://materiales/comun.gdshaderinc"
#include "res://materiales/ondas.gdshaderinc"
// Asfalto viejo: parches, grietas y charcos.

void vertex() {
	SITUAR
}

void fragment() {
	ALBEDO = vec3(0.076, 0.074, 0.070);
	ROUGHNESS = 0.76;
	SPECULAR = 0.3;
	float cerca = cercania(VERTEX);
	if (cerca > 0.0) {
		vec2 p = mundo.xz;
		float grande = manchas(p, 0.013);
		float medio = manchas(p, 0.09);
		float fino = texture(ruido, p * 0.71).r;
		float grano = texture(ruido, p * 3.7).r;

		vec3 color = mix(vec3(0.052, 0.051, 0.049), vec3(0.108, 0.104, 0.098), medio * 0.7 + grande * 0.3);
		color *= mix(1.0, 0.75 + 0.5 * grano, detalle(p, 0.1));
		// Bacheo: parches más oscuros de borde irregular.
		float parche = smoothstep(0.60, 0.615, manchas(p + 71.0, 0.031) + (fino - 0.5) * 0.02);
		color *= 1.0 - 0.32 * parche;
		float grieta = 1.0 - smoothstep(0.0, 0.05, texture(celdas, p * 0.05 + fino * 0.012).r);
		grieta *= smoothstep(0.46, 0.60, grande) * (1.0 - parche) * detalle(p, 0.25);
		color *= 1.0 - 0.6 * grieta;

		vec2 m = mojado(p, 1.0);
		ALBEDO = mix(ALBEDO, color * mix(1.0, 0.55, max(m.y * 0.6, m.x)), cerca);
		ROUGHNESS = mix(ROUGHNESS, mix(mix(0.85, 0.42, m.y) + (fino - 0.5) * 0.12, 0.05, m.x), cerca);
		SPECULAR = mix(0.3, 0.5, m.x);
		NORMAL = normalize(mix(NORMAL, mix(relieve(VERTEX, NORMAL, grano * 0.005 - grieta * 0.012 + parche * 0.004), NORMAL, m.x * 0.96), cerca));
		NORMAL = ondas(NORMAL, p, m.x * cerca * detalle(p, 0.12), VIEW_MATRIX);
	}
}
