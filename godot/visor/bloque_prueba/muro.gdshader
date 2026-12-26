shader_type spatial;
#include "res://visor/bloque_prueba/comun.gdshaderinc"
// UV en metros: a lo largo del muro y altura sobre la banqueta.

void fragment() {
	vec2 p = UV + COLOR.a * vec2(37.0, 0.0);
	float grande = texture(ruido, p * vec2(0.035, 0.05)).r;
	float medio = texture(ruido, p * 0.19).r;
	float fino = texture(ruido, p * 1.1).r;
	float escurre = texture(ruido, vec2(p.x * 0.55, p.y * 0.025)).r;

	// Cada casa tiene su grado de abandono; la mayoría está bien pintada.
	float descuido = smoothstep(0.35, 1.0, fract(COLOR.a * 13.7));

	vec3 pintura = pow(COLOR.rgb, vec3(2.2)) * 0.78;
	pintura *= 0.94 + 0.12 * medio;
	// Zócalo de otro color, como en las casas del centro.
	vec3 zocalo = mix(vec3(0.16, 0.045, 0.03), vec3(0.05, 0.075, 0.10), step(0.5, COLOR.a));
	zocalo = mix(zocalo, pintura * 0.45, step(0.75, COLOR.a));
	float borde = 0.95;
	float w = max(fwidth(UV.y), 0.004);
	vec3 color = mix(zocalo * (0.8 + 0.4 * medio), pintura, smoothstep(borde - w, borde + w, UV.y));

	// Humedad: escurrimientos, moho abajo y aplanado caído.
	float mancha = smoothstep(0.55, 0.85, escurre) * smoothstep(0.42, 0.75, grande) * descuido;
	color *= 1.0 - 0.5 * mancha;
	float moho = (1.0 - smoothstep(0.0, 0.8, UV.y + (fino - 0.5) * 0.7)) * smoothstep(0.35, 0.75, medio * 0.6 + grande * 0.4);
	color = mix(color, vec3(0.035, 0.045, 0.022), moho * (0.3 + 0.5 * descuido));
	float caido = smoothstep(0.0, 0.012, grande * 0.55 + medio * 0.45 - mix(0.86, 0.66, descuido));
	color = mix(color, vec3(0.24, 0.19, 0.15) * (0.6 + 0.8 * fino), caido * 0.85);

	ALBEDO = color;
	ROUGHNESS = mix(0.92, 0.72, mancha) - 0.1 * moho;
	SPECULAR = 0.35;
	NORMAL = relieve(VERTEX, NORMAL, (fino * 0.0022 + medio * 0.004) * detalle(UV, 0.3) - caido * 0.006);
}
