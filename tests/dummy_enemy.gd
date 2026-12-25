extends Node2D
# Quái giả cho test: chết ngay khi trúng đòn.
var is_dead := false
func take_damage(_amount: float, _direction: Vector2 = Vector2.ZERO) -> void:
	is_dead = true
