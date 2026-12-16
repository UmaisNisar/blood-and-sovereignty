// Enhanced Senses, a sensed figure (M14 plan E12): the 1 px inner edge of a sprite's opaque pixels in one flat
// colour, nothing inside. Drawn on the Senses rim layer above the dimmed world, so a figure behind a prop or a
// wall shows as its outline, and a figure in plain sight keeps its own art (only its edge is recoloured).
// Per pixel and nearest only: no blur, no bloom (Art Bible §8.3). A pixel at the frame's border counts its
// outside neighbours as opaque (the texture clamps), so a figure touching its frame edge loses that edge only.
shader_type canvas_item;

uniform vec4 colour : source_color = vec4(1.0);

void fragment() {
	float a = texture(TEXTURE, UV).a;
	vec2 px = TEXTURE_PIXEL_SIZE;
	float inside = texture(TEXTURE, UV + vec2(px.x, 0.0)).a * texture(TEXTURE, UV - vec2(px.x, 0.0)).a
			* texture(TEXTURE, UV + vec2(0.0, px.y)).a * texture(TEXTURE, UV - vec2(0.0, px.y)).a;
	float edge = (a > 0.0 && inside <= 0.0) ? 1.0 : 0.0;
	COLOR = vec4(colour.rgb, colour.a * edge);
}
