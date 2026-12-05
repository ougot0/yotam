class_name Station
extends StaticBody3D
## Un poste de la cuisine : caisse d'ingrédients, plan de travail, planche
## à découper, cuisinière, pile d'assiettes ou poubelle.
## Le joueur le vise et appuie sur E pour s'en servir.

enum Type { SOURCE, PLAN, DECOUPE, CUISSON, POUBELLE }

@export var type: Type = Type.PLAN
## Pour une SOURCE : ce qu'elle donne ("pain", "steak_cru", "assiette"...).
@export var produit := ""
## Nom affiché au joueur.
@export var nom := "Plan de travail"

const TEMPS_CUISSON := 6.0   # secondes pour cuire un steak
const TEMPS_BRULE := 14.0    # au-delà, il brûle !
const COUPS_DE_COUTEAU := 4

var pose: Item = null        # l'objet posé sur ce poste
var _etiquette: Label3D
var _lumiere: OmniLight3D


func _ready() -> void:
	_etiquette = Label3D.new()
	_etiquette.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_etiquette.no_depth_test = true
	_etiquette.font_size = 40
	_etiquette.outline_size = 10
	_etiquette.pixel_size = 0.004
	_etiquette.position = _point() + Vector3(0, 0.45, 0)
	add_child(_etiquette)
	if type == Type.CUISSON:
		_lumiere = OmniLight3D.new()
		_lumiere.light_color = Color(1, 0.45, 0.15)
		_lumiere.omni_range = 1.2
		_lumiere.light_energy = 0.0
		_lumiere.position = _point() + Vector3(0, 0.1, 0)
		add_child(_lumiere)


func _point() -> Vector3:
	var p := get_node_or_null("Point")
	return p.position if p else Vector3(0, 1, 0)


func _jeu() -> Node:
	return get_tree().get_first_node_in_group("jeu")


func _message(t: String) -> void:
	var j := _jeu()
	if j:
		j.message(t)


func _process(delta: float) -> void:
	_etiquette.text = ""
	if type == Type.CUISSON:
		_lumiere.light_energy = 0.0
		if pose and pose.kind.begins_with("steak"):
			pose.cuisson += delta
			_lumiere.light_energy = 0.6 + randf() * 0.3
			if pose.kind == "steak_cru" and pose.cuisson >= TEMPS_CUISSON:
				pose.changer("steak_cuit")
			elif pose.kind == "steak_cuit" and pose.cuisson >= TEMPS_BRULE:
				pose.changer("steak_brule")
			match pose.kind:
				"steak_cru":
					_etiquette.modulate = Color.WHITE
					_etiquette.text = "Cuisson %d %%" % int(pose.cuisson / TEMPS_CUISSON * 100)
				"steak_cuit":
					_etiquette.modulate = Color(0.5, 1, 0.5)
					_etiquette.text = "Cuit ! Retire-le vite"
				"steak_brule":
					_etiquette.modulate = Color(1, 0.3, 0.3)
					_etiquette.text = "Brûlé !"
	elif type == Type.DECOUPE and pose and pose.kind == "oignon" and pose.decoupe > 0:
		_etiquette.modulate = Color.WHITE
		_etiquette.text = "Découpe %d %%" % int(pose.decoupe * 100)


## Texte d'aide affiché quand le joueur vise ce poste.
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
			if t.kind == "assiette":
				return "[E] Vider l'assiette"
			return "[E] Jeter : " + t.nom()
	# Plans de travail, planche, cuisinière
	if t == null:
		if pose == null:
			return nom
		if type == Type.DECOUPE and pose.kind == "oignon":
			return "[E] Couper l'oignon"
		return "[E] Prendre : " + pose.nom()
	if pose == null:
		if _accepte(t.kind):
			return "[E] Poser : " + t.nom()
		if type == Type.CUISSON:
			return "On ne cuit que les steaks ici"
		return "On ne coupe que les oignons ici"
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
	var t: Item = joueur.tenu
	match type:
		Type.SOURCE:
			if t == null:
				joueur.prendre(Item.creer(produit))
			elif t.kind == "assiette" and Item.SUR_ASSIETTE.has(produit):
				if not t.ajouter(produit):
					_message("Il y en a déjà dans l'assiette !")
			else:
				_message("Tu as déjà les mains pleines !")
			return
		Type.POUBELLE:
			if t == null:
				return
			if t.kind == "assiette":
				t.vider()
			else:
				joueur.lacher().queue_free()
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
			_message("Il y en a déjà dans l'assiette !")
	elif pose.kind == "assiette" and Item.SUR_ASSIETTE.has(t.kind):
		if pose.ajouter(t.kind):
			joueur.lacher().queue_free()
		else:
			_message("Il y en a déjà dans l'assiette !")
	else:
		_message("Il y a déjà quelque chose ici.")


func _couper() -> void:
	pose.decoupe += 1.0 / COUPS_DE_COUTEAU
	# Petit saut de l'oignon à chaque coup de couteau.
	var tw := pose.create_tween()
	tw.tween_property(pose, "position:y", _point().y + 0.04, 0.05)
	tw.tween_property(pose, "position:y", _point().y, 0.08)
	if pose.decoupe >= 0.999:
		pose.changer("oignon_coupe")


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
