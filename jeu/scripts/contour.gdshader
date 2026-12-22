shader_type canvas_item;
// Fin contour clair pour que le soldat reste visible sur les décors sombres.
uniform vec4 couleur : source_color = vec4(0.95, 0.86, 0.66, 0.55);
varying vec4 teinte;
void vertex() {
	teinte = COLOR;
}
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float a = 0.0;
	a = max(a, texture(TEXTURE, UV + vec2(TEXTURE_PIXEL_SIZE.x, 0.0)).a);
	a = max(a, texture(TEXTURE, UV - vec2(TEXTURE_PIXEL_SIZE.x, 0.0)).a);
	a = max(a, texture(TEXTURE, UV + vec2(0.0, TEXTURE_PIXEL_SIZE.y)).a);
	a = max(a, texture(TEXTURE, UV - vec2(0.0, TEXTURE_PIXEL_SIZE.y)).a);
	COLOR = c.a > 0.5 ? vec4(c.rgb * 1.5 + 0.02, c.a) * teinte : vec4(couleur.rgb, couleur.a * step(0.5, a)) * teinte;
}
