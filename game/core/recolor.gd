# 그림 다시 칠하기: 색상(도) 범위마다 다른 세 단계 색(어두운·본색·밝은)으로 옮긴다. 투명도와 회색·흰색은 그대로.
# 그림은 그래픽 장치로 한 번에 칠한다(작은 화면을 잠깐 만들어 셰이더로 그린 뒤 그림으로 되받는다). 한 번에 몇 장씩 나눠 해서 멈칫하지 않는다.
# 규칙 한 줄: [색상 시작, 끝(도, 끝이 작으면 0도를 지나 이어진다), 어두운 색, 본색, 밝은 색]
extends RefCounted

const MAX := 6           # 규칙 수 상한 (셰이더 배열 크기)
const PER_FRAME := 4     # 한 화면 갱신에 다시 칠하는 그림 수
const STOPS := [0.0, 0.22, 0.5, 0.8, 1.0]   # 밝기 자리: 검정, 어두운 색, 본색, 밝은 색, 흰색

const SHADER := "shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform int n = 0;
uniform vec2 hue[6];
uniform vec3 c0[6];
uniform vec3 c1[6];
uniform vec3 c2[6];
void fragment() {
	vec4 t = texture(TEXTURE, UV);
	vec3 r = t.rgb;
	float mx = max(r.r, max(r.g, r.b)), mn = min(r.r, min(r.g, r.b)), d = mx - mn;
	if (d > 0.0) {
		float h = mx == r.r ? mod((r.g - r.b) / d, 6.0) : (mx == r.g ? (r.b - r.r) / d + 2.0 : (r.r - r.g) / d + 4.0);
		h *= 60.0;
		float s = d / mx, v = mx * (1.0 - s * 0.5), w = clamp((s - 0.04) / 0.12, 0.0, 1.0);
		for (int i = 0; i < n; i++) {
			bool in_range = hue[i].x <= hue[i].y ? (h >= hue[i].x && h < hue[i].y) : (h >= hue[i].x || h < hue[i].y);
			if (in_range) {
				vec3 q = v < 0.22 ? c0[i] * (v / 0.22) : v < 0.5 ? mix(c0[i], c1[i], (v - 0.22) / 0.28) : v < 0.8 ? mix(c1[i], c2[i], (v - 0.5) / 0.3) : mix(c2[i], vec3(1.0), (v - 0.8) / 0.2);
				r = mix(r, q, w);
				break;
			}
		}
	}
	COLOR = vec4(r, t.a);
}
"
static var _shader: Shader

## 코드로 쓰는 색 하나를 같은 규칙으로 옮긴다
static func color(c: Color, maps: Array) -> Color:
	var mx: float = maxf(c.r, maxf(c.g, c.b))
	var d: float = mx - minf(c.r, minf(c.g, c.b))
	if d <= 0.0: return c
	# 1 을 넘는 색(빛 층에 더해 그리는 것)은 밝기를 따로 곱해 돌려준다
	var k: float = maxf(1.0, mx)
	var h: float = c.h * 360.0 if k == 1.0 else Color(c.r / k, c.g / k, c.b / k).h * 360.0
	var s: float = d / mx
	var v: float = mx / k * (1.0 - s * 0.5)
	for m in maps:
		if (h >= m[0] and h < m[1]) if m[0] <= m[1] else (h >= m[0] or h < m[1]):
			var P := [Color.BLACK, Color(m[2]), Color(m[3]), Color(m[4]), Color.WHITE]
			var q := Color.WHITE
			for i in 4:
				if v <= STOPS[i + 1]:
					q = P[i].lerp(P[i + 1], (v - STOPS[i]) / (STOPS[i + 1] - STOPS[i]))
					break
			var o: Color = c.lerp(q * k, clampf((s - 0.04) / 0.12, 0.0, 1.0))
			o.a = c.a
			return o
	return c

## jobs: [[담긴 사전, 그림 칸 이름, 규칙], ...]. 다 칠한 것부터 그 칸의 그림을 바꿔 끼운다
static func start(host: Node, jobs: Array) -> void:
	if DisplayServer.get_name() == "headless" or jobs.is_empty(): return
	_run(host, jobs)

static func _run(host: Node, jobs: Array) -> void:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	for i in range(0, jobs.size(), PER_FRAME):
		var part: Array = []
		for j in jobs.slice(i, i + PER_FRAME):
			var tex: Texture2D = j[0][j[1]]
			var vp := SubViewport.new()
			vp.size = Vector2i(tex.get_size())
			vp.transparent_bg = true
			vp.disable_3d = true
			vp.render_target_update_mode = SubViewport.UPDATE_ONCE
			var r := TextureRect.new()
			r.texture = tex
			r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			var mat := ShaderMaterial.new()
			mat.shader = _shader
			var hue := PackedVector2Array()
			var cs := [PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]
			for q in MAX:
				var m: Array = j[2][q] if q < j[2].size() else [0, 0, "000000", "000000", "000000"]
				hue.append(Vector2(m[0], m[1]))
				for z in 3:
					var col := Color(m[2 + z])
					cs[z].append(Vector3(col.r, col.g, col.b))
			mat.set_shader_parameter("n", mini(MAX, j[2].size()))
			mat.set_shader_parameter("hue", hue)
			for z in 3: mat.set_shader_parameter("c%d" % z, cs[z])
			r.material = mat
			vp.add_child(r)
			host.add_child(vp)
			part.append([vp, j])
		await RenderingServer.frame_post_draw
		if not is_instance_valid(host): return
		for q in part:
			var im: Image = q[0].get_texture().get_image()
			if im != null and not im.is_empty(): q[1][0][q[1][1]] = ImageTexture.create_from_image(im)
			q[0].queue_free()
