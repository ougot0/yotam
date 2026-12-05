extends CharacterBody3D
## Le personnage du joueur, vu à la première personne.
## Déplacement : ZQSD (clavier AZERTY) ou WASD (QWERTY), ou les flèches.
## Regarder : souris. Utiliser : E ou clic gauche. Courir : Maj. Sauter : Espace.

@export var vitesse_marche := 3.5
@export var vitesse_course := 6.0
@export var force_saut := 4.0
@export var sensibilite_souris := 0.0025  # radians par pixel
@export var portee := 2.4                 # distance pour utiliser un objet

@onready var tete: Node3D = $Tete
@onready var camera: Camera3D = $Tete/Camera3D

var gravite: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var tenu: Item = null          # ce que le joueur a dans les mains
var _rayon: RayCast3D
var _mains: Node3D
var _cible: Node = null        # ce que le joueur vise


func _ready() -> void:
	add_to_group("joueur")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_rayon = RayCast3D.new()
	_rayon.target_position = Vector3(0, 0, -portee)
	_rayon.collision_mask = 1 | 2    # postes de cuisine + clients
	_rayon.add_exception(self)
	camera.add_child(_rayon)
	_mains = Node3D.new()
	_mains.position = Vector3(0.3, -0.36, -0.75)
	_mains.scale = Vector3.ONE * 0.8
	camera.add_child(_mains)


func _unhandled_input(event: InputEvent) -> void:
	# Tourner la tête avec la souris.
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * sensibilite_souris)
		tete.rotate_x(-event.relative.y * sensibilite_souris)
		tete.rotation.x = clamp(tete.rotation.x, deg_to_rad(-85), deg_to_rad(85))

	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		elif event.physical_keycode == KEY_E:
			_utiliser()

	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			_utiliser()
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _utiliser() -> void:
	if _cible and _cible.has_method("interagir"):
		_cible.interagir(self)


## Mettre un objet dans les mains.
func prendre(it: Item) -> void:
	tenu = it
	if it.get_parent():
		it.get_parent().remove_child(it)
	_mains.add_child(it)
	it.position = Vector3.ZERO
	it.rotation = Vector3.ZERO
	it.scale = Vector3.ONE


## Enlever l'objet des mains (et le renvoyer).
func lacher() -> Item:
	var it := tenu
	tenu = null
	if it:
		_mains.remove_child(it)
	return it


func _process(_delta: float) -> void:
	# Qu'est-ce que je vise ?
	_cible = null
	if _rayon.is_colliding():
		var c := _rayon.get_collider()
		if c and c.has_method("aide"):
			_cible = c
	var jeu := get_tree().get_first_node_in_group("jeu")
	if jeu:
		jeu.afficher_aide(_cible.aide(self) if _cible else "", tenu.nom() if tenu else "")


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravite * delta

	if Input.is_physical_key_pressed(KEY_SPACE) and is_on_floor():
		velocity.y = force_saut

	# "physical" = position de la touche sur le clavier,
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
	var direction := (transform.basis * Vector3(dir_entree.x, 0, dir_entree.y)).normalized()

	if direction != Vector3.ZERO:
		velocity.x = direction.x * vitesse
		velocity.z = direction.z * vitesse
	else:
		velocity.x = move_toward(velocity.x, 0, vitesse)
		velocity.z = move_toward(velocity.z, 0, vitesse)

	move_and_slide()
