// Anillos que dejan las gotas en los charcos. Va después de comun.gdshaderinc.
uniform float lluvia : hint_range(0.0, 1.0) = 0.0;

// Una gota por celda y por ciclo. Devuelve la inclinación del agua en x y z.
vec2 _anillos(vec2 p, float celda, float semilla) {
	vec2 q = p / celda;
	vec2 casa = floor(q);
	float ritmo = TIME * 1.4 + azar(casa + semilla) * 7.0;
	float vez = mod(floor(ritmo), 64.0);
	float edad = fract(ritmo);
	vec2 azares = vec2(azar(casa + vez + semilla), azar(casa + vez * 1.7 + semilla + 5.0));
	// La gota cae lejos de la orilla de su celda, para que el anillo no se corte.
	vec2 d = fract(q) - (0.35 + 0.3 * azares);
	float r = length(d);
	float frente = r - edad * 0.33;
	float onda = sin(frente * 60.0) * (1.0 - smoothstep(0.0, 0.07, abs(frente))) * (1.0 - edad);
	return d / max(r, 0.001) * onda * step(azares.x * 0.98, lluvia);
}

// Normal del charco con lluvia. `charco` va de 0 a 1.
vec3 ondas(vec3 n, vec2 p, float charco, mat4 vista) {
	if (lluvia <= 0.0 || charco <= 0.01) {
		return n;
	}
	vec2 s = (_anillos(p, 0.26, 3.0) + _anillos(p + 0.13, 0.17, 41.0)) * 0.22 * charco;
	return normalize(n + (vista * vec4(s.x, 0.0, s.y, 0.0)).xyz);
}
