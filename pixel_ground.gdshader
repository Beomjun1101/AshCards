shader_type canvas_item;
render_mode unshaded;

uniform sampler2D setts : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D skyline : source_color, filter_nearest, repeat_enable;
uniform sampler2D facade_atlas : source_color, filter_nearest, repeat_disable;
uniform sampler2D wall_columns : filter_nearest, repeat_disable;
uniform float wall_heights[12];
uniform vec2 origin;
uniform vec2 facing;
uniform float focal;
uniform float horizon;
uniform float angle;
uniform float flame;
uniform float eye_height;
uniform vec2 lamp_points[4];
const vec2 GRID = vec2(320.0, 180.0);
const vec3 FOG = vec3(0.502, 0.537, 0.537);
const float LEDGE = 0.96;

float lamp_shine(vec2 point) {
	float value = 0.0;
	for (int idx = 0; idx < 4; idx++) {
		float falloff = max(0.0, 1.0 - distance(point, lamp_points[idx]) / 1.85);
		value += falloff * falloff * 0.53;
	}
	return value;
}

void fragment() {
	vec2 p = floor(UV * GRID) + 0.5;
	vec2 right = vec2(-facing.y, facing.x);
	vec2 eye_ray = facing + right * (p.x - GRID.x * 0.5) / focal;
	vec4 lower = texelFetch(wall_columns, ivec2(int(p.x), 0), 0);
	vec4 upper = texelFetch(wall_columns, ivec2(int(p.x), 1), 0);
	float slope = (horizon - p.y) / focal;
	vec4 eave = texelFetch(wall_columns, ivec2(int(p.x), 2), 0);
	if (eye_height + slope * abs(eave.w) >= LEDGE) {
		upper = vec4(eave.xyz, step(0.0, eave.w));
		lower.w = upper.w;
	}
	bool upstairs = eye_height + slope * upper.x >= LEDGE;
	bool soffit = !upstairs && eye_height + slope * lower.x >= LEDGE;
	vec4 wall = upstairs ? upper : lower;
	int variant = int(wall.y) - 1;
	float z = eye_height + slope * wall.x;
	vec4 facade = vec4(0.0);
	if (soffit) {
		wall.x = (LEDGE - eye_height) / max(slope, 0.00001);
		vec2 ceiling = origin + wall.x * eye_ray;
		float beam = step(0.82, fract((wall.w > 0.5 ? ceiling.x : ceiling.y) * 4.0));
		facade = vec4(mix(vec3(0.22, 0.19, 0.17), vec3(0.125), beam), 1.0);
	} else if (variant >= 0 && z >= 0.0 && z < wall_heights[variant]) {
		float row = upstairs ? 39.0 * (wall_heights[variant] - z) / (wall_heights[variant] - LEDGE)
			: 72.0 - 33.0 * z / LEDGE;
		ivec2 texel = ivec2(variant * 48 + int(wall.z * 48.0), clamp(int(row), 0, 71));
		facade = texelFetch(facade_atlas, texel, 0);
		if (!upstairs) {
			facade.rgb *= mix(0.54, 1.0, smoothstep(0.0, 0.23, LEDGE - z));
			facade.rgb *= mix(0.64, 1.0, smoothstep(0.0, 0.14, z));
		}
	}
	if (facade.a > 0.5) {
		float range_to_eye = length(wall.x * eye_ray);
		float direct = wall.w > 0.5 ? 0.86 : 0.64;
		float warm = lamp_shine(origin + wall.x * eye_ray) + flame * max(0.0, 1.0 - range_to_eye / 4.5) * 0.37;
		vec3 shaded = facade.rgb * (vec3(direct) + vec3(1.0, 0.75, 0.43) * warm);
		COLOR = vec4(mix(shaded, FOG, smoothstep(0.55, 8.0, range_to_eye)), 1.0);
	} else
	if (p.y <= horizon) {
		vec2 sky_uv = vec2(p.x / 735.0 + angle / 6.2831853, p.y / max(horizon, 1.0));
		COLOR = vec4(mix(texture(skyline, sky_uv).rgb, FOG, smoothstep(0.0, 0.93, sky_uv.y)), 1.0);
	} else {
		float depth = eye_height * focal / (p.y - horizon);
		vec2 world = origin + depth * eye_ray;
		float footprint = max(depth / focal, depth / (p.y - horizon)) * 48.0 * 1.65;
		float detail_level = max(0.0, log2(footprint) - 0.50);
		vec3 pavement = textureLod(setts, world * 1.65, detail_level).rgb;
		pavement = mix(pavement, vec3(0.39, 0.39, 0.35), smoothstep(4.0, 17.0, depth) * 0.78);
		float shine = lamp_shine(world) + flame * max(0.0, 1.0 - distance(world, origin) / 4.4) * 0.42;
		vec3 shade = vec3(0.66) + vec3(1.0, 0.77, 0.49) * shine;
		float haze = smoothstep(0.55, 8.0, length(depth * eye_ray));
		COLOR = vec4(mix(pavement * shade, FOG, haze), 1.0);
	}
}
