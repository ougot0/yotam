class_name Client
extends StaticBody3D
## Un client : il entre, s'assoit, commande un plat, attend, mange, paie et s'en va.

enum Etat { ARRIVE, ATTEND, MANGE, PART }

const VITESSE := 1.6

var etat := Etat.ARRIVE
var commande := ""          # nom du plat commandé
var patience_max := 75.0    # secondes avant de partir fâché
var patience := 75.0
var siege: Marker3D         # la chaise où il va s'asseoir
var chemin: Array[Vector3] = []
var _temps_repas := 0.0
var _assiette: Item
var _corps: Node3D
var _jambes: Array[Node3D] = []
var _bulle: Label3D
var _t := 0.0


func _ready() -> void:
	collision_layer = 2   # le joueur passe à travers, mais peut le viser
	collision_mask = 0
	var forme := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.3
	capsule.height = 1.7
	forme.shape = capsule
	forme.position.y = 0.85
	add_child(forme)
	_construire_bonhomme()
	_bulle = Label3D.new()
	_bulle.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bulle.font_size = 44
	_bulle.outline_size = 12
	_bulle.pixel_size = 0.004
	_bulle.position.y = 2.05
	add_child(_bulle)


func _materiau(c: Color, rugosite := 0.8) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rugosite
	return m


