shader_type canvas_item;
uniform vec2 frames = vec2(1.0);
uniform float pulse_hz = 1.65;

void fragment() {
	if (COLOR.a < 0.01) {
		vec2 cell = floor(UV * frames);
		float edge = 0.0;
		float halo = 0.0;
		for (int i=0; i<8; i++) {
			float a = float(i)*0.785398;
			vec2 n = vec2(cos(a),sin(a));
			vec2 inner = UV + round(n) * TEXTURE_PIXEL_SIZE;
			vec2 outer = UV + round(n*2.4) * TEXTURE_PIXEL_SIZE;
			if (all(equal(floor(inner*frames),cell))) edge=max(edge,texture(TEXTURE,inner).a);
			if (all(equal(floor(outer*frames),cell))) halo=max(halo,texture(TEXTURE,outer).a);
		}
		float pulse = 0.5 + 0.5*sin(TIME * 6.283185 * pulse_hz);
		COLOR = vec4(1.0, 0.025 + 0.21*pulse*edge, 0.055, max(edge,halo*(0.32+0.42*pulse)));
	}
}
