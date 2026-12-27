shader_type spatial;
#include "res://materiales/comun.gdshaderinc"
#include "res://materiales/ondas.gdshaderinc"
// Adoquín a tresbolillo, con junta oscura y algo de musgo.

void vertex() {
	SITUAR
}

void fragment() {
	ALBEDO = vec3(0.099, 0.086, 0.074);
	ROUGHNESS = 0.72;
	SPECULAR = 0.35;
	float cerca = cercania(VERTEX);
	if (cerca > 0.0) {
		vec2 p = mundo.xz;
		float medio = manchas(p, 0.07);
		float fino = texture(ruido, p * 0.71).r;
		float grano = texture(ruido, p * 3.7).r;
		vec2 t = p / vec2(0.24, 0.16);
		t.x += 0.5 * mod(floor(t.y), 2.0);
		vec2 q = abs(fract(t) - 0.5);
		float ver = detalle(p, 0.16);
		float piedra = (1.0 - smoothstep(0.38, 0.49, q.x)) * (1.0 - smoothstep(0.34, 0.48, q.y));
		float id = azar(floor(t));

		vec3 color = mix(vec3(0.074, 0.068, 0.062), vec3(0.165, 0.140, 0.118), mix(0.5, id, ver));
		color *= mix(0.86, 0.45 + 0.65 * piedra, ver) * (0.7 + 0.35 * fino + 0.3 * medio);
		float musgo = smoothstep(0.55, 0.72, medio) * (1.0 - piedra * ver);
		color = mix(color, vec3(0.030, 0.045, 0.014), musgo * 0.6);

		vec2 m = mojado(p + 13.0, 1.0);
		m.x *= mix(1.0, 1.0 - 0.6 * piedra, ver);
		ALBEDO = mix(ALBEDO, color * mix(1.0, 0.6, max(m.y * 0.6, m.x)), cerca);
		ROUGHNESS = mix(ROUGHNESS, mix(mix(0.80, 0.40, m.y), 0.05, m.x), cerca);
		SPECULAR = mix(0.35, 0.5, m.x);
		float h = (piedra * 0.022 + id * 0.006 * piedra) * ver + grano * 0.003;
		NORMAL = normalize(mix(NORMAL, mix(relieve(VERTEX, NORMAL, h), NORMAL, m.x * 0.96), cerca));
		NORMAL = ondas(NORMAL, p, m.x * cerca * detalle(p, 0.12), VIEW_MATRIX);
		AO = mix(1.0, mix(1.0, 0.55 + 0.45 * piedra, ver * (1.0 - m.x)), cerca);
	}
}
