shader_type spatial;
render_mode cull_front, unshaded;

uniform float thickness = 0.02;
uniform float depth_offset = 0.05;
uniform vec4 outline_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);

void vertex() {
	vec3 extruded = VERTEX + NORMAL * thickness;
	vec4 view_pos = MODELVIEW_MATRIX * vec4(extruded, 1.0);
	view_pos.z += depth_offset;
	POSITION = PROJECTION_MATRIX * view_pos;
}

void fragment() {
	ALBEDO = outline_color.rgb;
}
