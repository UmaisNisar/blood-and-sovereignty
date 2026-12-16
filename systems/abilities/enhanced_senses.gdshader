// Enhanced Senses, world layer (M7 plan D6; Art Bible §8.3 "as built and measured in M3"). Ported unchanged
// from the approved M3 test (tests/art_scene/senses.gdshader): same uniforms, defaults and maths.
// A per-pixel colour transform of what is already on screen: no blur, no bloom, no neighbour reads.
// Each pixel moves toward the Night ramp hue (desaturate) and is dimmed by a tone curve: shadows keep
// their value, mid-tones and highlights (lit floors, lamps, pale stone) are pulled down to `darken`.
// A flat multiply would shrink the dark-outline-against-dark-floor contrast that keeps characters
// readable (Art Bible §4.3); the curve dims the world without crushing that separation.
// The curve stays monotonic for darken >= 0.5, so value order never flips.
// Drawn on a CanvasLayer below the UI (layer 10), so it reads and changes the world only.
shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_nearest;
uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform float darken : hint_range(0.5, 1.0) = 0.6;  // value kept at and above `knee`
uniform float knee : hint_range(0.1, 1.0) = 0.5;  // luma where the full dimming is reached
uniform float desaturate : hint_range(0.0, 1.0) = 0.8;
// Night 7 (#8397B8) divided by its own luma: multiplying a luma by it gives a Night-ramp blue of that value.
uniform vec3 night_hue = vec3(0.881, 1.016, 1.238);
// M14 G4, the activation ripple (SensesPulse): while it runs the look reaches only `reveal_radius` game px from
// `reveal_centre` (screen px), measured on the ground plane (y divided by `reveal_flatten`). A hard edge, so no
// in-between band. Negative: no ripple, the whole screen. Beyond the ripple the look fades in at `reveal_outer`
// (0 to 1 over the ripple's second half), so the rest of the view never pops in when the ring ends.
uniform vec2 reveal_centre = vec2(0.0);
uniform float reveal_radius = -1.0;
uniform float reveal_flatten = 0.55;
uniform float reveal_outer = 0.0;

void fragment() {
	vec3 c = texture(screen_texture, SCREEN_UV).rgb;
	float luma = dot(c, vec3(0.299, 0.587, 0.114));
	vec3 night = min(night_hue * luma, vec3(1.0));
	float keep = mix(1.0, darken, smoothstep(0.0, knee, luma));
	vec3 sensed = mix(c, night, desaturate) * keep;
	vec2 d = SCREEN_UV / SCREEN_PIXEL_SIZE - reveal_centre;
	float gate = reveal_radius < 0.0 ? 1.0 : max(step(length(vec2(d.x, d.y / reveal_flatten)), reveal_radius), reveal_outer);
	COLOR = vec4(mix(c, sensed, strength * gate), 1.0);
}
