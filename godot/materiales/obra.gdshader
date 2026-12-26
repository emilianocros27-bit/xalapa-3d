shader_type spatial;
#include "res://materiales/comun.gdshaderinc"
// Muros, piedra, teja, madera, metal y tela de lugares icónicos y piezas
// repetidas. Se mapea en los ejes del edificio, así las hiladas siguen la
// fachada; con `usa_uv`, en los metros que trae la malla.

uniform vec3 color : source_color = vec3(0.6);
uniform float rugoso = 0.9;
uniform float metal = 0.0;
uniform float grano = 0.0015;       // relieve fino, en metros
uniform float variacion = 0.12;     // manchas claras y oscuras
uniform float escurrido = 0.0;      // chorreaduras de lluvia
uniform float musgo = 0.0;          // en juntas y caras que miran al cielo
uniform vec2 pieza = vec2(0.0);     // sillar, teja o tabla: ancho y alto en metros
uniform float junta = 0.006;        // media junta, en metros
uniform float hundido = 0.004;      // cuánto se mete la junta
uniform float curva = 0.0;          // lomo de cada pieza, en metros: teja
uniform float veta = 0.0;           // fibra vertical de la madera
uniform bool usa_uv = false;        // tejados: a lo largo del alero y pendiente arriba

varying vec3 propio;
varying vec3 normal_propia;

void vertex() {
	SITUAR
	propio = VERTEX;
	normal_propia = NORMAL;
}

void fragment() {
	ALBEDO = color;
	ROUGHNESS = rugoso;
	METALLIC = metal;
	SPECULAR = 0.35;
	float cerca = cercania(VERTEX);
	if (cerca > 0.0) {
		vec3 n = abs(normal_propia);
		bool plano = usa_uv || n.y > max(n.x, n.z);
		vec2 p = usa_uv ? UV : plano ? propio.xz : vec2(n.x > n.z ? propio.z : propio.x, propio.y);
		float medio = manchas(p, 0.13);
		float fino = texture(ruido, p * 1.1).r;
		float polvo = texture(ruido, p * 4.3).r;
		float h = (polvo * 0.6 + fino * 0.4) * grano * detalle(p, 0.05);

		vec3 c = color * (1.0 + variacion * (medio + fino * 0.6 - 0.8) * 2.0);
		if (pieza.x > 0.0) {
			vec2 t = p / pieza;
			t.x += curva > 0.0 ? 0.0 : 0.5 * mod(floor(t.y), 2.0);  // la teja va en canales
			vec2 orilla = (0.5 - abs(fract(t) - 0.5)) * pieza;
			float ver = detalle(p, min(pieza.x, pieza.y));
			float ancho = max(fwidth(p.x), fwidth(p.y));
			float raya = (1.0 - smoothstep(junta * 0.5, junta + ancho, min(orilla.x, orilla.y))) * ver;
			c *= mix(1.0, 0.82 + 0.36 * azar(floor(t)), ver);
			c *= 1.0 - 0.45 * raya;
			c = mix(c, vec3(0.035, 0.045, 0.016), raya * musgo * 0.6);
			h -= hundido * raya;
			h += curva * sin(PI * fract(t.x)) * ver;
			c *= mix(1.0, 0.72 + 0.4 * sin(PI * fract(t.x)), step(0.0001, curva) * ver);
		}
		if (veta > 0.0) {
			float fibra = texture(ruido, vec2(p.x * 2.6, p.y * 0.11)).r;
			c *= 1.0 + veta * (fibra - 0.5) * 2.0;
			h += fibra * 0.002 * veta * detalle(p, 0.08);
		}
		if (!plano) {
			// Dos anchos de chorro, y solo en algunas zonas del muro.
			float chorro = texture(ruido, vec2(p.x * 0.31, p.y * 0.017 + 0.2)).r * 0.6
					+ texture(ruido, vec2(p.x * 0.83 + 0.4, p.y * 0.029)).r * 0.4;
			float zona = smoothstep(0.46, 0.66, manchas(p + 37.0, 0.031));
			float mancha = smoothstep(0.50, 0.74, chorro) * zona;
			c *= 1.0 - escurrido * mancha;
		}
		float verdin = musgo * smoothstep(0.52, 0.74, medio * 0.7 + fino * 0.3) * (plano ? 0.7 : 0.3);
		c = mix(c, vec3(0.045, 0.052, 0.024), verdin);

		ALBEDO = mix(color, max(c, vec3(0.0)), cerca);
		ROUGHNESS = clamp(rugoso + (fino - 0.5) * 0.15 * cerca, 0.05, 1.0);
		NORMAL = normalize(mix(NORMAL, relieve(VERTEX, NORMAL, h), cerca));
	}
}
