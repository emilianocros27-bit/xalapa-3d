shader_type spatial;
#include "res://visor/bloque_prueba/comun.gdshaderinc"

void fragment() {
	float veta = texture(ruido, vec2(UV.x * 1.7, UV.y * 0.09) + COLOR.rg).r;
	vec2 tabla = abs(fract(UV * vec2(4.0, 2.0)) - 0.5);
	float ranura = max(smoothstep(0.45, 0.48, tabla.x), smoothstep(0.47, 0.49, tabla.y)) * detalle(UV, 0.25);
	vec3 color = mix(vec3(0.045, 0.020, 0.010), vec3(0.15, 0.072, 0.034), veta);
	color = mix(color, vec3(0.02, 0.055, 0.045) * (0.6 + veta), step(0.72, COLOR.r));
	ALBEDO = color * (1.0 - 0.6 * ranura);
	ROUGHNESS = 0.62;
	NORMAL = relieve(VERTEX, NORMAL, veta * 0.004 - ranura * 0.01);
}
