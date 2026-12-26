shader_type spatial;
#include "res://materiales/comun.gdshaderinc"
// Suelo sin construir: pasto húmedo, tierra y, en lo inclinado, monte y roca.

void vertex() {
	SITUAR
}

void fragment() {
	vec2 p = mundo.xz;
	float cerca = cercania(VERTEX);
	float grande = manchas(p, 0.0043);
	float medio = manchas(p, 0.047);
	float fino = 0.5;
	float grano = 0.5;
	float fibra = 0.0;
	if (cerca > 0.0) {
		fino = mix(0.5, texture(ruido, p * 0.71).r, cerca);
		grano = mix(0.5, texture(ruido, p * 3.1).r, cerca);
		fibra = detalle(p, 0.3) * cerca;
	}
	float hebra = mix(0.5, fino * 0.5 + grano * 0.5, fibra);

	vec3 color = mix(vec3(0.036, 0.066, 0.018), vec3(0.086, 0.122, 0.036), hebra * 0.6 + medio * 0.4);
	color = mix(color, color * vec3(1.45, 1.10, 0.75), smoothstep(0.45, 0.70, grande) * 0.6);
	vec3 tierra = mix(vec3(0.052, 0.034, 0.020), vec3(0.110, 0.074, 0.046), hebra);
	color = mix(color, tierra, smoothstep(0.56, 0.68, medio * 0.7 + fino * 0.3) * 0.8);
	float inclinado = 1.0 - smoothstep(0.76, 0.90, normalize(normal_mundo).y);
	vec3 monte = mix(vec3(0.014, 0.030, 0.009), vec3(0.075, 0.072, 0.060), smoothstep(0.52, 0.72, medio));
	color = mix(color, monte, inclinado * 0.85);

	ALBEDO = color * mix(1.0, 0.85, agua);
	ROUGHNESS = 0.94;
	SPECULAR = 0.2;
	NORMAL = relieve(VERTEX, NORMAL, (grano + fino) * 0.014 * fibra + medio * 0.12 * cerca);
	BACKLIGHT = vec3(0.012, 0.018, 0.003);
}
