// Verde de cada especie: 0 frondoso, 1 jacaranda, 2 araucaria, 3 palma.
vec3 verde(float especie, float tono) {
	vec3 c = vec3(0.060, 0.105, 0.026);
	if (especie > 2.5) {
		c = vec3(0.080, 0.118, 0.036);
	} else if (especie > 1.5) {
		c = vec3(0.028, 0.062, 0.028);
	} else if (especie > 0.5) {
		c = vec3(0.098, 0.140, 0.040);
	}
	return c * mix(vec3(0.75, 0.80, 0.80), vec3(1.30, 1.15, 0.95), tono);
}
