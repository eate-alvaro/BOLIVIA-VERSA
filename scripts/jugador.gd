
extends CharacterBody3D

# ==========================================
# CONFIGURACIÓN DEL JUGADOR
# ==========================================

const SPEED: float = 5.0
const JUMP_VELOCITY: float = 4.5

@export var sensibilidad_mouse: float = 0.002
@export var distancia_disparo: float = 50.0
@export var velocidad_proyectil: float = 35.0
@export var altura_salida_disparo: float = 1.0
@export var avance_salida_disparo: float = 0.5

@onready var camara: Camera3D = $Camera3D

var rotacion_vertical: float = 0.0
var disparando: bool = false


# ==========================================
# INICIO DEL JUGADOR
# ==========================================

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


# ==========================================
# MOVIMIENTO WASD Y SALTO
# ==========================================

func _physics_process(delta: float) -> void:

	# GRAVEDAD
	if not is_on_floor():
		velocity += get_gravity() * delta

	# SALTO CON ESPACIO
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	# MOVIMIENTO WASD
	var input_dir := Input.get_vector(
		"ui_left",
		"ui_right",
		"ui_up",
		"ui_down"
	)

	# DIRECCIÓN SEGÚN LA ORIENTACIÓN DEL JUGADOR
	var direction := (
		transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)
	).normalized()

	if direction:
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0.0, SPEED)
		velocity.z = move_toward(velocity.z, 0.0, SPEED)

	move_and_slide()


# ==========================================
# CONTROLES DEL MOUSE Y TECLADO
# ==========================================

func _unhandled_input(event: InputEvent) -> void:

	# GIRAR LA CÁMARA CON EL MOUSE
	if event is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:

			rotate_y(-event.relative.x * sensibilidad_mouse)

			rotacion_vertical -= event.relative.y * sensibilidad_mouse

			rotacion_vertical = clamp(
				rotacion_vertical,
				deg_to_rad(-80.0),
				deg_to_rad(80.0)
			)

			camara.rotation.x = rotacion_vertical

	# DISPARAR CON CLIC IZQUIERDO
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
				disparar()

	# LIBERAR O CAPTURAR EL MOUSE
	if event is InputEventKey and event.pressed:

		if event.keycode == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

		elif event.keycode == KEY_ENTER:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


# ==========================================
# SISTEMA DE DISPARO PAINTBALL
# ==========================================

func disparar() -> void:

	if disparando:
		return

	disparando = true

	# LA CÁMARA DEFINE LA DIRECCIÓN DEL DISPARO
	var origen_mira: Vector3 = camara.global_position

	var direccion_disparo: Vector3 = (
		-camara.global_transform.basis.z
	).normalized()

	var destino: Vector3 = (
		origen_mira + direccion_disparo * distancia_disparo
	)

	# CONSULTA FÍSICA PARA DETECTAR IMPACTOS
	var consulta := PhysicsRayQueryParameters3D.create(
		origen_mira,
		destino
	)

	# EXCLUIR AL PROPIO JUGADOR
	consulta.exclude = [get_rid()]

	# REALIZAR DETECCIÓN
	var resultado := get_world_3d().direct_space_state.intersect_ray(
		consulta
	)

	var punto_final: Vector3 = destino
	var normal_impacto: Vector3 = Vector3.UP
	var hubo_impacto: bool = false

	if not resultado.is_empty():

		punto_final = resultado["position"]
		normal_impacto = resultado["normal"]
		hubo_impacto = true

		print("¡IMPACTO! Objeto: ", resultado["collider"].name)
		print("Posición: ", punto_final)

	else:
		print("Disparo realizado: sin impacto")

	# ORIGEN DEL PROYECTIL: FRENTE DEL JUGADOR
	var origen_proyectil: Vector3 = (
		global_position
		+ Vector3.UP * altura_salida_disparo
		- global_transform.basis.z * avance_salida_disparo
	)

	# CREAR PROYECTIL
	var proyectil := MeshInstance3D.new()
	proyectil.name = "ProyectilPaintball"

	var esfera := SphereMesh.new()
	esfera.radius = 0.07
	esfera.height = 0.14

	proyectil.mesh = esfera

	# MATERIAL LUMINOSO
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.0, 0.9, 1.0)
	material.emission_enabled = true
	material.emission = Color(0.0, 0.8, 1.0)
	material.emission_energy_multiplier = 2.0

	proyectil.material_override = material

	# AGREGAR PROYECTIL A LA ESCENA
	get_tree().current_scene.add_child(proyectil)
	proyectil.global_position = origen_proyectil

	# CALCULAR DURACIÓN SEGÚN DISTANCIA
	var distancia: float = origen_proyectil.distance_to(punto_final)

	var duracion: float = max(
		distancia / velocidad_proyectil,
		0.03
	)

	# ANIMAR PROYECTIL
	var tween := create_tween()

	tween.tween_property(
		proyectil,
		"global_position",
		punto_final,
		duracion
	)

	await tween.finished

	if is_instance_valid(proyectil):
		proyectil.queue_free()

	# CREAR SALPICADURA SI EXISTE IMPACTO
	if hubo_impacto:
		crear_salpique(punto_final, normal_impacto)

	disparando = false


# ==========================================
# EFECTO VISUAL DE PINTURA
# ==========================================

func crear_salpique(
	posicion: Vector3,
	normal: Vector3
) -> void:

	var particulas := GPUParticles3D.new()
	particulas.name = "SalpicaduraPaintball"

	# CONFIGURACIÓN DE PARTÍCULAS
	particulas.amount = 24
	particulas.lifetime = 0.45
	particulas.one_shot = true
	particulas.explosiveness = 1.0

	# MATERIAL DE PARTÍCULAS
	var proceso := ParticleProcessMaterial.new()

	proceso.direction = normal.normalized()
	proceso.spread = 75.0
	proceso.initial_velocity_min = 1.5
	proceso.initial_velocity_max = 4.0
	proceso.gravity = Vector3(0.0, -3.0, 0.0)
	proceso.scale_min = 0.04
	proceso.scale_max = 0.09
	proceso.color = Color(0.0, 0.85, 1.0)

	particulas.process_material = proceso

	# FORMA DE LAS PARTÍCULAS
	var esfera := SphereMesh.new()
	esfera.radius = 0.045
	esfera.height = 0.09

	# MATERIAL LUMINOSO
	var material := StandardMaterial3D.new()

	material.albedo_color = Color(0.0, 0.85, 1.0)
	material.emission_enabled = true
	material.emission = Color(0.0, 0.8, 1.0)
	material.emission_energy_multiplier = 2.0

	esfera.material = material
	particulas.draw_pass_1 = esfera

	# AGREGAR A LA ESCENA
	get_tree().current_scene.add_child(particulas)

	particulas.global_position = posicion + normal.normalized() * 0.04
	particulas.emitting = true

	# ELIMINAR PARTÍCULAS DESPUÉS DE 1 SEGUNDO
	await get_tree().create_timer(1.0).timeout

	if is_instance_valid(particulas):
		particulas.queue_free()
