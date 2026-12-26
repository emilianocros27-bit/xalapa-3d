shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
#include "res://visor/bloque_prueba/comun.gdshaderinc"
uniform sampler2D ramillete : source_color, filter_linear_mipmap_anisotropic;
varying float tono;

void vertex() {
	vec3 m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	tono = fract(MODEL_MATRIX[3].x * 0.137 + MODEL_MATRIX[3].z * 0.071);
	float brisa = sin(TIME * 1.3 + m.x * 0.35 + m.z * 0.28) + 0.4 * sin(TIME * 3.7 + m.x * 1.9 + m.y);
	VERTEX.xz += brisa * 0.018 * clamp(VERTEX.y * 0.3, 0.0, 1.0);
}

void fragment() {
	vec4 hoja = texture(ramillete, UV);
	vec3 verde = mix(vec3(0.035, 0.085, 0.016), vec3(0.085, 0.125, 0.024), tono * 0.6 + COLOR.r * 0.4);
	// Hacia dentro de la copa llega menos luz.
	float hondo = mix(0.35, 1.0, COLOR.g);
	ALBEDO = verde * (0.45 + 0.75 * hoja.g) * hondo;
	ALPHA = hoja.a;
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	ROUGHNESS = 0.55;
	SPECULAR = 0.35;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	BACKLIGHT = vec3(0.075, 0.10, 0.014) * hondo;
	AO = hondo;
}
