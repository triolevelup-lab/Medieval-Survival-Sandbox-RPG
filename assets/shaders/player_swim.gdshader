shader_type canvas_item;
// 0.10.1: material do protagonista = o hit flash de sempre (hit_flash.gdshader) + a submersão da natação.
// Vale para o corpo (nó Sprite) e para as camadas de armadura/arma/ferramenta (use_parent_material), que usam as
// mesmas coordenadas locais da folha 176 × 152 (offset (0, -20), escala 0,5 no nó Sprite).
// O shader não desenha quadros: só desloca o corpo para baixo, cobre a parte que está embaixo d'água (tinta da água +
// pouca opacidade) e faz o corpo boiar 1 px. Em terra (submerge = 0) nada muda.
// Natação própria (oficina): as folhas de nadar e de boiar trazem no ALFA a marca de submersão calculada pela oficina
// (254 = abaixo da superfície, 253 = linha de contato; 255 = acima). A cor do pixel é a do corpo limpo; quem pinta a
// água (cor do lago azul ou do rio dourado) e a espuma continua sendo este shader. Nas folhas de terra e de entrada/saída
// o alfa é só 0 ou 255, então a marca não faz nada e vale a linha horizontal gradual (water_line), como na 0.10.1.

uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);

// 0 = em terra, 1 = nadando. Controlado pelo player.gd só nas transições (entrar/sair).
uniform float submerge : hint_range(0.0, 1.0) = 0.0;
// quanto o corpo desce quando está nadando (pixels LOCAIS; 2 locais = 1 pixel do mundo)
uniform float sink_local = 20.0;
// linha da superfície, em pixels LOCAIS (já com o afundamento): abaixo dela o corpo está embaixo d'água
uniform float water_line = 1000.0;
// boiar: 0 = parado, 1 = sobe e desce 1 pixel do mundo (em degraus inteiros, sem borrar a pixel art)
uniform float bob = 0.0;
uniform float bob_speed = 2.6;
uniform vec4 water_tint : source_color = vec4(0.11, 0.31, 0.57, 1.0);
// parte embaixo d'água: quanto da cor da água entra e quanto do corpo continua aparecendo
uniform float under_tint : hint_range(0.0, 1.0) = 0.55;
uniform float under_alpha : hint_range(0.0, 1.0) = 0.25;
// risco de espuma na linha da água (pixels LOCAIS de altura)
uniform vec4 foam_color : source_color = vec4(0.9, 0.97, 1.0, 1.0);
uniform float foam_local = 2.0;
uniform float foam_mix : hint_range(0.0, 1.0) = 0.55;

varying float local_y;
// alfa do modulate (cor do vértice): o fragmento divide por ele para recuperar o alfa EXATO da textura (a marca)
varying float mod_alpha;

void vertex() {
	mod_alpha = COLOR.a;
	// afundar e boiar em degraus de 1 pixel do mundo (2 locais)
	float sink = floor(sink_local * submerge * 0.5 + 0.5) * 2.0;
	float b = floor(sin(TIME * bob_speed) + 0.5) * 2.0 * bob;
	VERTEX.y += sink + b;
	local_y = VERTEX.y;
}

void fragment() {
	vec4 c = COLOR;
	c.rgb = mix(c.rgb, flash_color.rgb, flash);
	// marca da oficina (só na água: em terra submerge = 0 e nada muda). Textura sem filtro e sem perdas: alfa exato.
	// COLOR já traz a textura (vezes o modulate): sem uma segunda leitura da textura, que custava caro (medido).
	float mark = submerge > 0.0 ? floor(COLOR.a / max(mod_alpha, 0.004) * 255.0 + 0.5) : 255.0;
	if (mark == 254.0 || local_y > water_line) {
		c.rgb = mix(c.rgb, water_tint.rgb, under_tint);
		c.a *= under_alpha;   // (a marca 253/254 é 99 % opaca: a diferença para 255 não aparece)
	} else if (mark == 253.0 || local_y > water_line - foam_local) {
		c.rgb = mix(c.rgb, foam_color.rgb, foam_mix);
	}
	COLOR = c;
}
