shader_type spatial;
#include "res://visor/bloque_prueba/comun.gdshaderinc"
// Ventana con marco de madera; detrás se ve una cortina o un cuarto oscuro.

void fragment() {
	vec2 q = abs(fract(UV * vec2(2.0, 3.0)) - 0.5);
	float w = max(fwidth(UV.x) * 2.0, 0.004);
	float marco = max(smoothstep(0.44 - w, 0.44 + w, q.x), smoothstep(0.46 - w, 0.46 + w, q.y));
	marco = max(marco, step(0.46, max(abs(UV.x - 0.5), abs(UV.y - 0.5) * 1.02)));
	float pliegue = 0.6 + 0.4 * sin(UV.x * 55.0 + COLOR.g * 20.0);
	vec3 dentro = mix(vec3(0.012, 0.013, 0.015), vec3(0.17, 0.155, 0.13) * pliegue,
			step(0.55, COLOR.r) * step(COLOR.g * 0.6, UV.y));
	vec3 madera = mix(vec3(0.055, 0.028, 0.014), vec3(0.32, 0.31, 0.28), step(0.6, COLOR.g));
	ALBEDO = mix(dentro, madera, marco);
	// Vidrio viejo: apenas ondulado para que no refleje como espejo perfecto.
	float onda = texture(ruido, UV * 0.13 + COLOR.rg).r;
	ROUGHNESS = mix(0.06, 0.6, marco);
	SPECULAR = mix(0.7, 0.4, marco);
	NORMAL = relieve(VERTEX, NORMAL, onda * 0.02 * (1.0 - marco) + marco * 0.012);
}
