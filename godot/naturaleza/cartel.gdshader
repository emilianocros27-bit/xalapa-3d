shader_type spatial;
render_mode cull_disabled, shadows_disabled;
#include "res://naturaleza/colores.gdshaderinc"
// Árbol lejano: un cuadro de cara a la cámara, recortado con la silueta.

uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform vec2 centro = vec2(0.0);
uniform float radio = 0.0;

varying flat vec4 propio;
varying flat float parado;   // 1 visto de lado y 0 desde arriba
varying vec2 q;

void vertex() {
	propio = INSTANCE_CUSTOM;
	float copa = INSTANCE_CUSTOM.z;
	float alto = INSTANCE_CUSTOM.w;
	vec3 pie = MODEL_MATRIX[3].xyz;
	vec3 medio = pie + vec3(0.0, alto * 0.5, 0.0);
	vec3 hacia = normalize(CAMERA_POSITION_WORLD - medio);
	vec3 derecha = normalize(cross(vec3(0.0, 1.0, 0.0), hacia) + vec3(1e-5, 0.0, 0.0));
	vec3 arriba = cross(hacia, derecha);
	parado = arriba.y;
	float medida = length(vec2(alto * 0.5 * arriba.y, copa * length(arriba.xz)));
	// Este árbol ya está puesto con detalle.
	float ver = distance(pie.xz, centro) < radio ? 0.0 : 1.0;
	q = VERTEX.xy;
	vec3 p = medio + (derecha * VERTEX.x * copa + arriba * VERTEX.y * medida) * ver;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz;
}

void fragment() {
	// Bultos de la copa y, encima, ramos de hojas de tamaño real.
	vec2 metros = q * vec2(propio.z, propio.w * 0.5);
	float bulto = texture(ruido, q * vec2(0.16, 0.30) + propio.y * 7.0).r;
	float ramo = texture(ruido, metros * 0.16 + propio.y * 3.0).r;
	float grano = bulto * 0.45 + ramo * 0.55;
	float orilla = (bulto - 0.5) * 0.8 + (ramo - 0.5) * 1.1;
	float lado = smoothstep(0.35, 0.8, parado);
	// Copa vista de lado, según la especie, y redonda desde arriba.
	vec2 c = vec2(q.x, (q.y - 0.32) / 0.68);
	float especie = propio.x;
	float largo = length(c);
	if (especie > 2.5) {
		c = vec2(q.x, (q.y - 0.72) / 0.28);
		largo = length(c) + 0.25 * abs(sin(atan(c.y, c.x) * 5.0));
	} else if (especie > 1.5) {
		c = vec2(q.x, q.y);
		float cono = max(0.06, 0.95 * (1.0 - q.y) * 0.55);
		largo = max(abs(q.x) / cono, q.y < -0.7 ? 2.0 : 0.0);
	}
	largo = mix(length(q), largo, lado);
	float copa = 1.0 - smoothstep(0.80, 0.90, largo + orilla * 0.55);
	float tronco = abs(q.x) < 0.075 && q.y < 0.3 && lado > 0.5 ? 1.0 : 0.0;
	ALPHA = max(copa, tronco);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	float arriba_abajo = mix(1.0, 0.55 + 0.45 * smoothstep(-0.7, 0.6, q.y), lado);
	vec3 hoja = verde(especie, propio.y) * (0.05 + 1.35 * grano) * arriba_abajo;
	ALBEDO = copa > 0.5 ? hoja : vec3(0.08, 0.065, 0.05);
	BACKLIGHT = hoja * 0.3;
	vec2 n = clamp(vec2(q.x, mix(q.y, c.y, lado)), -1.0, 1.0) * 0.8;
	NORMAL = normalize(vec3(n + (grano - 0.5) * 1.6, sqrt(max(0.15, 1.0 - dot(n, n)))));
	ROUGHNESS = 0.8;
	SPECULAR = 0.2;
}
