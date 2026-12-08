shader_type canvas_item;
// Ivy's portrait: soft edges where the drawing's crop ends, and what horror does to her.
uniform float gray = 0.0;      // dead
uniform float red = 0.0;       // the red treatment
uniform float wet = 0.0;       // teary: a faint blue wash
uniform float fade_edges = 0.0;
uniform float glitch = 0.0;
uniform float time_s = 0.0;

void fragment() {
	vec2 uv = UV;
	if (glitch > 0.0) {
		float band = floor(uv.y * 24.0 + floor(time_s * 9.0) * 7.0);
		float j = fract(sin(band * 12.9898) * 43758.5453);
		if (j > 0.7) uv.x += (j - 0.85) * 0.06 * glitch;
	}
	vec4 c = texture(TEXTURE, uv);
	if (glitch > 0.0) {
		c.r = texture(TEXTURE, uv + vec2(0.006 * glitch, 0.0)).r;
		c.b = texture(TEXTURE, uv - vec2(0.006 * glitch, 0.0)).b;
	}
	float l = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	c.rgb = mix(c.rgb, vec3(l) * 0.72, gray);
	vec3 r = vec3(min(1.0, l * 1.9), l * 0.25, l * 0.3) * 1.1;
	c.rgb = mix(c.rgb, r, red);
	c.rgb = mix(c.rgb, c.rgb * vec3(0.92, 0.96, 1.08), wet);
	if (fade_edges > 0.0) {
		float a = smoothstep(0.0, 0.09, uv.x) * smoothstep(1.0, 0.91, uv.x) * smoothstep(1.0, 0.8, uv.y);
		c.a *= mix(1.0, a, fade_edges);
	}
	COLOR = c * COLOR;
}
