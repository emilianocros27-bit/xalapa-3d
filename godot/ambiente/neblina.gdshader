shader_type fog;
// Bancos de neblina que se mueven con el viento y se asientan en lo bajo.

uniform sampler3D ruido : repeat_enable, filter_linear;
uniform vec3 color : source_color = vec3(0.95, 0.96, 0.98);
uniform float densidad = 0.017;
uniform float altura_media = 11.0;
uniform vec3 viento = vec3(0.9, 0.0, 0.35);
// Plano medio del relieve: y = c + a·x + b·z.
uniform vec3 plano = vec3(0.045, 0.03, 18.0);
// Con ciudad real, su relieve: x y z de la esquina noroeste, ancho y alto en metros.
uniform sampler2D relieve : repeat_disable, filter_linear;
uniform vec4 zona = vec4(0.0);

void fog() {
	vec3 p = WORLD_POSITION;
	float suelo = plano.x * p.x + plano.y * p.z + plano.z;
	if (zona.z > 0.0) {
		suelo = textureLod(relieve, (p.xz - zona.xy) / zona.zw, 0.0).r;
	}
	float sobre_suelo = max(p.y - suelo, 0.0);
	float asentada = exp(-sobre_suelo / altura_media);
	vec3 q = p - viento * TIME;
	float grande = texture(ruido, q * vec3(0.0045, 0.009, 0.0045)).r;
	float fino = texture(ruido, q * vec3(0.021, 0.034, 0.021)).r;
	float banco = smoothstep(0.38, 0.8, grande * 0.72 + fino * 0.28);
	DENSITY = densidad * asentada * (0.12 + 1.9 * banco);
	ALBEDO = color;
}
