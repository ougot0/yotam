class_name Station
extends StaticBody3D
## Un poste de la cuisine. Le joueur le vise et appuie sur E.

enum Type { SOURCE, PLAN, DECOUPE, CUISSON, POUBELLE, SERVICE }

@export var type: Type = Type.PLAN
## Pour une SOURCE : ce qu'elle donne ("pain", "steak_cru", "assiette"...).
@export var produit := ""
@export var nom := "Plan de travail"

const TEMPS_CUISSON := 8.0   # secondes pour qu'un steak soit cuit
const TEMPS_BRULE := 9.0     # secondes de plus avant qu'il brûle

var pose: Item = null
var _etiquette: Label3D
var _fumee: GPUParticles3D
var _couteau: Node3D
var _repos_couteau: Transform3D
var _occupe := false   # pendant un coup de couteau


func _ready() -> void:
	_etiquette = Label3D.new()
	_etiquette.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_etiquette.no_depth_test = true
	_etiquette.font_size = 36
	_etiquette.outline_size = 10
	_etiquette.pixel_size = 0.004
	_etiquette.position = _point() + Vector3(0, 0.4, 0)
	add_child(_etiquette)
	if type == Type.CUISSON:
		_fumee = _creer_fumee()
		_fumee.position = _point() + Vector3(0, 0.05, 0)
		add_child(_fumee)
	_couteau = get_node_or_null("Couteau")
	if _couteau:
		_repos_couteau = _couteau.transform


func _point() -> Vector3:
	var p := get_node_or_null("Point")
	return p.position if p else Vector3(0, 0.9, 0)


func _jeu() -> Node:
	return get_tree().get_first_node_in_group("jeu")


func _message(t: String) -> void:
	var j := _jeu()
	if j:
		j.message(t)


func _creer_fumee() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 24
	p.lifetime = 2.2
	p.emitting = false
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 15
	pm.initial_velocity_min = 0.15
	pm.initial_velocity_max = 0.3
	pm.gravity = Vector3(0, 0.05, 0)
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.05
	pm.scale_min = 0.6
	pm.scale_max = 1.4
	var courbe := Curve.new()
	courbe.add_point(Vector2(0, 0.4))
	courbe.add_point(Vector2(1, 1.6))
	var ct := CurveTexture.new()
	ct.curve = courbe
	pm.scale_curve = ct
	var degrade := Gradient.new()
	degrade.set_color(0, Color(1, 1, 1, 0.35))
	degrade.set_color(1, Color(1, 1, 1, 0))
	var gt := GradientTexture1D.new()
	gt.gradient = degrade
	pm.color_ramp = gt
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.12, 0.12)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	var g := GradientTexture2D.new()
	var dg := Gradient.new()
	dg.set_color(0, Color(0.85, 0.85, 0.85, 1))
	dg.set_color(1, Color(0.85, 0.85, 0.85, 0))
	g.gradient = dg
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(0.5, 0.0)
	m.albedo_texture = g
	q.material = m
	p.draw_pass_1 = q
	return p


func _process(delta: float) -> void:
	_etiquette.text = ""
	if type == Type.CUISSON:
		var cuit_ici := pose != null and pose.kind.begins_with("steak")
		_fumee.emitting = cuit_ici
		if cuit_ici:
			if pose.cuisson < 1.0:
				pose.cuisson = minf(1.0, pose.cuisson + delta / TEMPS_CUISSON)
			else:
				pose.cuisson = minf(2.0, pose.cuisson + delta / TEMPS_BRULE)
			pose.maj_cuisson()
			if pose.kind == "steak_cru" and pose.cuisson >= 1.0:
				pose.kind = "steak_cuit"
			elif pose.kind == "steak_cuit" and pose.cuisson >= 1.6:
				pose.kind = "steak_brule"
			match pose.kind:
				"steak_cru":
					_etiquette.modulate = Color.WHITE
					_etiquette.text = "Cuisson %d %%" % int(pose.cuisson * 100)
				"steak_cuit":
					_etiquette.modulate = Color(0.5, 1, 0.5)
					_etiquette.text = "Cuit ! Retire-le"
				"steak_brule":
					_etiquette.modulate = Color(1, 0.3, 0.3)
					_etiquette.text = "Brûlé !"
	elif type == Type.DECOUPE and pose and pose.kind == "oignon" and pose.tranches_faites > 0:
		_etiquette.modulate = Color.WHITE
		_etiquette.text = "Découpe %d / %d" % [pose.tranches_faites, Item.NB_TRANCHES]


func aide(joueur) -> String:
	var t: Item = joueur.tenu
	match type:
		Type.SOURCE:
			var n: String = Item.NOMS.get(produit, produit)
			if t == null:
				return "[E] Prendre : " + n
			if t.kind == "assiette" and Item.SUR_ASSIETTE.has(produit):
				return "[E] Mettre dans l'assiette : " + n
			return nom
		Type.POUBELLE:
			if t == null:
				return "Poubelle"
			return "[E] Vider l'assiette" if t.kind == "assiette" else "[E] Jeter : " + t.nom()
		Type.SERVICE:
			if t and t.kind == "assiette" and not t.contents.is_empty():
				return "[E] Envoyer en salle : " + t.nom()
			return "Passe : pose ici les assiettes prêtes"
	if t == null:
		if pose == null:
			return nom
		if type == Type.DECOUPE and pose.kind == "oignon":
			return "[E] Couper l'oignon au couteau"
		return "[E] Prendre : " + pose.nom()
	if pose == null:
		if _accepte(t.kind):
			return "[E] Poser : " + t.nom()
		return "On ne cuit que les steaks ici" if type == Type.CUISSON else "On ne coupe que les oignons ici"
	if t.kind == "assiette" and Item.SUR_ASSIETTE.has(pose.kind):
		return "[E] Mettre dans l'assiette : " + pose.nom()
	if pose.kind == "assiette" and Item.SUR_ASSIETTE.has(t.kind):
		return "[E] Ajouter à l'assiette : " + t.nom()
	return nom + " (occupé)"


