# 게임 화면(270×480). 그리는 일은 main.draw_game 이 장면들에 시킨다.
extends Node2D
var app
func _draw() -> void:
	if app: app.draw_game(self)
