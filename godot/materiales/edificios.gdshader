shader_type spatial;
#include "res://materiales/comun.gdshaderinc"
// Muros y azoteas, con las medidas que traen las UV (ver CONTRATO.md):
//   muro  UV = metros a lo largo y sobre el suelo   UV2 = largo, pisos + azar
//   techo UV = este y norte                         UV2 = lleva teja, pisos + azar

const float PISO = 3.0;   // metros
const float VANO = 3.2;   // ancho de muro que le toca a cada ventana

varying flat vec2 datos;

void vertex() {
	SITUAR
	datos = UV2;
	if (UV2 == vec2(0.0)) {
		// Malla sin medidas: el azar sale de una altura propia del edificio.
		datos.y = 0.99 * azar(vec2(floor(mundo.y * 50.0), 3.0));
	}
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

// Parte de un pixel que cae entre dos orillas; a lo lejos da el promedio.
float franja(float x, float desde, float hasta) {
	float w = max(fwidth(x), 1e-4);
	return clamp((min(x + w * 0.5, hasta) - max(x - w * 0.5, desde)) / w, 0.0, 1.0);
}

void fragment() {
	float pisos = floor(datos.y + 0.001);
	float a = fract(datos.y + 0.001);
	float b = fract(a * 37.37 + 0.21);
	float d = fract(a * 71.71 + 0.47);
	vec3 n = normalize(normal_mundo);
	float cerca = cercania(VERTEX);
	bool azotea = n.y > 0.5;
	SPECULAR = azotea ? 0.35 : 0.3;
	ROUGHNESS = azotea ? 0.88 : 0.92;

	if (azotea) {
		// Concreto, impermeabilizante rojo o blanco, o teja vista de lejos.
		vec3 base = vec3(0.20, 0.195, 0.18);
		base = mix(base, vec3(0.25, 0.082, 0.052), step(0.45, b));
		base = mix(base, vec3(0.36, 0.355, 0.34), step(0.82, b));
		base = mix(base, vec3(0.27, 0.105, 0.062) * mix(0.75, 1.1, d), step(0.5, datos.x));
		ALBEDO = base * 0.73;
		if (cerca > 0.0) {
			vec2 p = mundo.xz;
			float medio = manchas(p, 0.09);
			float fino = texture(ruido, p * 0.8).r;
			float sucio = smoothstep(0.25, 0.85, medio * 0.6 + manchas(p, 0.021) * 0.4);
			vec2 m = mojado(p + a * 90.0, 0.8);  // agua estancada
			vec3 color = base * (0.65 + 0.5 * fino) * (1.0 - 0.5 * sucio) * mix(1.0, 0.55, m.x);
			ALBEDO = mix(ALBEDO, color, cerca);
			ROUGHNESS = mix(ROUGHNESS, 0.08, m.x * cerca);
			NORMAL = normalize(mix(NORMAL, relieve(VERTEX, NORMAL, fino * 0.006), (1.0 - m.x) * cerca));
		}
	} else {
		float sobre_suelo = UV.y;
		vec3 base = pintura(a, b);
		// Zócalo: más de la mitad de las casas lo pinta de un tono oscuro.
		float alto = mix(0.6, 1.15, d);
		float w = max(fwidth(sobre_suelo), 1e-4);
		float zocalo = step(0.42, b) * (1.0 - smoothstep(alto - w, alto + w, sobre_suelo)) * step(0.001, datos.x);
		vec3 oscuro = mix(base * 0.42, vec3(0.16, 0.045, 0.032), step(0.68, d));
		base = mix(base, oscuro, zocalo);

		// Solo la versión lejana las pinta: de cerca son piezas aparte.
		if (pisos > 0.5 && datos.x > 1.6) {
			float columnas = max(floor(datos.x / VANO), 1.0);
			float x = UV.x / datos.x * columnas;
			float y = sobre_suelo / PISO;
			float dentro = franja(fract(x), 0.31, 0.69) * franja(fract(y), 0.32, 0.74);
			dentro = mix(dentro, 0.38 * 0.42, smoothstep(0.35, 0.8, max(fwidth(x), fwidth(y))));
			dentro *= step(0.0, y) * step(y, pisos);
			base = mix(base, vec3(0.018, 0.022, 0.026), dentro * 0.9);
			ROUGHNESS = mix(ROUGHNESS, 0.35, dentro);
		}
		ALBEDO = base;

		if (cerca > 0.0) {
			vec2 lado = normalize(vec2(-n.z, n.x));
			vec2 p = vec2(dot(mundo.xz, lado), mundo.y);
			float grande = manchas(p + a * 50.0, 0.035);
			float medio = manchas(p, 0.19);
			float fino = texture(ruido, p * 1.1).r;
			float descuido = smoothstep(0.3, 1.0, fract(a * 13.7 + b));

			vec3 color = base * (0.92 + 0.16 * medio);
			// La lluvia escurre por el muro y la humedad sube desde el suelo.
			float chorro = texture(ruido, vec2(p.x * 0.55, p.y * 0.025 + a)).r;
			float mancha = smoothstep(0.52, 0.85, chorro) * smoothstep(0.4, 0.7, grande) * (0.3 + 0.7 * descuido);
			color *= 1.0 - 0.45 * mancha;
			float moho = smoothstep(0.50, 0.72, grande * 0.6 + medio * 0.4) * descuido;
			moho = max(moho, exp(-max(sobre_suelo, 0.0) * 1.3) * smoothstep(0.35, 0.65, medio) * 0.8);
			color = mix(color, vec3(0.050, 0.055, 0.034), moho * 0.45);

			ALBEDO = mix(ALBEDO, color, cerca);
			ROUGHNESS = mix(ROUGHNESS, 0.74, mancha * agua * cerca);
			NORMAL = normalize(mix(NORMAL, relieve(VERTEX, NORMAL, (fino * 0.0022 + medio * 0.004) * detalle(p, 0.3)), cerca));
		}
	}
}