func _accepte(k: String) -> bool:
	match type:
		Type.CUISSON:
			return k.begins_with("steak")
		Type.DECOUPE:
			return k == "oignon" or k == "oignon_coupe"
	return true


func interagir(joueur) -> void:
	if _occupe:
		return
	var t: Item = joueur.tenu
	match type:
		Type.SOURCE:
			if t == null:
				joueur.prendre(Item.creer(produit))
			elif t.kind == "assiette" and Item.SUR_ASSIETTE.has(produit):
				if not t.ajouter(produit):
					_message("Déjà dans l'assiette !")
			else:
				_message("Tu as déjà les mains pleines !")
			return
		Type.POUBELLE:
			if t:
				if t.kind == "assiette":
					t.vider()
				else:
					joueur.lacher().queue_free()
				var anim := find_children("*", "AnimationPlayer", true, false)
				if anim.size() > 0 and anim[0].get_animation_list().size() > 0:
					anim[0].play(anim[0].get_animation_list()[0])
			return
		Type.SERVICE:
			if t == null or t.kind != "assiette" or t.contents.is_empty():
				_message("Pose ici une assiette prête pour l'envoyer en salle.")
				return
			if _jeu().envoyer(t.contents):
				var it: Item = joueur.lacher()
				add_child(it)
				it.position = _point()
				var tw := it.create_tween()
				tw.tween_interval(0.8)
				tw.tween_property(it, "position:z", it.position.z + 0.8, 0.5)
				tw.tween_callback(it.queue_free)
			return

	if t == null:
		if pose == null:
			return
		if type == Type.DECOUPE and pose.kind == "oignon":
			_couper()
			return
		joueur.prendre(_retirer())
	elif pose == null:
		if _accepte(t.kind):
			_poser(joueur.lacher())
		else:
			_message(aide(joueur))
	elif t.kind == "assiette" and Item.SUR_ASSIETTE.has(pose.kind):
		if t.ajouter(pose.kind):
			_retirer().queue_free()
		else:
			_message("Déjà dans l'assiette !")
	elif pose.kind == "assiette" and Item.SUR_ASSIETTE.has(t.kind):
		if pose.ajouter(t.kind):
			joueur.lacher().queue_free()
		else:
			_message("Déjà dans l'assiette !")
	else:
		_message("Il y a déjà quelque chose ici.")


## Un coup de couteau : le couteau descend, une rondelle tombe sur la planche.
func _couper() -> void:
	_occupe = true
	var i := pose.tranches_faites
	var oignon := pose
	var cible := _point() + Vector3(-0.03 + i * 0.015, 0.0, 0.0)
	if _couteau:
		var haut := Transform3D(Basis.from_euler(Vector3(deg_to_rad(-90), 0, deg_to_rad(90))), cible + Vector3(0, 0.16, 0.0))
		var bas := haut.translated(Vector3(0, -0.13, 0))
		var tw := create_tween()
		tw.tween_property(_couteau, "transform", haut, 0.12)
		tw.tween_property(_couteau, "transform", bas, 0.08)
		tw.tween_callback(_tranche_tombe.bind(oignon, i))
		tw.tween_property(_couteau, "transform", haut, 0.1)
		if i + 1 >= Item.NB_TRANCHES:
			tw.tween_property(_couteau, "transform", _repos_couteau, 0.25)
		tw.tween_callback(func(): _occupe = false)
	else:
		_tranche_tombe(oignon, i)
		_occupe = false


func _tranche_tombe(oignon: Item, i: int) -> void:
	if oignon != pose:
		return
	oignon.tranches_faites = i + 1
	# L'oignon entier rétrécit, une rondelle apparaît à côté.
	var t := Item.tranche_oignon(i)
	t.name = "Tranche%d" % i
	oignon.add_child(t)
	t.position = Vector3(0.06 + i * 0.016, 0, 0.03 * ((i % 2) * 2 - 1))
	var entier := oignon.get_child(0)
	for m in entier.find_children("*", "MeshInstance3D", true, false):
		var a: AABB = m.get_aabb()
		var mat := Item._materiau_aliment(m)
		mat.set_shader_parameter("coupe_min", a.position.x + a.size.x / (Item.NB_TRANCHES + 1) * (i + 1.2))
		m.material_override = mat
	if oignon.tranches_faites >= Item.NB_TRANCHES:
		oignon.changer("oignon_coupe")


func _poser(it: Item) -> void:
	pose = it
	add_child(it)
	it.position = _point()
	it.rotation = Vector3.ZERO
	it.scale = Vector3.ONE


func _retirer() -> Item:
	var it := pose
	pose = null
	remove_child(it)
	return it
