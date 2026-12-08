extends Control

func _on_boton_jugar_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/login.tscn")
