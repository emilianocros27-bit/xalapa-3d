// Funciones que comparten los materiales del bloque de prueba.
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap_anisotropic;

float azar(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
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