func _piece(mesh: Mesh, mat: Material, pos: Vector3, parent: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


## Un petit personnage fait de formes simples, avec des couleurs au hasard.
func _construire_bonhomme() -> void:
	var peaux := [Color(0.96, 0.8, 0.66), Color(0.84, 0.64, 0.48), Color(0.6, 0.42, 0.3), Color(0.4, 0.27, 0.2)]
	var habits := [Color(0.85, 0.2, 0.2), Color(0.2, 0.45, 0.85), Color(0.25, 0.65, 0.35), Color(0.95, 0.7, 0.15), Color(0.6, 0.3, 0.7), Color(0.95, 0.5, 0.6)]
	var cheveux := [Color(0.1, 0.07, 0.05), Color(0.45, 0.28, 0.12), Color(0.85, 0.7, 0.35), Color(0.6, 0.6, 0.6), Color(0.7, 0.25, 0.1)]
	var peau := _materiau(peaux.pick_random())
	var habit := _materiau(habits.pick_random())
	var pantalon := _materiau(Color(0.15, 0.17, 0.25))
	var cheveu := _materiau(cheveux.pick_random())
	var noir := _materiau(Color(0.05, 0.05, 0.05), 0.3)

	_corps = Node3D.new()
	add_child(_corps)
	# Jambes (chacune tourne autour de la hanche)
	for cote in [-1, 1]:
		var hanche := Node3D.new()
		hanche.position = Vector3(0.1 * cote, 0.8, 0)
		_corps.add_child(hanche)
		var jambe := CapsuleMesh.new()
		jambe.radius = 0.08
		jambe.height = 0.8
		_piece(jambe, pantalon, Vector3(0, -0.4, 0), hanche)
		_jambes.append(hanche)
	# Torse
	var torse := CapsuleMesh.new()
	torse.radius = 0.22
	torse.height = 0.75
	_piece(torse, habit, Vector3(0, 1.15, 0), _corps)
	# Bras
	for cote in [-1, 1]:
		var bras := CapsuleMesh.new()
		bras.radius = 0.065
		bras.height = 0.6
		var b := _piece(bras, habit, Vector3(0.28 * cote, 1.12, 0), _corps)
		b.rotation.z = 0.12 * cote
	# Tête, cheveux, yeux
	var tete := SphereMesh.new()
	tete.radius = 0.16
	tete.height = 0.32
	_piece(tete, peau, Vector3(0, 1.68, 0), _corps)
	var coupe := SphereMesh.new()
	coupe.radius = 0.17
	coupe.height = 0.22
	coupe.is_hemisphere = true
	_piece(coupe, cheveu, Vector3(0, 1.72, 0.01), _corps)
	for cote in [-1, 1]:
		var oeil := SphereMesh.new()
		oeil.radius = 0.025
		oeil.height = 0.05
		_piece(oeil, noir, Vector3(0.06 * cote, 1.7, -0.145), _corps)


func _jeu() -> Node:
	return get_tree().get_first_node_in_group("jeu")


func _process(delta: float) -> void:
	_t += delta
	match etat:
		Etat.ARRIVE, Etat.PART:
			_marcher(delta)
		Etat.ATTEND:
			patience -= delta
			var reste := int(ceil(patience))
			_bulle.text = "%s\n%d s" % [commande, reste]
			var ratio := patience / patience_max
			_bulle.modulate = Color(1, 1, 1) if ratio > 0.5 else (Color(1, 0.8, 0.3) if ratio > 0.25 else Color(1, 0.35, 0.3))
			if patience <= 0:
				_bulle.text = "Trop long !"
				_jeu().client_parti_fache(self)
				_partir()
		Etat.MANGE:
			_temps_repas += delta
			_bulle.text = "Miam !"
			_bulle.modulate = Color(0.6, 1, 0.6)
			if _temps_repas > 6.0:
				if _assiette:
					_assiette.queue_free()
				_bulle.text = "Merci !"
				_partir()


func _marcher(delta: float) -> void:
	if chemin.is_empty():
		if etat == Etat.ARRIVE:
			_s_asseoir()
		else:
			queue_free()
		return
	var cible := chemin[0]
	var vers := cible - global_position
	vers.y = 0
	if vers.length() < 0.05:
		chemin.pop_front()
		return
	var pas := minf(VITESSE * delta, vers.length())
	global_position += vers.normalized() * pas
	# Regarder dans la direction de la marche (le visage est vers -Z).
	var angle := atan2(-vers.x, -vers.z)
	rotation.y = lerp_angle(rotation.y, angle, 10 * delta)
	# Balancement des jambes
	var s := sin(_t * 9.0) * 0.5
	_jambes[0].rotation.x = s
	_jambes[1].rotation.x = -s
	_corps.position.y = absf(sin(_t * 9.0)) * 0.03


func _s_asseoir() -> void:
	etat = Etat.ATTEND
	global_position = siege.global_position
	rotation.y = siege.global_rotation.y
	_corps.position = Vector3(0, -0.36, 0.08)
	for j in _jambes:
		j.rotation.x = deg_to_rad(80)
	patience = patience_max


func _partir() -> void:
	etat = Etat.PART
	_corps.position = Vector3.ZERO
	for j in _jambes:
		j.rotation.x = 0
	var j := _jeu()
	chemin = j.chemin_sortie(siege)
	j.liberer_siege(siege)
	collision_layer = 0
	var tw := create_tween()
	tw.tween_interval(2.0)
	tw.tween_callback(func(): _bulle.text = "")


func aide(joueur) -> String:
	if etat != Etat.ATTEND:
		return ""
	var t: Item = joueur.tenu
	if t and t.kind == "assiette":
		return "[E] Servir : " + t.nom()
	return "Ce client veut : " + commande


func interagir(joueur) -> void:
	if etat != Etat.ATTEND:
		return
	var t: Item = joueur.tenu
	var jeu := _jeu()
	if t == null or t.kind != "assiette":
		jeu.message("Apporte-lui son plat dans une assiette : " + commande)
		return
	if not jeu.plat_correspond(t.contents, commande):
		jeu.message("Ce n'est pas ce que j'ai commandé ! (" + commande + ")")
		return
	# Bonne commande : on pose l'assiette sur la table et il mange.
	_assiette = joueur.lacher()
	get_parent().add_child(_assiette)
	_assiette.global_position = siege.get_meta("assiette")
	_assiette.rotation = Vector3.ZERO
	_assiette.scale = Vector3.ONE
	etat = Etat.MANGE
	jeu.client_servi(self, patience / patience_max)
