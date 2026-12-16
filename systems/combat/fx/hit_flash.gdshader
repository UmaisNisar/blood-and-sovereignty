shader_type canvas_item;
// The hit flash (Art Bible §8.3; M8 plan D15): every visible texel becomes one flat palette colour, keeping
// its alpha, so the sprite's silhouette flashes white or crimson. Unshaded so lights and darkness don't
// tint it. Pixel-exact: one texel in, one flat colour out; no blur, no blending between texels.
render_mode unshaded;

uniform vec4 flash_color : source_color = vec4(0.964706, 0.941176, 0.886275, 1.0);

void fragment() {
	COLOR = vec4(flash_color.rgb, texture(TEXTURE, UV).a * COLOR.a);
}
