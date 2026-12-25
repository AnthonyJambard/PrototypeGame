shader_type spatial;
// Draws a 1 m grid in world space, so that distances are easy to read.

uniform vec3 base_color : source_color = vec3(0.5);
uniform vec3 line_color : source_color = vec3(0.9);
uniform float line_width : hint_range(0.0, 0.2) = 0.03;

varying vec3 world_position;
varying vec3 world_normal;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

float grid(vec2 coordinate) {
	vec2 width = fwidth(coordinate);
	vec2 distance_to_line = abs(fract(coordinate - 0.5) - 0.5);
	vec2 line = 1.0 - smoothstep(vec2(line_width) - width, vec2(line_width) + width, distance_to_line);
	// Fade the lines before they become smaller than one pixel.
	line *= 1.0 - smoothstep(0.2, 0.6, width);
	return max(line.x, line.y);
}

void fragment() {
	vec3 axis = abs(world_normal);
	vec2 coordinate = world_position.xz;
	if (axis.x > axis.y && axis.x > axis.z) {
		coordinate = world_position.zy;
	} else if (axis.z > axis.y) {
		coordinate = world_position.xy;
	}
	ALBEDO = mix(base_color, line_color, grid(coordinate) * 0.5);
	ROUGHNESS = 0.9;
}
