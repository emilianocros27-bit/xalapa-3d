shader_type spatial;
render_mode cull_disabled;
#include "res://naturaleza/colores.gdshaderinc"
// Hojas de cerca: cartas recortadas, con luz que las atraviesa y algo de viento.

uniform sampler2D hojas : filter_linear_mipmap;
varying flat vec2 propio;

void vertex() {
	propio = INSTANCE_CUSTOM.xy;
	vec3 lugar = MODEL_MATRIX[3].xyz;
	float mece = VERTEX.y * VERTEX.y * 0.10 / max(INSTANCE_CUSTOM.z, 0.5);
	float t = TIME * 1.1 + lugar.x * 0.21 + lugar.z * 0.17;
	VERTEX.x += (sin(t) + 0.4 * sin(t * 2.7 + VERTEX.z * 5.0)) * mece;
	VERTEX.z += cos(t * 0.8 + VERTEX.x * 4.0) * mece * 0.7;
}

void fragment() {
	vec4 h = texture(hojas, UV);
	// Los mipmaps adelgazan el recorte: se compensa con la distancia.
	vec2 px = fwidth(UV) * vec2(textureSize(hojas, 0));
	ALPHA = h.a * (1.0 + 0.10 * max(0.0, log2(max(px.x, px.y))));
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	vec3 c = verde(propio.x, propio.y) * (0.45 + 0.85 * h.r) * (0.35 + 0.75 * COLOR.r);
	ALBEDO = c;
	BACKLIGHT = c * 0.45;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ROUGHNESS = 0.65;
	SPECULAR = 0.08;
	AO = 0.3 + 0.7 * COLOR.r;
}
