class_name Item
extends Node3D
## Un objet que l'on peut tenir dans les mains : un ingrédient ou une assiette.
## "kind" dit ce que c'est (par exemple "pain", "steak_cru", "assiette"...).

const NOMS := {
	"pain": "Pain à burger",
	"steak_cru": "Steak cru",
	"steak_cuit": "Steak cuit",
	"steak_brule": "Steak brûlé",
	"oignon": "Oignon",
	"oignon_coupe": "Oignon coupé",
	"croissant": "Croissant",
	"gateau": "Gâteau",
	"assiette": "Assiette",
}

## Ce qu'on a le droit de mettre dans une assiette.
const SUR_ASSIETTE := ["pain", "steak_cuit", "steak_brule", "oignon_coupe", "croissant", "gateau"]
## Ordre d'empilement dans l'assiette (de bas en haut).
const ORDRE := ["pain", "steak_cuit", "steak_brule", "oignon_coupe", "croissant", "gateau"]

const MODELES := {
	"pain": "res://assets/models/hamburger_buns/hamburger_buns.gltf",
	"oignon": "res://assets/models/yellow_onion/yellow_onion.gltf",
	"croissant": "res://assets/models/croissant/croissant.gltf",
	"gateau": "res://assets/models/strawberry_chocolate_cake/strawberry_chocolate_cake.gltf",
}

var kind := ""
var contents: Array[String] = []  # contenu de l'assiette
var cuisson := 0.0  # secondes passées sur le feu
var decoupe := 0.0  # de 0 (entier) à 1 (coupé)
var _visuel: Node3D


static func creer(k: String) -> Item:
	var it := Item.new()
	it.kind = k
	it.name = k
	return it


func _ready() -> void:
	rafraichir()


func nom() -> String:
	var n: String = NOMS.get(kind, kind)
	if kind == "assiette":
		if contents.is_empty():
			return "Assiette vide"
		var liste := []
		for c in contents:
			liste.append(NOMS.get(c, c))
		return "Assiette (" + ", ".join(liste) + ")"
	return n


func changer(k: String) -> void:
	kind = k
	rafraichir()


## Ajoute un ingrédient dans l'assiette. Renvoie false si c'est impossible.
func ajouter(k: String) -> bool:
	if kind != "assiette" or not SUR_ASSIETTE.has(k) or contents.has(k):
		return false
	contents.append(k)
	rafraichir()
	return true


func vider() -> void:
	contents.clear()
	rafraichir()


## Reconstruit l'apparence 3D de l'objet.
func rafraichir() -> void:
	if _visuel:
		_visuel.free()
	_visuel = Node3D.new()
	add_child(_visuel)
	if kind != "assiette":
		_visuel.add_child(Item.visuel(kind))
		return
	# L'assiette blanche, puis les ingrédients empilés dessus.
	_visuel.add_child(Item.visuel("assiette"))
	var y := 0.018
	var a_du_pain := contents.has("pain")
	for k in ORDRE:
		if not contents.has(k):
			continue
		var v := Item.visuel(k)
		if k == "pain" and contents.size() > 1:
			v.scale.y = 0.45  # moitié basse du pain
		v.position.y = y
		_visuel.add_child(v)
		y += Item.hauteur(k) * (0.45 if k == "pain" and contents.size() > 1 else 1.0)
	if a_du_pain and contents.size() > 1:
		var haut := Item.visuel("pain")  # chapeau du burger
		haut.scale.y = 0.6
		haut.position.y = y
		_visuel.add_child(haut)


static func hauteur(k: String) -> float:
	match k:
		"pain": return 0.06
		"steak_cuit", "steak_brule", "steak_cru": return 0.022
		"oignon_coupe": return 0.012
		"croissant": return 0.06
		"gateau": return 0.08
	return 0.03


## Fabrique le modèle 3D d'un type d'objet, posé à l'origine (le bas au niveau 0).
static func visuel(k: String) -> Node3D:
	match k:
		"pain":
			return Item.modele(MODELES["pain"], "hamburger_buns_01")
		"oignon":
			var o := Item.modele(MODELES["oignon"])
			o.scale = Vector3.ONE * 1.3
			return o
		"croissant":
			return Item.modele(MODELES["croissant"])
		"gateau":
			var g := Item.modele(MODELES["gateau"])
			g.scale = Vector3(0.85, 1.0, 0.85)
			return g
		"steak_cru", "steak_cuit", "steak_brule":
			var couleurs := {
				"steak_cru": Color(0.78, 0.32, 0.33),
				"steak_cuit": Color(0.36, 0.2, 0.11),
				"steak_brule": Color(0.07, 0.05, 0.04),
			}
			var m := MeshInstance3D.new()
			var c := CylinderMesh.new()
			c.top_radius = 0.055
			c.bottom_radius = 0.058
			c.height = 0.022
			c.radial_segments = 20
			var mat := StandardMaterial3D.new()
			mat.albedo_color = couleurs[k]
			mat.roughness = 0.8 if k != "steak_cru" else 0.45
			c.material = mat
			m.mesh = c
			m.position.y = 0.011
			var n := Node3D.new()
			n.add_child(m)
			return n
		"oignon_coupe":
			var n := Node3D.new()
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(0.95, 0.9, 0.78)
			mat.roughness = 0.4
			for i in 3:
				var t := TorusMesh.new()
				t.inner_radius = 0.018 + i * 0.006
				t.outer_radius = 0.026 + i * 0.006
				t.rings = 16
				t.ring_segments = 6
				t.material = mat
				var m := MeshInstance3D.new()
				m.mesh = t
				m.scale.y = 0.6
				m.position = Vector3(-0.025 + i * 0.025, 0.005, 0.01 * (i - 1))
				n.add_child(m)
			return n
		"assiette":
			var n := Node3D.new()
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(0.97, 0.97, 0.95)
			mat.roughness = 0.15
			var fond := CylinderMesh.new()
			fond.top_radius = 0.135
			fond.bottom_radius = 0.09
			fond.height = 0.018
			fond.radial_segments = 32
			fond.material = mat
			var m := MeshInstance3D.new()
			m.mesh = fond
			m.position.y = 0.009
			n.add_child(m)
			var bord := TorusMesh.new()
			bord.inner_radius = 0.12
			bord.outer_radius = 0.138
			bord.rings = 32
			bord.material = mat
			var b := MeshInstance3D.new()
			b.mesh = bord
			b.scale.y = 0.5
			b.position.y = 0.018
			n.add_child(b)
			return n
	var vide := Node3D.new()
	return vide


## Charge un modèle .gltf et le recentre pour que son pied soit à l'origine.
## "garder" : si donné, on ne garde que la pièce qui porte ce nom.
static func modele(chemin: String, garder := "") -> Node3D:
	var inst: Node3D = load(chemin).instantiate()
	if garder != "":
		for m in inst.find_children("*", "MeshInstance3D", true, false):
			if m.name != garder:
				m.free()
	var boite := Item.boite_englobante(inst)
	var centre := boite.get_center()
	inst.position = -Vector3(centre.x, boite.position.y, centre.z)
	var porteur := Node3D.new()
	porteur.add_child(inst)
	return porteur


static func boite_englobante(racine: Node3D) -> AABB:
	var r := AABB()
	var premier := true
	for m in racine.find_children("*", "MeshInstance3D", true, false):
		var xf := Transform3D()
		var p: Node = m
		while p != racine and p != null:
			if p is Node3D:
				xf = p.transform * xf
			p = p.get_parent()
		var a: AABB = xf * m.get_aabb()
		r = a if premier else r.merge(a)
		premier = false
	return r
