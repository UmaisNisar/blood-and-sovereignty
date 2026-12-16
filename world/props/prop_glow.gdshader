shader_type canvas_item;
// Draws only the Candle 4-6 pixels of a prop, unshaded, so flames, lantern glass and lit panes stay
// bright under the CanvasModulate night tint (Art Bible §8.1). Everything else is discarded, so the rest
// of the prop beneath stays lit normally. Used by world/props/prop.gd.
render_mode unshaded;

const vec3 CANDLE_4 = vec3(240.0, 160.0, 51.0) / 255.0;  // #f0a033
const vec3 CANDLE_5 = vec3(255.0, 210.0, 122.0) / 255.0;  // #ffd27a
const vec3 CANDLE_6 = vec3(255.0, 241.0, 201.0) / 255.0;  // #fff1c9
const float TOLERANCE = 0.02;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	bool keep = distance(c.rgb, CANDLE_4) < TOLERANCE || distance(c.rgb, CANDLE_5) < TOLERANCE
			|| distance(c.rgb, CANDLE_6) < TOLERANCE;
	if (c.a < 0.5 || !keep) {
		discard;
	}
	COLOR = c;
}
