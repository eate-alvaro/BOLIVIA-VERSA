
extends Control

@onready var campo_usuario: LineEdit = $CampoUsuario
@onready var boton_jugar: Button = $BotonesMenu/ButtonJugar

func _ready() -> void:
	boton_jugar.pressed.connect(_on_button_jugar_pressed)

func _on_button_jugar_pressed() -> void:
	var nombre = campo_usuario.text.strip_edges()

	if nombre.is_empty():
		print("Escribe tu nombre para continuar")
		return

	print("¡Bienvenido a BOLIVIA VERSA, ", nombre, "!")
	print("Iniciando partida...")
