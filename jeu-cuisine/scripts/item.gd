class_name Item
extends Node3D
## Un objet que l'on tient dans les mains : un ingrédient ou une assiette.

const NOMS := {
	"pain": "Pain à burger", "steak_cru": "Steak cru", "steak_cuit": "Steak cuit",
	"steak_brule": "Steak brûlé", "fromage": "Cheddar", "salade": "Salade",
	"tomate": "Tomate", "oignon": "Oignon", "oignon_coupe": "Oignon émincé",
	"assiette": "Assiette",
}
## Ce qu'on peut mettre dans une assiette.
const SUR_ASSIETTE := ["pain", "steak_cuit", "steak_brule", "fromage", "salade", "tomate", "oignon_coupe"]

const BURGER := "res://assets/cuisine/burgerSA.glb"
const OIGNON := "res://assets/models/yellow_onion/yellow_onion.gltf"
const VAISSELLE := "res://assets/cuisine/kitset.glb"
const ECHELLE_BURGER := 0.0042   # le modèle est en centimètres « géants »
## Couches du burger : pièces du modèle et hauteur du bas de la couche (unités du modèle).
const COUCHES := {
	"pain_bas": [["Bread2B"], -16.1],
	"steak": [["Patty2"], -9.5],
	"fromage": [["Cheese2"], -8.2],
	"salade": [["Cabbage2"], -6.0],
	"tomate": [["Tomato2A"], -4.8],
	"pain_haut": [["Bread2A"], -3.3],
}
const NB_TRANCHES := 5

var kind := ""
var contents: Array[String] = []
var cuisson := 0.0         # 0 = cru, 1 = cuit, 2 = brûlé
var tranches_faites := 0   # pour l'oignon qu'on coupe
var _visuel: Node3D


static func creer(k: String) -> Item:
	var it := Item.new()
	it.kind = k
	it.name = k
	if k == "steak_cuit": it.cuisson = 1.0
	if k == "steak_brule": it.cuisson = 2.0
	return it


func _ready() -> void:
	rafraichir()


func nom() -> String:
	if kind == "assiette":
		if contents.is_empty():
			return "Assiette vide"
		var l := []
		for c in contents:
			l.append(NOMS.get(c, c))
		return "Assiette (" + ", ".join(l) + ")"
	return NOMS.get(kind, kind)


func changer(k: String) -> void:
	kind = k
	rafraichir()


func ajouter(k: String) -> bool:
	if kind != "assiette" or not SUR_ASSIETTE.has(k) or contents.has(k):
		return false
	if k.begins_with("steak") and (contents.has("steak_cuit") or contents.has("steak_brule")):
		return false
	contents.append(k)
	rafraichir()
	return true


func vider() -> void:
	contents.clear()
	rafraichir()


## Met à jour la couleur du steak pendant la cuisson (sans tout reconstruire).
func maj_cuisson() -> void:
	for m in find_children("*", "MeshInstance3D", true, false):
		var mat = m.material_override
		if mat is ShaderMaterial and mat.get_shader_parameter("cuisable"):
			mat.set_shader_parameter("cuisson", cuisson)


func rafraichir() -> void:
	if _visuel:
		_visuel.free()
	_visuel = Node3D.new()
	add_child(_visuel)
	match kind:
		"assiette":
			_visuel.add_child(Item.assiette())
			if not contents.is_empty():
				var b := Item.burger(contents)
				b.position.y = 0.012
				_visuel.add_child(b)
		"pain":
			_visuel.add_child(Item.burger(["pain"]))
		"steak_cru", "steak_cuit", "steak_brule":
			var s := Item.couche("steak", cuisson)
			_visuel.add_child(s)
		"fromage", "salade", "tomate":
			_visuel.add_child(Item.couche(kind))
		"oignon":
			_visuel.add_child(Item.oignon_entier())
		"oignon_coupe":
			for i in NB_TRANCHES:
				var t := Item.tranche_oignon(i)
				t.position = Vector3(-0.035 + i * 0.017, 0.004 * (i % 2), 0.008 * (i % 3) - 0.008)
				_visuel.add_child(t)


# ---------- Fabrication des visuels ----------

static func _charger_brut(chemin: String, pieces: Array) -> Node3D:
	var inst: Node3D = load(chemin).instantiate()
	for m in inst.find_children("*", "MeshInstance3D", true, false):
		var ok := false
		for p in pieces:
			if String(m.name).begins_with(p):
				ok = true
		if not ok:
			m.get_parent().remove_child(m)
			m.free()
	return inst


