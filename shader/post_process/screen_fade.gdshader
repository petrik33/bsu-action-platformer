shader_type canvas_item;
render_mode unshaded;

// -----------------------------------------------------------------------------
// Screen fade
//
// Blends the whole frame toward a flat colour. `strength` is the amount of that
// colour on screen: 0 leaves the image untouched, 1 covers it completely. Fade
// out to 1, swap the level, fade back to 0 to get a transition.
//
// It reads the screen texture like every other post-process effect so it can be
// stacked with them: the fade covers whatever the previous layers produced,
// including their glow, CRT lines and vignettes.
// -----------------------------------------------------------------------------

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;

uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform vec4 fade_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);

void fragment() {
	vec3 original = texture(screen_texture, SCREEN_UV).rgb;
	COLOR = vec4(mix(original, fade_color.rgb, strength), 1.0);
}
