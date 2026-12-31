shader_type canvas_item;

// Só a camada de ferramenta recebe esta paleta. Na folha da Oficina o cabo
// tem tons quentes e o metal usa cinzas azulados. Preservar a silhueta,
// a guarda dourada e os reflexos brancos de cada quadro.
uniform vec4 cabo : source_color;
uniform vec4 gume : source_color;

void fragment() {
	vec3 c = COLOR.rgb;
	if (c.r > c.b && c.r > 0.24 && c.r < 0.89 && c.g < 0.8 * c.r && c.b > 0.3 * c.r) {
		COLOR.rgb = mix(cabo.rgb * clamp(c.r / 0.63, 0.0, 1.0), vec3(1.0,0.93,0.77), max(0.0, c.r - 0.63));
	} else if (c.b > c.r && c.g > 0.24) {
		COLOR.rgb = mix(gume.rgb * clamp(c.g / 0.44, 0.0, 1.0), vec3(1.0), max(0.0, c.g - 0.49));
	}
}
