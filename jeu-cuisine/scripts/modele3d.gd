@tool
class_name Modele3D
extends Node3D
## Affiche un modèle 3D téléchargé (.glb), mis automatiquement à la bonne taille.
## Visible aussi dans l'éditeur. Change "hauteur" ou "largeur" pour le redimensionner.

## Fichier du modèle.
@export_file("*.glb", "*.gltf") var fichier := "":
	set(v): fichier = v; _reconstruire()
## Ne garder que les pièces dont le nom commence par un de ces textes (vide = tout).
@export var pieces: PackedStringArray = []:
	set(v): pieces = v; _reconstruire()
## Taille voulue en mètres (hauteur prioritaire si > 0, sinon largeur en X).
@export var hauteur := 0.0:
	set(v): hauteur = v; _reconstruire()
@export var largeur := 0.0:
	set(v): largeur = v; _reconstruire()
## Rotation de correction du modèle (en degrés).
@export var correction := Vector3.ZERO:
	set(v): correction = v; _reconstruire()

var contenu: Node3D


func _ready() -> void:
	_reconstruire()


func _reconstruire() -> void:
	if not is_inside_tree():
		return
	if contenu:
		contenu.free()
		contenu = null
	if fichier == "" or not ResourceLoader.exists(fichier):
		return
	contenu = Modele3D.charger(fichier, pieces, hauteur, largeur, correction)
	add_child(contenu)


## Charge un modèle : pièces choisies, rotation, mise à l'échelle, pied à l'origine.
static func charger(chemin: String, garder := PackedStringArray(), h := 0.0, l := 0.0, rot := Vector3.ZERO) -> Node3D:
	var inst: Node3D = load(chemin).instantiate()
	if not garder.is_empty():
		for m in inst.find_children("*", "MeshInstance3D", true, false):
			var ok := false
			for g in garder:
				if String(m.name).begins_with(g):
					ok = true
			if not ok:
				m.get_parent().remove_child(m)
				m.free()
	var pivot := Node3D.new()
	pivot.rotation_degrees = rot
	pivot.add_child(inst)
	var porteur := Node3D.new()
	porteur.add_child(pivot)
	var b := Modele3D.boite(porteur)
	var s := 1.0
	if h > 0 and b.size.y > 0:
		s = h / b.size.y
	elif l > 0 and b.size.x > 0:
		s = l / b.size.x
	pivot.scale = Vector3.ONE * s
	var c := b.get_center() * s
	pivot.position = -Vector3(c.x, b.position.y * s, c.z)
	return porteur


## Boîte englobante des maillages, dans le repère de "racine".
static func boite(racine: Node3D) -> AABB:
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
