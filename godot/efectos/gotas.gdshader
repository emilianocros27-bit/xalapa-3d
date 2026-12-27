shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;
// Gotas que caen alrededor de la cámara. La malla trae, por gota, un punto al
// azar de una caja de lado 1; aquí se repite la caja y siempre rodea la vista.

uniform vec3 caja = vec3(34.0, 20.0, 34.0);     // metros
uniform vec3 caida = vec3(1.6, -9.0, 0.7);       // metros por segundo
uniform float fuerza : hint_range(0.0, 1.0) = 0.0;
// Altura de lo más alto en cada celda de 1 m; se repite como mosaico alrededor.
uniform sampler2D techos : filter_nearest, repeat_disable;
uniform vec3 color : source_color = vec3(0.80, 0.84, 0.88);

varying float ver;

void vertex() {
	float cual = UV2.x;      // de 0 a 1: con poca lluvia solo caen las primeras
	float prisa = 0.85 + 0.3 * UV2.y;
	vec3 ojo = CAMERA_POSITION_WORLD;
	vec3 centro = ojo - INV_VIEW_MATRIX[2].xyz * caja.x * 0.3;
	vec3 p = VERTEX * caja + caida * prisa * TIME;
	p = centro + mod(p - centro, caja) - caja * 0.5;

	vec3 rumbo = normalize(caida);
	vec3 hacia = p - ojo;
	float lejos = length(hacia);
	// Nunca más delgada que un pixel; lo que engorda lo pierde en opacidad.
	float pixel = lejos * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	float ancho = max(0.0022, pixel);
	vec3 lado = normalize(cross(rumbo, hacia) + vec3(1e-5, 0.0, 0.0));
	p += lado * (UV.x - 0.5) * ancho * 1.6 + rumbo * (UV.y - 0.5) * mix(0.22, 0.42, UV2.y);

	vec3 orilla = 1.0 - smoothstep(0.38, 0.5, abs(p - centro) / caja);
	ver = clamp(0.0022 / ancho * 2.2, 0.12, 1.0) * orilla.x * orilla.y * orilla.z;
	ver *= smoothstep(0.5, 1.2, lejos);
	int lado_mapa = textureSize(techos, 0).x;
	ivec2 celda = ivec2(floor(p.xz)) % lado_mapa;
	celda = (celda + lado_mapa) % lado_mapa;  // el resto de un negativo sale negativo
	bool tapada = p.y < texelFetch(techos, celda, 0).r;
	if (cual > fuerza || ver <= 0.0 || tapada) {
		p = ojo;  // todos los vértices en un punto: no se dibuja
		ver = 0.0;
	}
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float borde = 1.0 - abs(UV.x - 0.5) * 2.0;
	float punta = smoothstep(0.0, 0.3, UV.y) * smoothstep(1.0, 0.7, UV.y);
	ALBEDO = color;
	ALPHA = ver * borde * punta * 0.42;
}
