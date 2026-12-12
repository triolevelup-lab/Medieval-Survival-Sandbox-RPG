shader_type canvas_item;
// Hit flash: pinta o sprite com uma cor sólida (mantém transparência e contorno).
// flash = 0 -> sprite normal; flash = 1 -> silhueta totalmente na cor escolhida.

uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);

void fragment() {
	COLOR.rgb = mix(COLOR.rgb, flash_color.rgb, flash);
}
