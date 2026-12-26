shader_type spatial;
// Corteza con grietas a lo largo, y musgo abajo.

uniform sampler2D ruido : repeat_enable, filter_linear_mipmap_anisotropic;
varying flat vec3 propio;
varying float altura;

void vertex() {
	propio = INSTANCE_CUSTOM.xyw;
	altura = VERTEX.y * INSTANCE_CUSTOM.w;
}

void fragment() {
	bool palma = propio.x > 2.5;
	float grieta = texture(ruido, vec2(UV.x * 1.0 + propio.y, altura * 0.12)).r;
	float fino = texture(ruido, vec2(UV.x * 2.0, altura * 0.7)).r;
	vec3 c = palma ? vec3(0.19, 0.165, 0.135) : vec3(0.095, 0.075, 0.055);
	c *= 0.45 + 0.8 * grieta + 0.3 * fino;
	if (palma) {
		c *= 0.8 + 0.2 * smoothstep(0.0, 0.25, fract(altura * 5.0));
	}
	float musgo = smoothstep(0.45, 0.65, fino) * (1.0 - smoothstep(0.5, 4.0, altura));
	ALBEDO = mix(c, vec3(0.045, 0.060, 0.020), musgo * 0.7);
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
