shader_type spatial;
#include "res://materiales/comun.gdshaderinc"
// Muros y azoteas. Sin UV, cada edificio se reconoce por una altura propia: el
// primer vértice de cada triángulo está en el cimiento (muros) o en el techo.

varying flat float propia;

void vertex() {
	SITUAR
	propia = mundo.y;
}

vec3 pintura(float a, float b) {
	// Mucho blanco, crema y gris de concreto; pocos colores vivos.
	vec3 c = vec3(0.56, 0.54, 0.49);
	c = mix(c, vec3(0.58, 0.47, 0.30), step(0.26, a));
	c = mix(c, vec3(0.34, 0.33, 0.31), step(0.42, a));
	c = mix(c, vec3(0.46, 0.29, 0.16), step(0.58, a));
	c = mix(c, vec3(0.34, 0.145, 0.10), step(0.68, a));
	c = mix(c, vec3(0.47, 0.32, 0.28), step(0.76, a));
	c = mix(c, vec3(0.24, 0.36, 0.33), step(0.84, a));
	c = mix(c, vec3(0.25, 0.34, 0.46), step(0.92, a));
	return c * mix(0.78, 1.08, b);
}

void fragment() {
	float a = azar(vec2(floor(propia * 50.0), 3.0));
	float b = azar(vec2(floor(propia * 50.0), 17.0));
	vec3 n = normalize(normal_mundo);

	if (n.y > 0.5) {
		// Azotea: concreto, impermeabilizante rojo o blanco, con agua estancada.
		vec2 p = mundo.xz;
		float medio = manchas(p, 0.09);
		float fino = texture(ruido, p * 0.8).r;
		vec3 base = vec3(0.20, 0.195, 0.18);
		base = mix(base, vec3(0.25, 0.082, 0.052), step(0.45, b));
		base = mix(base, vec3(0.36, 0.355, 0.34), step(0.82, b));
		float sucio = smoothstep(0.25, 0.85, medio * 0.6 + manchas(p, 0.021) * 0.4);
		vec2 m = mojado(p + a * 90.0, 0.8);
		ALBEDO = base * (0.65 + 0.5 * fino) * (1.0 - 0.5 * sucio) * mix(1.0, 0.55, m.x);
		ROUGHNESS = mix(0.88, 0.08, m.x);
		SPECULAR = 0.35;
		NORMAL = normalize(mix(relieve(VERTEX, NORMAL, fino * 0.006), NORMAL, m.x));
	} else {
		vec2 lado = normalize(vec2(-n.z, n.x));
		vec2 p = vec2(dot(mundo.xz, lado), mundo.y);
		float sobre_cimiento = max(mundo.y - propia, 0.0);
		float grande = manchas(p + a * 50.0, 0.035);
		float medio = manchas(p, 0.19);
		float fino = texture(ruido, p * 1.1).r;
		float descuido = smoothstep(0.3, 1.0, fract(a * 13.7 + b));

		vec3 color = pintura(a, b) * (0.92 + 0.16 * medio);
		// La lluvia escurre por el muro y la humedad sube desde el suelo.
		float chorro = texture(ruido, vec2(p.x * 0.55, p.y * 0.025 + a)).r;
		float mancha = smoothstep(0.52, 0.85, chorro) * smoothstep(0.4, 0.7, grande) * (0.3 + 0.7 * descuido);
		color *= 1.0 - 0.45 * mancha;
		float moho = smoothstep(0.50, 0.72, grande * 0.6 + medio * 0.4) * descuido;
		moho = max(moho, exp(-max(sobre_cimiento - 1.0, 0.0) * 1.3) * smoothstep(0.35, 0.65, medio) * 0.8);
		color = mix(color, vec3(0.050, 0.055, 0.034), moho * 0.45);

		ALBEDO = color;
		ROUGHNESS = mix(0.92, 0.74, mancha * agua);
		SPECULAR = 0.3;
		NORMAL = relieve(VERTEX, NORMAL, (fino * 0.0022 + medio * 0.004) * detalle(p, 0.3));
	}
}
