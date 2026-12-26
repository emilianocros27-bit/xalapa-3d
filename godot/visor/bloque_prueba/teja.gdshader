shader_type spatial;
#include "res://visor/bloque_prueba/comun.gdshaderinc"
// UV en metros: a lo largo del alero y subiendo por la pendiente.

void fragment() {
	vec2 t = UV / vec2(0.21, 0.34);
	vec2 id = floor(t);
	vec2 f = fract(t);
	float ver = detalle(UV, 0.21);
	float canal = sin(f.x * PI);
	float hilera = 1.0 - f.y;
	float medio = texture(ruido, UV * 0.12 + COLOR.a * 9.0).r;
	float fino = texture(ruido, UV * 0.9).r;

	vec3 barro = mix(vec3(0.20, 0.062, 0.030), vec3(0.40, 0.155, 0.075), mix(0.5, azar(id + COLOR.a), max(ver, 0.25)));
	barro *= 0.7 + 0.6 * fino;
	float sombra = mix(0.62, (0.3 + 0.7 * canal) * (0.65 + 0.35 * smoothstep(0.0, 0.12, f.y)), ver);
	vec3 color = barro * sombra;
	float musgo = smoothstep(0.50, 0.70, medio * 0.7 + fino * 0.3);
	color = mix(color, vec3(0.040, 0.055, 0.020), musgo * 0.65);
	color = mix(color, vec3(0.05, 0.045, 0.04), smoothstep(0.35, 0.2, medio) * 0.5);

	ALBEDO = color;
	ROUGHNESS = mix(0.62, 0.9, musgo);
	SPECULAR = 0.4;
	NORMAL = relieve(VERTEX, NORMAL, (canal * 0.055 + hilera * 0.02) * ver + fino * 0.006);
	AO = sombra;
}
