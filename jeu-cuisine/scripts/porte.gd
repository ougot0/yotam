extends Node3D
## Porte battante double : s'ouvre toute seule quand le joueur approche.

@export var angle_max := 95.0
@export var distance := 1.6

var _ouverture := 0.0   # -1 à 1 (le signe dit de quel côté elle s'ouvre)
@onready var _g: Node3D = $BattantGauche
@onready var _d: Node3D = $BattantDroit


func _process(delta: float) -> void:
	var j := get_tree().get_first_node_in_group("joueur") as Node3D
	var cible := 0.0
	if j:
		var local := to_local(j.global_position)
		if Vector2(local.x, local.z).length() < distance:
			cible = 1.0 if local.z < 0 else -1.0   # s'ouvre en s'éloignant du joueur
	_ouverture = move_toward(_ouverture, cible, delta * 2.5)
	var a := deg_to_rad(angle_max) * _ouverture
	_g.rotation.y = a
	_d.rotation.y = -a
