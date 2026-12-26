shader_type spatial;
#include "res://visor/bloque_prueba/comun.gdshaderinc"
uniform sampler2D celdas : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = mundo.xz;
	// En franjas más finas que un pixel el color se extrapola fuera de rango.
	vec4 tipo = clamp(COLOR, 0.0, 1.0);
	float grande = texture(ruido, p * 0.011).r;
	float medio = texture(ruido, p * 0.083 + 0.3).r;
	float fino = texture(ruido, p * 0.71).r;
	float grano = texture(ruido, p * 3.7).r;

	// Asfalto mojado con parches y grietas.
	vec3 asfalto = mix(vec3(0.060, 0.059, 0.057), vec3(0.105, 0.102, 0.097), medio);
	asfalto *= 0.75 + 0.5 * grano;
	float grieta = 1.0 - smoothstep(0.0, 0.06, texture(celdas, p * 0.05 + fino * 0.012).r);
	grieta *= smoothstep(0.45, 0.6, grande) * detalle(p, 0.25);
	asfalto *= 1.0 - 0.6 * grieta;
	float h_asfalto = grano * 0.006 - grieta * 0.012;

	// Adoquín a tresbolillo.
	vec2 t = p / vec2(0.24, 0.16);
	t.x += 0.5 * mod(floor(t.y), 2.0);
	vec2 q = abs(fract(t) - 0.5);
	float ver_piedra = detalle(p, 0.16);
	float piedra = (1.0 - smoothstep(0.38, 0.49, q.x)) * (1.0 - smoothstep(0.34, 0.48, q.y));
	float id = azar(floor(t));
	vec3 adoquin = mix(vec3(0.070, 0.068, 0.066), vec3(0.15, 0.135, 0.12), mix(0.5, id, ver_piedra));
	adoquin *= mix(1.0, 0.45 + 0.65 * piedra, ver_piedra) * (0.7 + 0.6 * fino);
	float h_adoquin = (piedra * 0.022 + id * 0.006 * piedra) * ver_piedra + grano * 0.003;

	// Banqueta de concreto en losas, con musgo en las juntas.
	float ancho = max(fwidth(p.x), fwidth(p.y));
	vec2 losa = abs(fract(p / 1.25) - 0.5) * 1.25;
	float junta = smoothstep(0.60 - ancho, 0.618, max(losa.x, losa.y)) * detalle(p, 0.10);
	vec3 banqueta = mix(vec3(0.15, 0.148, 0.14), vec3(0.27, 0.262, 0.245), medio * 0.6 + fino * 0.4);
	banqueta *= 0.88 + 0.24 * azar(floor(p / 1.25));
	banqueta = mix(banqueta, vec3(0.035, 0.05, 0.018), max(junta * 0.8, smoothstep(0.6, 0.78, medio) * 0.35));
	float h_banqueta = grano * 0.002 - junta * 0.012;

	vec3 pasto = mix(vec3(0.022, 0.050, 0.010), vec3(0.070, 0.115, 0.024), fino * 0.55 + grano * 0.45);
	pasto = mix(pasto, vec3(0.060, 0.042, 0.026), smoothstep(0.58, 0.72, medio) * 0.75);
	float h_pasto = (grano + fino) * 0.016;

	// La guarnición es vertical: se mapea con la altura para no estirar la textura.
	float canto = texture(ruido, vec2(p.x + p.y, mundo.y * 1.5) * 0.9).r;

	float jardin = clamp(1.0 - tipo.r - tipo.g - tipo.b - tipo.a, 0.0, 1.0);
	vec3 color = asfalto * tipo.r + adoquin * tipo.g + banqueta * tipo.b
			+ vec3(0.21, 0.205, 0.19) * (0.6 + 0.8 * canto) * tipo.a + pasto * jardin;
	float h = h_asfalto * tipo.r + h_adoquin * tipo.g + h_banqueta * tipo.b + h_pasto * jardin;

	// Agua: el pavimento está húmedo y se encharca donde el ruido lo marca.
	float calle = tipo.r + tipo.g;
	float hoyo = grande * 0.62 + medio * 0.38 + (1.0 - tipo.g * piedra * ver_piedra) * 0.02;
	float charco = smoothstep(0.645, 0.675, hoyo) * (calle + 0.5 * tipo.b);
	float humedo = smoothstep(0.36, 0.66, hoyo);
	color *= mix(1.0, 0.55, max(humedo * 0.55, charco) * (1.0 - jardin));

	ALBEDO = color;
	float seco = mix(0.78, 0.95, jardin);
	ROUGHNESS = mix(mix(seco, 0.42, humedo * (1.0 - jardin)) + (fino - 0.5) * 0.12, 0.05, charco);
	SPECULAR = mix(mix(0.3, 0.5, charco), 0.2, jardin);
	NORMAL = normalize(mix(relieve(VERTEX, NORMAL, h), NORMAL, charco * 0.96));
	// La cara de la guarnición mira a la calle, no hacia arriba.
	vec3 cara = cross(dFdx(VERTEX), dFdy(VERTEX));
	float area = length(cara);
	if (tipo.a > 0.9 && area > 1e-12 && area < 1e12) {
		NORMAL = dot(cara, VIEW) < 0.0 ? -cara / area : cara / area;
	}
	AO = mix(1.0, 0.55 + 0.45 * piedra, tipo.g * ver_piedra * (1.0 - charco));
}
