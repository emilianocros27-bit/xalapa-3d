shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;
// Corona de gotitas donde cae una gota. Cada copia guarda su punto y su hora.

uniform float ahora = 0.0;                       // reloj de lluvia.gd, en segundos
uniform float dura = 0.22;
uniform vec3 color : source_color = vec3(0.80, 0.84, 0.88);

varying float edad;
varying float azar;
varying float lejos;

void vertex() {
	edad = (ahora - INSTANCE_CUSTOM.x) / dura;
	azar = INSTANCE_CUSTOM.y;
	vec3 pie = MODEL_MATRIX[3].xyz;
	lejos = distance(pie, CAMERA_POSITION_WORLD);
	float ancho = mix(0.07, 0.13, azar);
	vec3 p = pie;
	if (edad >= 0.0 && edad < 1.0) {
		// De pie hacia la cámara; vista desde arriba se acuesta con ella.
		p += INV_VIEW_MATRIX[0].xyz * (UV.x - 0.5) * ancho + normalize(INV_VIEW_MATRIX[1].xyz + vec3(0.0, 0.3, 0.0)) * UV.y * ancho * 0.6;
	}
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	// Cinco gotitas que salen del centro, suben y caen.
	float hay = 0.0;
	for (int k = 0; k < 5; k++) {
		float lado = (float(k) - 2.0) / 2.0 + (fract(azar * 17.0 + float(k) * 0.37) - 0.5) * 0.35;
		float alto = mix(0.55, 0.9, fract(azar * 31.0 + float(k) * 0.61));
		vec2 c = vec2(0.5 + lado * 0.42 * edad, 0.08 + alto * 4.0 * edad * (1.0 - edad) * 0.9);
		vec2 d = (UV - c) * vec2(1.0, 0.6);
		hay = max(hay, 1.0 - smoothstep(0.035, 0.075, length(d)));
	}
	ALBEDO = color;
	ALPHA = hay * (1.0 - edad * edad) * 0.55 * (1.0 - smoothstep(9.0, 13.0, lejos));
}
