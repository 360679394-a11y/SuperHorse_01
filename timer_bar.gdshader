shader_type canvas_item;

uniform float progress : hint_range(0.0, 1.0) = 1.0;
uniform float opaque_start : hint_range(0.0, 1.0) = 0.0;
uniform float opaque_end : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec4 col = texture(TEXTURE, UV);
	
	float cutoff = opaque_start + progress * (opaque_end - opaque_start);
	
	if (col.a > 0.01 && UV.x > cutoff) {
		col.a = 0.0;
	}
	
	COLOR = col;
}