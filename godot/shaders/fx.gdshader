shader_type canvas_item;
// What the infection does to the whole screen: glitches, scanlines, a pulsing dark edge, fading out.
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float glitch = 0.0;
uniform float scan = 0.0;
uniform float vignette = 0.0;
uniform float dark = 0.0;
uniform float time_s = 0.0;

float h(float x) { return fract(sin(x * 12.9898) * 43758.5453); }

void fragment() {
	vec2 uv = SCREEN_UV;
	if (glitch > 0.0) {
		float step_t = floor(time_s * 16.0);
		float band = floor(uv.y * 18.0);
		float j = h(band + step_t * 3.1);
		if (j > 0.6) uv.x += (h(band * 7.0 + step_t) - 0.5) * 0.05 * glitch;
		uv += vec2(h(step_t) - 0.5, h(step_t + 1.0) - 0.5) * 0.01 * glitch;
	}
	vec4 c = textureLod(screen_tex, uv, 0.0);
	if (glitch > 0.0) {
		c.r = textureLod(screen_tex, uv + vec2(0.008 * glitch, 0.0), 0.0).r;
		c.b = textureLod(screen_tex, uv - vec2(0.008 * glitch, 0.0), 0.0).b;
		if (h(floor(time_s * 16.0) + 9.0) > 0.5) c.rgb = mix(c.rgb, c.gbr, 0.5 * glitch);
	}
	if (scan > 0.0) {
		float line = mod(FRAGCOORD.y, 4.0) < 2.0 ? 0.0 : 1.0;
		c.rgb *= 1.0 - 0.06 * line * scan;
	}
	if (vignette > 0.0) {
		vec2 d = (SCREEN_UV - 0.5) * vec2(1.2, 1.0);
		float e = smoothstep(0.32, 0.78, length(d)) * (0.75 + 0.25 * sin(time_s * 1.57));
		c.rgb = mix(c.rgb, vec3(0.23, 0.0, 0.06), e * vignette);
	}
	c.rgb *= 1.0 - dark;
	COLOR = vec4(c.rgb, 1.0);
}
