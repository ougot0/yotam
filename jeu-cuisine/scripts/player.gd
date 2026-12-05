extends CharacterBody3D
## Le personnage du joueur, vu à la première personne.
## Déplacement : ZQSD (clavier AZERTY) ou WASD (QWERTY), ou les flèches.
## Regarder : souris. Sauter : Espace. Courir : Maj.

@export var vitesse_marche := 4.0
@export var vitesse_course := 7.0
@export var force_saut := 4.5
@export var sensibilite_souris := 0.0025  # radians par pixel

@onready var tete: Node3D = $Tete

var gravite: float = ProjectSettings.get_setting("physics/3d/default_gravity")


func _ready() -> void:
	# Cache le curseur et le bloque au centre de l'écran.
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	# Tourner la tête avec la souris.
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * sensibilite_souris)
		tete.rotate_x(-event.relative.y * sensibilite_souris)
		tete.rotation.x = clamp(tete.rotation.x, deg_to_rad(-85), deg_to_rad(85))

	# Échap libère la souris, un clic la reprend.
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _physics_process(delta: float) -> void:
	# Gravité.
	if not is_on_floor():
		velocity.y -= gravite * delta

	# Saut.
	if Input.is_physical_key_pressed(KEY_SPACE) and is_on_floor():
		velocity.y = force_saut

	# Lecture des touches. "physical" = position de la touche sur le clavier,
	# donc Z/Q/S/D en AZERTY et W/A/S/D en QWERTY marchent tous les deux.
	var dir_entree := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		dir_entree.y -= 1
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		dir_entree.y += 1
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		dir_entree.x -= 1
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		dir_entree.x += 1
	dir_entree = dir_entree.normalized()

	var vitesse := vitesse_course if Input.is_physical_key_pressed(KEY_SHIFT) else vitesse_marche
	# On oriente le déplacement selon la direction où regarde le joueur.
	var direction := (transform.basis * Vector3(dir_entree.x, 0, dir_entree.y)).normalized()

	if direction != Vector3.ZERO:
		velocity.x = direction.x * vitesse
		velocity.z = direction.z * vitesse
	else:
		velocity.x = move_toward(velocity.x, 0, vitesse)
		velocity.z = move_toward(velocity.z, 0, vitesse)

	move_and_slide()
