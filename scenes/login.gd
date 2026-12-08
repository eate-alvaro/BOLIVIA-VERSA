
extends Control

const FIREBASE_API_KEY = "AIzaSyBtAie7zOEOOlpZEaAg7uZthdqr1mtWlNY"
const FIREBASE_URL = "https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key="

@onready var campo_usuario: LineEdit = $PanelLogin/FormularioLogin/CampoUsuario
@onready var campo_contrasena: LineEdit = $PanelLogin/FormularioLogin/CampoContrasena
@onready var solicitud: HTTPRequest = $SolicitudFirebase

func _ready() -> void:
	solicitud.request_completed.connect(_on_firebase_response)


func _on_boton_entrar_pressed() -> void:
	var correo = campo_usuario.text.strip_edges()
	var contrasena = campo_contrasena.text

	if correo.is_empty() or contrasena.is_empty():
		print("Completa todos los campos")
		return

	if FIREBASE_API_KEY == "COLOCA_AQUI_TU_API_KEY":
		print("Primero configura tu API Key de Firebase")
		return

	var datos = {
		"email": correo,
		"password": contrasena,
		"returnSecureToken": true
	}

	var encabezados = PackedStringArray([
		"Content-Type: application/json"
	])

	var cuerpo = JSON.stringify(datos)

	var resultado = solicitud.request(
		FIREBASE_URL + FIREBASE_API_KEY,
		encabezados,
		HTTPClient.METHOD_POST,
		cuerpo
	)

	if resultado != OK:
		print("No se pudo iniciar la solicitud: ", resultado)


func _on_firebase_response(
	resultado: int,
	codigo: int,
	_encabezados: PackedStringArray,
	cuerpo: PackedByteArray
) -> void:

	if resultado != HTTPRequest.RESULT_SUCCESS:
		print("Error de conexión con Firebase")
		return

	var respuesta = JSON.parse_string(cuerpo.get_string_from_utf8())

	if codigo == 200:
		print("¡INICIO DE SESIÓN CORRECTO!")
		print("Bienvenido: ", respuesta.get("email", "Jugador"))
		print("UID: ", respuesta.get("localId", ""))
		get_tree().change_scene_to_file("res://scenes/campo_paintball.tscn")

		# Aquí conectaremos la escena principal del juego.

	else:
		var mensaje = "Error al iniciar sesión"

		if respuesta is Dictionary:
			var error_info = respuesta.get("error", {})
			if error_info is Dictionary:
				mensaje = error_info.get("message", mensaje)

		print("Firebase: ", mensaje)
