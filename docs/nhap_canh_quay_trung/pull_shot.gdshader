shader_type canvas_item;
// (2026-12-27) Cho một ảnh ô pixel của cảnh quay trúng chuyển động (pull_scene.gd). Mọi dịch chuyển làm tròn theo ô nên vẫn ra pixel.
// move_map (tools/make_pull_scene.py): đỏ = đung đưa, lục = độ sâu, lam = phát sáng.

uniform sampler2D move_map : filter_nearest;
uniform sampler2D shut_map : filter_nearest; // mắt nhắm
uniform float time = 0.0;
uniform float fade = 1.0;
uniform float shut = 0.0;
uniform float push = 0.0; // máy quay lia ngang, tính bằng ô; vật gần dịch nhiều hơn
uniform float wind = 1.0;
uniform vec4 water = vec4(0.0); // khung thác nước: x, y, rộng, cao theo ô
uniform vec3 light = vec3(0.7, 0.88, 1.0);

float noise(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 grid = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 cell = floor(UV * grid);
	vec2 move = texture(move_map, (cell + 0.5) / grid).rg;
	vec2 offset = vec2(sin(time * 1.9 + cell.y * 0.05) * 2.4, sin(time * 2.6 + cell.x * 0.06) * 3.4) * move.r * wind;
	offset.x += push * move.g;
	vec2 from = (clamp(cell - round(offset), vec2(0.0), grid - 1.0) + 0.5) / grid;
	vec3 color = texture(TEXTURE, from).rgb;
	vec4 lid = texture(shut_map, from);
	color = mix(color, lid.rgb, lid.a * shut);
	color += light * texture(move_map, from).b * 0.32 * (0.5 + 0.5 * sin(time * 3.2 + (cell.x + cell.y) * 0.05));
	// Đèn cửa sổ, lồng đèn ở xa lập lòe.
	float warm = step(0.75, color.r) * smoothstep(0.1, 0.25, color.r - color.b) * step(move.g, 0.15);
	color *= 1.0 - warm * 0.22 * noise(floor(cell / 7.0) + floor(time * 6.0));
	// Thác nước chảy.
	if (cell.x >= water.x && cell.y >= water.y && cell.x < water.x + water.z && cell.y < water.y + water.w) {
		float streak = noise(vec2(cell.x, floor((cell.y - time * 26.0) / 4.0)));
		color += light * 0.3 * step(0.68, streak) * smoothstep(0.42, 0.62, color.b);
	}
	COLOR = vec4(color, fade);
}
