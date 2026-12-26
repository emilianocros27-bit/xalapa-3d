shader_type spatial;
// Lagos y arroyos: agua verdosa que refleja el cielo, con ondas pequeñas.

uniform sampler2D ruido : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float corriente = 0.0;
varying vec3 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float altura(vec2 p) {
	float t = TIME * mix(0.010, 0.05, corriente);
	return texture(ruido, p * 0.11 + vec2(t, t * 0.6)).r * 0.6 + texture(ruido, p * 0.31 - vec2(t * 0.8, t)).r * 0.4;
}

void fragment() {
	vec2 p = mundo.xz;
	float lejos = length(VERTEX);
	float fuerza = mix(0.05, 0.12, corriente) / (1.0 + lejos * 0.012);
	float e = 0.15;
	float h = altura(p);
	vec2 cuesta = vec2(altura(p + vec2(e, 0.0)) - h, altura(p + vec2(0.0, e)) - h) / e;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(-cuesta.x * fuerza, 1.0, -cuesta.y * fuerza)), 0.0)).xyz);
	float fondo = texture(ruido, p * 0.013).r;
	ALBEDO = mix(vec3(0.018, 0.032, 0.020), vec3(0.042, 0.052, 0.026), fondo);
	ROUGHNESS = 0.06;
	SPECULAR = 0.5;
}
