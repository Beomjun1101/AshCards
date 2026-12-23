shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;

uniform sampler2D setts : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D facade_atlas : source_color, filter_nearest, repeat_disable;
uniform bool pavement = false;
uniform float flame;
uniform vec3 light_tint = vec3(1.0, 0.72, 0.43);
uniform float clearing;
uniform vec2 lamp_points[3];
uniform vec2 magic_lights[3];
uniform vec3 mist;
uniform vec3 sky_light = vec3(1.0);
uniform vec3 road_tint = vec3(1.0);
varying vec3 world_point;
varying vec3 outward;

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	outward = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec2 point = world_point.xz;
	float dist = length(point - CAMERA_POSITION_WORLD.xz);
	vec3 surface = COLOR.rgb;
	vec3 n = normalize(outward);
	float occlusion = 1.0;
	if (pavement || UV.x < -7.5) {
		surface = texture(setts, point * 1.65).rgb;
		surface *= vec3(0.66,0.70,0.75) * road_tint;
	} else if (UV.x >= 0.0) {
		vec4 paint = texture(facade_atlas, UV / vec2(textureSize(facade_atlas,0)));
		if (paint.a < 0.5) { discard; }
		surface = paint.rgb;
		float row = UV.y;
		occlusion = 0.63 + 0.37 * smoothstep(0.0, 6.0, abs(row - 40.0));
		occlusion *= 0.46 + 0.54 * smoothstep(0.0, 5.0, 72.0 - row);
	} else {
		// Large stone and wood faces break up along world-space pixel boundaries.
		vec3 q = floor(world_point * 47.0);
		float grain = fract(dot(q, vec3(0.371, 0.237, 0.174)));
		surface *= 0.94 + 0.10 * grain;
	}
	float ambient = 0.46 + dot(n, vec3(0.127, 0.178, 0.106));
	ambient *= occlusion;
	float glow = 0.0;
	float magic = 0.0;
	for (int i=0; i<3; i++) {
		float falloff = max(0.0, 1.0 - distance(point, lamp_points[i]) / 1.1);
		glow += falloff * falloff * 0.14;
		vec3 delta = world_point - vec3(magic_lights[i].x, 0.55, magic_lights[i].y);
		float aura = max(0.0, 1.0 - dot(delta, delta) / 2.25);
		magic += aura * aura;
	}
	float flash = flame * (1.0 - smoothstep(0.12, 3.3, length(world_point-CAMERA_POSITION_WORLD)));
	vec3 lit = surface * (ambient * vec3(0.84,0.91,1.02) * sky_light + glow*vec3(1.0,0.69,0.35) + flash*light_tint*1.03);
	lit += surface * vec3(0.90, 0.73, 0.51) * min(1.0, magic);
	if (!pavement && UV.x < -1.5) {
		if (UV.x < -7.5) {
			lit *= vec3(1.08,1.08,1.06);
		} else if (UV.x < -6.5) {
			// Keep ripples locked to river pixels. Fade small crests into mist.
			vec2 q = floor(point * vec2(19.0,36.0)) / vec2(19.0,36.0);
			float swell = sin(q.y*12.0 + sin(q.x*4.8) - TIME*1.35);
			float chop = sin(q.y*25.0 + q.x*6.0 - TIME*1.05);
			float detail = 1.0 - smoothstep(1.4,5.0,dist);
			float crest = smoothstep(1.27,1.86,swell + chop);
			lit = mix(lit,vec3(0.115,0.193,0.224),0.49);
			lit += detail * (0.017*swell + 0.012*chop + vec3(0.125,0.171,0.168)*crest);
		} else if (UV.x < -5.5) {
			lit = surface * (0.86 + 0.12 * n.y);
		} else if (UV.x < -4.5) {
			lit = vec3(0.60,0.82,0.80);
		} else if (UV.x < -2.5) {
			lit = vec3(0.044,0.049,0.062) + vec3(0.08,0.05,0.025)*flash;
		} else {
			lit = surface * vec3(0.72,0.68,0.57);
		}
	}
	// Ground-hugging dirty fog, stable as the camera moves.
	float low = 1.0 - smoothstep(0.0, 1.35, world_point.y);
	float bank = sin(point.x*1.7 + point.y*1.1)*0.035 + sin(point.y*2.6)*0.018;
	float fog_depth = dist * (0.96 + low*0.12 + bank) / (1.0 + clearing*0.62);
	float veil = smoothstep(0.24, 6.05, fog_depth);
	float fade = 1.0 - smoothstep(4.0, 8.0, dist);
	vec3 fog_color = mist * (1.0 + (-0.12*low + bank*0.42)*fade);
	ALBEDO = mix(lit, fog_color, veil);
}
