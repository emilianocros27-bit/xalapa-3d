// Funciones que comparten los materiales de la ciudad. Todo en metros de mundo.
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D celdas : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float agua : hint_range(0.0, 1.0) = 0.5;

// A esta distancia empieza y termina de quitarse el detalle; más allá queda el color.
const float LEJOS_DESDE = 260.0;
const float LEJOS_HASTA = 420.0;

varying vec3 mundo;
varying vec3 normal_mundo;

// Va dentro de vertex(): Godot no deja asignar varyings en otra función.
#define SITUAR mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; normal_mundo = mat3(MODEL_MATRIX) * NORMAL;

// 1 cerca y 0 a lo lejos. Con 0 se saltan las texturas; en el borde pesa casi
// nada, así que no se nota si una derivada cruza la rama.
float cercania(vec3 vista) {
	return 1.0 - smoothstep(LEJOS_DESDE, LEJOS_HASTA, length(vista));
}

float azar(vec2 p) {
	p = fract(mod(p, 1024.0) * vec2(0.1234, 0.4562));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y * 95.43);
}

// Dos escalas giradas y sumadas: la repetición de la textura deja de notarse.
float manchas(vec2 p, float escala) {
	vec2 g = vec2(p.x * 0.8 - p.y * 0.6, p.x * 0.6 + p.y * 0.8);
	return texture(ruido, p * escala).r * 0.6 + texture(ruido, g * escala * 0.37 + 0.31).r * 0.4;
}

// Normal en espacio de vista a partir de una altura en metros.
vec3 relieve(vec3 vista, vec3 n, float h) {
	vec3 dx = dFdx(vista);
	vec3 dy = dFdy(vista);
	vec3 r1 = cross(dy, n);
	vec3 r2 = cross(n, dx);
	float det = dot(dx, r1);
	vec3 g = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	vec3 r = max(abs(det), 1e-9) * n - g;
	float largo = length(r);
	// En bordes de un pixel las derivadas pueden no ser válidas.
	return largo > 1e-12 && largo < 1e12 ? r / largo : n;
}

// 1 cerca y 0 cuando el detalle mide menos que un pixel.
float detalle(vec2 p, float tam) {
	vec2 w = fwidth(p);
	return 1.0 - smoothstep(0.15, 0.55, max(w.x, w.y) / tam);
}

// Charcos: solo donde el suelo es casi plano. x = charco, y = humedad.
vec2 mojado(vec2 p, float encharca) {
	float plano = smoothstep(0.985, 0.998, normalize(normal_mundo).y);
	float hoyo = manchas(p, 0.017) * 0.6 + manchas(p, 0.11) * 0.4;
	float nivel = mix(0.86, 0.50, agua);
	float charco = smoothstep(nivel, nivel + 0.025, hoyo) * plano * encharca;
	float humedo = smoothstep(nivel - 0.26, nivel + 0.02, hoyo) * smoothstep(0.0, 0.3, agua);
	return vec2(charco, humedo);
}
