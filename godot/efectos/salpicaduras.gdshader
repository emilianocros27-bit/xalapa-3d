shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;
// Gotitas que saltan donde cae una gota. Cada copia guarda su punto y su hora.

uniform float ahora = 0.0;                       // reloj de lluvia.gd, en segundos
uniform float dura = 0.22;
uniform vec3 color : source_color = vec3(0.70, 0.74, 0.78);

varying float edad;
varying float azar;
varying float lejos;

void vertex() {
	edad = (ahora - INSTANCE_CUSTOM.x) / dura;
	azar = INSTANCE_CUSTOM.y;
	vec3 pie = MODEL_MATRIX[3].xyz;
	lejos = distance(pie, CAMERA_POSITION_WORLD);
	float ancho = mix(0.08, 0.15, azar);
	vec3 p = pie;
	if (edad >= 0.0 && edad < 1.0) {
		// De pie hacia la cámara; vista desde arriba se acuesta con ella.
		p += INV_VIEW_MATRIX[0].xyz * (UV.x - 0.5) * ancho + normalize(INV_VIEW_MATRIX[1].xyz + vec3(0.0, 0.3, 0.0)) * UV.y * ancho * 0.6;
	}
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	// Gotitas disparejas que salen del centro, suben y caen, cada una a su ritmo.
	float hay = 0.0;
	for (int k = 0; k < 7; k++) {
		float a = fract(azar * 17.0 + float(k) * 0.618);
		float b = fract(azar * 53.0 + float(k) * 0.377);
		float t = edad * mix(1.0, 1.7, b);
		if (t >= 1.0) {
			continue;
		}
		vec2 c = vec2(0.5 + (a - 0.5) * 0.9 * t, 0.05 + mix(0.25, 0.9, b * b) * 4.0 * t * (1.0 - t));
		vec2 d = (UV - c) * vec2(1.0, 0.6);
		float radio = mix(0.03, 0.07, fract(a * 7.0 + b));
		hay = max(hay, (1.0 - smoothstep(radio * 0.4, radio, length(d))) * (1.0 - t * t));
	}
	ALBEDO = color;
	ALPHA = hay * 0.6 * (1.0 - smoothstep(9.0, 13.0, lejos));
}
