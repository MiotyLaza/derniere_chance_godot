shader_type canvas_item;
// Passe finale « cinéma » : grain de pellicule, vignette, aberration chromatique légère
// et, pour les Limbes, impulsions de glitch (tranches horizontales décalées + RVB séparé).
// S'applique sur un ColorRect plein écran, dans une CanvasLayer au-dessus du décor.

uniform sampler2D ecran : hint_screen_texture, repeat_disable, filter_linear;
uniform float grain : hint_range(0.0, 0.3) = 0.05;
uniform float vignette : hint_range(0.0, 1.5) = 0.45;
uniform float aberration : hint_range(0.0, 0.02) = 0.0012;
uniform float glitch : hint_range(0.0, 1.0) = 0.0;
uniform float onde : hint_range(0.0, 0.02) = 0.0;   // ondulation lente (air qui tremble)
uniform vec4 teinte_vignette : source_color = vec4(0.04, 0.04, 0.12, 1.0);

float hasard(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	uv.x += sin(uv.y * 18.0 + TIME * 1.3) * onde;
	uv.y += cos(uv.x * 14.0 + TIME * 1.1) * onde * 0.6;
	float cran = floor(TIME * 14.0);
	if (glitch > 0.001) {
		float tranche = floor(uv.y * 28.0);
		float actif = step(0.72, hasard(vec2(tranche, cran)));
		uv.x += (hasard(vec2(cran, tranche)) - 0.5) * 0.12 * glitch * actif;
	}
	float ab = aberration + glitch * 0.012;
	vec3 c;
	c.r = texture(ecran, uv + vec2(ab, 0.0)).r;
	c.g = texture(ecran, uv).g;
	c.b = texture(ecran, uv - vec2(ab, 0.0)).b;
	// Grain
	float g = hasard(SCREEN_UV * vec2(1280.0, 720.0) + cran) - 0.5;
	c += g * grain;
	// Vignette
	vec2 d = SCREEN_UV - vec2(0.5);
	float v = clamp(dot(d, d) * 2.4 * vignette, 0.0, 0.85);
	c = mix(c, teinte_vignette.rgb, v);
	COLOR = vec4(c, 1.0);
}
