// Disposable M3 art test: Enhanced Senses, world layer (Art Bible §8.3).
// A per-pixel colour transform of what is already on screen: no blur, no bloom, no neighbour reads.
// Each pixel moves toward the Night ramp hue (desaturate) and is dimmed by a tone curve: shadows keep
// their value, mid-tones and highlights (lit floors, lamps, pale stone) are pulled down to `darken`.
// A flat multiply would shrink the dark-outline-against-dark-floor contrast that keeps characters
// readable (Art Bible §4.3); the curve dims the world without crushing that separation.
// The curve stays monotonic for darken >= 0.5, so value order never flips.
shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_nearest;
uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform float darken : hint_range(0.5, 1.0) = 0.6;  // value kept at and above `knee`
uniform float knee : hint_range(0.1, 1.0) = 0.5;  // luma where the full dimming is reached
uniform float desaturate : hint_range(0.0, 1.0) = 0.8;
// Night 7 (#8397B8) divided by its own luma: multiplying a luma by it gives a Night-ramp blue of that value.
uniform vec3 night_hue = vec3(0.881, 1.016, 1.238);

void fragment() {
	vec3 c = texture(screen_texture, SCREEN_UV).rgb;
	float luma = dot(c, vec3(0.299, 0.587, 0.114));
	vec3 night = min(night_hue * luma, vec3(1.0));
	float keep = mix(1.0, darken, smoothstep(0.0, knee, luma));
	vec3 sensed = mix(c, night, desaturate) * keep;
	COLOR = vec4(mix(c, sensed, strength), 1.0);
}
