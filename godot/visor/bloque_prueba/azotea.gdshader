shader_type spatial;
#include "res://visor/bloque_prueba/comun.gdshaderinc"
// Azotea plana: concreto o impermeabilizante rojo, con agua estancada.

void fragment() {
	vec2 p = UV + COLOR.a * 41.0;
	float medio = texture(ruido, p * 0.09).r;
	float fino = texture(ruido, p * 0.8).r;
	vec3 base = mix(vec3(0.16, 0.155, 0.145), vec3(0.24, 0.075, 0.05), step(0.55, fract(COLOR.a * 7.0)));
	float agua = smoothstep(0.56, 0.62, medio * 0.8 + fino * 0.2);
	ALBEDO = base * (0.6 + 0.7 * fino) * mix(1.0, 0.5, agua);
	ROUGHNESS = mix(0.88, 0.08, agua);
	NORMAL = mix(relieve(VERTEX, NORMAL, fino * 0.006), NORMAL, agua);
}
