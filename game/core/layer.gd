# 게임 화면의 보조 층. screen 이 그릴 때 모아 둔 것을 그린다 (main.gd 의 그리기 층 설명 참고).
#   under: 바탕색과 ui.under 의 Callable(전장 배경)
#   glow:  ui.glow 의 빛 번짐 (이 노드는 더하기 합성 재질을 쓴다)
extends Node2D
const C = preload("res://game/core/cfg.gd")
var app
var kind := ""

func _draw() -> void:
	if app == null: return
	if kind == "under":
		draw_rect(Rect2(0, 0, 270, 480), C.COL_BG)
		for f in app.ui.under: f.call(self)
		return
	for h in app.ui.glow:
		if h is Callable:
			h.call(self)
			continue
		draw_set_transform_matrix(h[3])
		draw_texture_rect_region(h[0], h[2], h[1], h[4])
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
