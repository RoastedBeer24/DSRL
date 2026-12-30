# 게임 화면의 보조 층. screen 이 그릴 때 모아 둔 것을 그린다 (main.gd 의 그리기 층 설명 참고).
#   under: 바탕색과 ui.under 의 Callable(전장 배경)
#   glow:  ui.glow 의 빛 번짐 (이 노드는 더하기 합성 재질을 쓴다)
#   glow_mine: ui.glow_mine (흐리게 그리는 내 공격의 빛 번짐), mine: app.draw_mine 이 내 공격을 그린다
#   post:  ui.post 의 Callable (잿빛 화면 위, 시간 정지 중 색이 남는 것)
extends Node2D
const C = preload("res://game/core/cfg.gd")
var app
var kind := ""

func _draw() -> void:
	if app == null: return
	if kind == "post":
		for f in app.ui.post: f.call(self)
		return
	if kind == "under":
		draw_rect(Rect2(0, 0, 270, 480), C.COL_BG)
		for f in app.ui.under: f.call(self)
		return
	if kind == "mine":
		app.draw_mine(self)
		return
	for h in app.ui.glow if kind == "glow" else app.ui.glow_mine:
		if h is Callable:
			h.call(self)
			continue
		draw_set_transform_matrix(h[3])
		draw_texture_rect_region(h[0], h[2], h[1], h[4])
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