## Une couche seule (steak, fromage...), posée à plat avec le bas à y = 0.
static func couche(nom_couche: String, cuisson_steak := -1.0) -> Node3D:
	var c: Array = COUCHES[nom_couche]
	var inst := _charger_brut(BURGER, c[0])
	if cuisson_steak >= 0.0:
		Item._appliquer_cuisson(inst, cuisson_steak)
	var n := Node3D.new()
	inst.scale = Vector3.ONE * ECHELLE_BURGER
	inst.position.y = -c[1] * ECHELLE_BURGER
	n.add_child(inst)
	return n


## Burger monté avec les ingrédients donnés (garde les positions du modèle).
static func burger(ingredients: Array) -> Node3D:
	var couches := []
	if ingredients.has("pain"):
		couches.append("pain_bas")
		couches.append("pain_haut")
	if ingredients.has("steak_cuit") or ingredients.has("steak_brule"):
		couches.append("steak")
	for k in ["fromage", "salade", "tomate"]:
		if ingredients.has(k):
			couches.append(k)
	var n := Node3D.new()
	var bas := 1000.0
	for c in couches:
		bas = minf(bas, COUCHES[c][1])
	for c in couches:
		var inst := _charger_brut(BURGER, COUCHES[c][0])
		if c == "steak":
			Item._appliquer_cuisson(inst, 2.0 if ingredients.has("steak_brule") else 1.0)
		inst.scale = Vector3.ONE * ECHELLE_BURGER
		inst.position.y = -bas * ECHELLE_BURGER
		n.add_child(inst)
	if ingredients.has("oignon_coupe"):
		var y := (-4.0 - bas) * ECHELLE_BURGER if couches.size() > 0 else 0.0
		for i in 3:
			var t := Item.tranche_oignon(i + 1)
			t.position = Vector3(-0.02 + i * 0.02, y, 0.01 * (i - 1))
			n.add_child(t)
	return n


static func _appliquer_cuisson(racine: Node, valeur: float) -> void:
	for m in racine.find_children("*", "MeshInstance3D", true, false):
		var mat := Item._materiau_aliment(m)
		mat.set_shader_parameter("cuisable", true)
		mat.set_shader_parameter("cuisson", valeur)
		m.material_override = mat


static func _materiau_aliment(m: MeshInstance3D) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/aliment.gdshader")
	var orig = m.get_active_material(0)
	if orig is BaseMaterial3D and orig.albedo_texture:
		mat.set_shader_parameter("texture_albedo", orig.albedo_texture)
		mat.set_shader_parameter("teinte", orig.albedo_color)
	else:
		mat.set_shader_parameter("a_texture", false)
		if orig is BaseMaterial3D:
			mat.set_shader_parameter("teinte", orig.albedo_color)
	return mat


static func oignon_entier() -> Node3D:
	var o := Modele3D.charger(OIGNON, PackedStringArray(), 0.085)
	return o


## Une rondelle d'oignon : une fine tranche du vrai modèle, couchée à plat.
static func tranche_oignon(i: int) -> Node3D:
	var o := Item.oignon_entier()
	var mi: MeshInstance3D = o.find_children("*", "MeshInstance3D", true, false)[0]
	var a := mi.get_aabb()
	var pas := a.size.x / (NB_TRANCHES + 1)
	var x0 := a.position.x + pas * (i + 0.5)
	var mat := Item._materiau_aliment(mi)
	mat.set_shader_parameter("coupe_min", x0)
	mat.set_shader_parameter("coupe_max", x0 + pas * 0.55)
	mi.material_override = mat
	# On couche la tranche à plat : l'axe X du modèle devient vertical.
	var s: float = Modele3D.boite(o).size.x / a.size.x if a.size.x > 0 else 1.0
	var milieu := (x0 + pas * 0.27 - a.get_center().x) * s
	o.position = Vector3(-milieu, -0.0425, 0)
	var pivot := Node3D.new()
	pivot.rotation_degrees.z = 90
	pivot.position.y = pas * 0.3 * s
	pivot.add_child(o)
	var n := Node3D.new()
	n.add_child(pivot)
	return n


static func assiette() -> Node3D:
	return Modele3D.charger(VAISSELLE, PackedStringArray(["SM_Plate_01_Dishes"]), 0.0, 0.27)
