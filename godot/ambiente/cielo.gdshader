shader_type sky;
// Amanecer nublado: horizonte cálido hacia el sol y gris azulado al otro lado.

uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform vec3 cenit : source_color = vec3(0.45, 0.55, 0.67);
uniform vec3 horizonte : source_color = vec3(0.78, 0.80, 0.82);
uniform vec3 horizonte_sol : source_color = vec3(1.0, 0.80, 0.62);
uniform vec3 nube_sombra : source_color = vec3(0.60, 0.64, 0.70);
uniform vec3 nube_luz : source_color = vec3(1.0, 0.88, 0.78);
uniform float cobertura = 0.5;
uniform float nublado : hint_range(0.0, 1.0) = 0.0;   // 1: cielo cerrado de lluvia

void sky() {
	vec3 d = EYEDIR;
	float hacia_sol = max(dot(d, LIGHT0_DIRECTION), 0.0);
	float alto = max(d.y, 0.0);
	vec3 borde = mix(horizonte, horizonte_sol, pow(hacia_sol, 3.0));
	vec3 color = mix(borde, cenit, 1.0 - exp(-alto * 3.2));

	vec2 uv = d.xz / (alto + 0.22);
	float n = texture(ruido, uv * 0.11 + TIME * 0.0004).r * 0.65
			+ texture(ruido, uv * 0.31 - TIME * 0.0003).r * 0.35;
	float nube = smoothstep(1.0 - cobertura - 0.12, 1.0 - cobertura + 0.22, n);
	float grosor = smoothstep(0.45, 0.8, n);
	vec3 luz = mix(nube_luz, nube_sombra, grosor * (1.0 - 0.6 * pow(hacia_sol, 4.0)));
	color = mix(color, luz, nube * smoothstep(0.02, 0.22, alto) * 0.85);

	vec3 cerrado = mix(vec3(0.43, 0.46, 0.49), vec3(0.27, 0.30, 0.34), smoothstep(0.3, 0.75, n) * smoothstep(0.0, 0.3, alto));
	color = mix(color, cerrado, nublado);

	color += horizonte_sol * (pow(hacia_sol, 20.0) * 0.16 + pow(hacia_sol, 350.0) * 0.5) * (1.0 - nublado);
	if (!AT_CUBEMAP_PASS) {
		float disco = smoothstep(0.99990, 0.99996, hacia_sol);
		color += horizonte_sol * disco * 4.0 * (1.0 - 0.7 * nube) * (1.0 - nublado);
	}
	color = mix(color, mix(borde, cerrado, nublado) * 0.55, smoothstep(0.0, -0.25, d.y));
	if (AT_CUBEMAP_PASS) {
		// Con neblina la luz del cielo llega casi gris; sin esto las sombras salen azules.
		color = mix(color, vec3(dot(color, vec3(0.2126, 0.7152, 0.0722))), 0.6);
	}
	COLOR = color;
}
