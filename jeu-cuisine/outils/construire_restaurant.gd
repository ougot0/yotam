extends SceneTree
## Outil : construit le restaurant et l'enregistre dans res://scenes/main.tscn.
## Tu n'as pas besoin de le lancer : la scène est déjà générée.
## (Commande : godot --headless --path . -s outils/construire_restaurant.gd)
## Après, tu peux tout déplacer et modifier directement dans l'éditeur Godot.

const M := "res://assets/models/%s/%s.gltf"
const H := 0.9      # hauteur des plans de travail
const MUR_FOND := -6.0
const Z_FOND := -5.62  # centre des plans contre le mur du fond
const Z_PASSE := -1.6

var racine: Node3D
var mats := {}
var script_station: Script = load("res://scripts/station.gd")


func _initialize() -> void:
	racine = Node3D.new()
	racine.name = "Main"
	racine.set_script(load("res://scripts/jeu.gd"))
	_environnement()
	_batiment()
	_cuisine()
	_salle()
	_joueur()
	var ps := PackedScene.new()
	var err := ps.pack(racine)
	if err == OK:
		err = ResourceSaver.save(ps, "res://scenes/main.tscn")
	print("Scène enregistrée : ", error_string(err))
	racine.free()
	quit()


# ---------- Outils ----------

func _own(n: Node) -> void:
	n.owner = racine


func _own_tout(n: Node) -> void:
	_own(n)
	for c in n.get_children():
		_own_tout(c)


func _noeud(parent: Node, n: Node, nom: String, pos := Vector3.ZERO) -> Node:
	n.name = nom
	parent.add_child(n)
	if n is Node3D:
		n.position = pos
	_own(n)
	return n


func _tex(nom: String, echelle: float, teinte := Color.WHITE) -> ORMMaterial3D:
	var cle := "%s_%s_%s" % [nom, echelle, teinte]
	if mats.has(cle):
		return mats[cle]
	var m := ORMMaterial3D.new()
	var b := "res://assets/textures/%s/%s_" % [nom, nom]
	m.albedo_texture = load(b + "diff.jpg")
	m.albedo_color = teinte
	m.normal_enabled = true
	m.normal_texture = load(b + "nor.jpg")
	m.orm_texture = load(b + "arm.jpg")
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * echelle
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mats[cle] = m
	return m


func _couleur(c: Color, rugosite := 0.6, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rugosite
	m.metallic = metal
	return m


## Une boîte. Avec collision = un mur/meuble solide.
func _boite(parent: Node, nom: String, pos: Vector3, taille: Vector3, mat: Material, collision := true) -> Node3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = taille
	mi.mesh = bm
	mi.material_override = mat
	if not collision:
		return _noeud(parent, mi, nom, pos)
	var sb: StaticBody3D = _noeud(parent, StaticBody3D.new(), nom, pos)
	_noeud(sb, mi, "Mesh")
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = taille
	cs.shape = sh
	_noeud(sb, cs, "Collision")
	return sb


func _modele(parent: Node, nom: String, fichier: String, pos: Vector3, rot_y := 0.0, echelle := 1.0) -> Node3D:
	var inst: Node3D = load(M % [fichier, fichier]).instantiate()
	inst.name = nom
	parent.add_child(inst)
	inst.position = pos
	inst.rotation_degrees.y = rot_y
	inst.scale = Vector3.ONE * echelle
	_own(inst)
	return inst


func _lumiere(parent: Node, nom: String, pos: Vector3, energie := 1.2, portee := 7.0, ombre := true) -> void:
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.86, 0.68)
	l.light_energy = energie
	l.omni_range = portee
	l.omni_attenuation = 1.2
	l.shadow_enabled = ombre
	_noeud(parent, l, nom, pos)


func _panneau(parent: Node, texte: String, pos: Vector3, rot_y := 0.0, taille := 48) -> void:
	var l := Label3D.new()
	l.text = texte
	l.font_size = taille
	l.outline_size = 10
	l.pixel_size = 0.004
	l.modulate = Color(1, 0.95, 0.85)
	l.rotation_degrees.y = rot_y
	_noeud(parent, l, "Panneau_" + texte.split("\n")[0].validate_node_name(), pos)


## Un poste de cuisine (StaticBody3D avec le script station.gd).
func _poste(parent: Node, nom_noeud: String, type: int, produit: String, nom: String,
		pos: Vector3, largeur: float, profondeur := 0.7, avec_meuble := true, hauteur_point := 0.0) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.set_script(script_station)
	_noeud(parent, sb, nom_noeud, pos)
	sb.set("type", type)
	sb.set("produit", produit)
	sb.set("nom", nom)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(largeur, H, profondeur)
	cs.shape = sh
	_noeud(sb, cs, "Collision", Vector3(0, H / 2, 0))
	if avec_meuble:
		_meuble(sb, largeur, profondeur)
	var p := Marker3D.new()
	_noeud(sb, p, "Point", Vector3(0, H + hauteur_point, 0))
	return sb


func _meuble(parent: Node, largeur: float, profondeur: float) -> void:
	_boite(parent, "Meuble", Vector3(0, (H - 0.04) / 2, 0), Vector3(largeur - 0.01, H - 0.04, profondeur - 0.04), _tex("kitchen_wood", 0.6), false)
	_boite(parent, "Dessus", Vector3(0, H - 0.02, 0.01), Vector3(largeur, 0.04, profondeur + 0.02), _tex("marble_01", 0.5), false)
	# Plinthe sombre en bas
	_boite(parent, "Plinthe", Vector3(0, 0.05, 0.03), Vector3(largeur - 0.02, 0.1, profondeur - 0.08), _couleur(Color(0.12, 0.1, 0.09)), false)


# ---------- Construction ----------

func _environnement() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.07, 0.12)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.9, 0.85, 0.78)
	env.ambient_light_energy = 0.25
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.1
	env.ssao_enabled = true
	env.ssao_radius = 0.8
	env.ssao_intensity = 1.6
	env.ssil_enabled = true
	env.glow_enabled = true
	env.glow_intensity = 0.4
	env.glow_bloom = 0.05
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.1
	var we := WorldEnvironment.new()
	we.environment = env
	_noeud(racine, we, "WorldEnvironment")


func _batiment() -> void:
	var b: Node3D = _noeud(racine, Node3D.new(), "Batiment")
	var platre := _tex("white_plaster_02", 0.5, Color(1.0, 0.95, 0.88))
	var faience := _tex("long_white_tiles", 0.7, Color(0.82, 0.8, 0.76))
	# Sols
	_boite(b, "SolCuisine", Vector3(0, -0.05, (MUR_FOND + Z_PASSE) / 2), Vector3(14, 0.1, Z_PASSE - MUR_FOND), _tex("worn_tile_floor", 0.5))
	_boite(b, "SolSalle", Vector3(0, -0.05, (Z_PASSE + 6) / 2), Vector3(14, 0.1, 6 - Z_PASSE), _tex("herringbone_parquet", 0.5))
	_boite(b, "SolDehors", Vector3(0, -0.06, 8), Vector3(14, 0.1, 4), _couleur(Color(0.2, 0.2, 0.22), 0.9))
	_boite(b, "Plafond", Vector3(0, 3.25, 0), Vector3(14.4, 0.1, 12.4), platre)
	# Murs : cuisine en faïence, salle en plâtre
	_boite(b, "MurFond", Vector3(0, 1.6, MUR_FOND - 0.1), Vector3(14.4, 3.2, 0.2), faience)
	_boite(b, "MurGaucheCuisine", Vector3(-7.1, 1.6, (MUR_FOND + Z_PASSE) / 2), Vector3(0.2, 3.2, Z_PASSE - MUR_FOND), faience)
	_boite(b, "MurDroitCuisine", Vector3(7.1, 1.6, (MUR_FOND + Z_PASSE) / 2), Vector3(0.2, 3.2, Z_PASSE - MUR_FOND), faience)
	_boite(b, "MurGaucheSalle", Vector3(-7.1, 1.6, (Z_PASSE + 6) / 2), Vector3(0.2, 3.2, 6 - Z_PASSE), platre)
	_boite(b, "MurDroitSalle", Vector3(7.1, 1.6, (Z_PASSE + 6) / 2), Vector3(0.2, 3.2, 6 - Z_PASSE), platre)
	# Mur de devant avec la porte d'entrée (x de 4.8 à 6.2)
	_boite(b, "MurDevantGauche", Vector3(-1.15, 1.6, 6.1), Vector3(11.9, 3.2, 0.2), platre)
	_boite(b, "MurDevantDroit", Vector3(6.65, 1.6, 6.1), Vector3(0.9, 3.2, 0.2), platre)
	_boite(b, "LinteauPorte", Vector3(5.5, 2.75, 6.1), Vector3(1.4, 0.9, 0.2), platre)
	# Soubassement en bois dans la salle
	var lambris := _tex("kitchen_wood", 0.8, Color(0.75, 0.6, 0.5))
	_boite(b, "LambrisGauche", Vector3(-6.98, 0.5, (Z_PASSE + 6) / 2), Vector3(0.05, 1.0, 6 - Z_PASSE), lambris, false)
	_boite(b, "LambrisDroit", Vector3(6.98, 0.5, (Z_PASSE + 6) / 2), Vector3(0.05, 1.0, 6 - Z_PASSE), lambris, false)
	_boite(b, "LambrisDevant", Vector3(-1.15, 0.5, 5.98), Vector3(11.9, 1.0, 0.05), lambris, false)
	# Rue la nuit, derrière la porte
	_boite(b, "FacadeEnFace", Vector3(0, 2, 10.2), Vector3(14, 4, 0.2), _tex("white_plaster_02", 0.5, Color(0.35, 0.33, 0.4)), false)
	# Lumière de rue dehors
	_lumiere(b, "LumiereRue", Vector3(5.5, 2.6, 8.0), 0.8, 5.0, false)


func _cuisine() -> void:
	var c: Node3D = _noeud(racine, Node3D.new(), "Cuisine")

	# --- Frigo à viande ---
	var frigo := _poste(c, "Frigo", 0, "steak_cru", "Frigo (viande)", Vector3(-6.5, 0, Z_FOND), 0.9, 0.7, false)
	var inox := _couleur(Color(0.82, 0.84, 0.86), 0.25, 0.85)
	_boite(frigo, "Caisse", Vector3(0, 1.0, 0), Vector3(0.88, 2.0, 0.68), inox, false)
	_boite(frigo, "Joint", Vector3(0, 1.25, 0.345), Vector3(0.86, 0.01, 0.01), _couleur(Color(0.1, 0.1, 0.1)), false)
	_boite(frigo, "Poignee", Vector3(0.33, 1.0, 0.37), Vector3(0.03, 0.5, 0.04), _couleur(Color(0.15, 0.15, 0.15), 0.3, 0.5), false)
	(frigo.get_node("Collision").shape as BoxShape3D).size = Vector3(0.9, 2.0, 0.7)
	frigo.get_node("Collision").position.y = 1.0
	frigo.get_node("Point").position = Vector3(0, 1.0, 0.4)

	# --- Pain ---
	var pain := _poste(c, "Pain", 0, "pain", "Pains à burger", Vector3(-5.5, 0, Z_FOND), 1.1)
	_modele(pain, "Bol", "wooden_bowl_01", Vector3(0, H, 0), 0, 1.5)
	_modele(pain, "Pains", "hamburger_buns", Vector3(0, H + 0.03, 0), 10)
	_modele(pain, "Pains2", "hamburger_buns", Vector3(0.02, H + 0.08, 0.05), 70, 0.9)

	# --- Oignons ---
	var oignons := _poste(c, "Oignons", 0, "oignon", "Oignons", Vector3(-4.4, 0, Z_FOND), 1.1)
	_modele(oignons, "Bol", "wooden_bowl_01", Vector3(0, H, 0), 0, 1.3)
	var pos_o := [Vector3(0, 0.02, 0), Vector3(0.07, 0.02, 0.04), Vector3(-0.07, 0.02, 0.03), Vector3(0.02, 0.02, -0.07), Vector3(-0.03, 0.07, 0.0), Vector3(0.05, 0.06, -0.02)]
	for i in pos_o.size():
		_modele(oignons, "Oignon%d" % i, "yellow_onion", Vector3(0, H, 0) + pos_o[i], i * 50, 1.3)

	# --- Planche à découper ---
	var decoupe := _poste(c, "Decoupe", 2, "", "Planche à découper", Vector3(-3.3, 0, Z_FOND), 1.1, 0.7, true, 0.04)
	_modele(decoupe, "Planche", "wooden_cutting_board", Vector3(0, H, 0.05), 0, 1.3)
	var couteau: Node3D = _noeud(decoupe, Node3D.new(), "Couteau", Vector3(0.38, H + 0.01, 0.12))
	couteau.rotation_degrees.y = 20
	_boite(couteau, "Lame", Vector3(0, 0.003, -0.08), Vector3(0.035, 0.004, 0.18), _couleur(Color(0.85, 0.87, 0.9), 0.2, 1.0), false)
	_boite(couteau, "Manche", Vector3(0, 0.01, 0.06), Vector3(0.03, 0.02, 0.11), _couleur(Color(0.1, 0.08, 0.07), 0.5), false)

	# --- Plan de travail ---
	_poste(c, "Plan1", 1, "", "Plan de travail", Vector3(-2.125, 0, Z_FOND), 1.25)

	# --- Deux cuisinières avec poêle ---
	for i in 2:
		var x := -1.225 + i * 0.55
		var feu := _poste(c, "Cuisiniere%d" % (i + 1), 3, "", "Cuisinière", Vector3(x, 0, Z_FOND), 0.55, 0.7, false)
		(feu.get_node("Collision").shape as BoxShape3D).size = Vector3(0.55, 0.86, 0.7)
		feu.get_node("Collision").position.y = 0.43
		_modele(feu, "Four", "electric_stove", Vector3(0, 0, -0.03))
		_modele(feu, "Poele", "brass_pan_01", Vector3(0, 0.865, -0.05), 180, 1.25)
		feu.get_node("Point").position = Vector3(0, 0.885, -0.05)
	# Hotte au-dessus des cuisinières
	_boite(c, "Hotte", Vector3(-0.95, 2.3, MUR_FOND + 0.35), Vector3(1.4, 0.35, 0.7), inox, false)
	_boite(c, "HotteConduit", Vector3(-0.95, 2.85, MUR_FOND + 0.2), Vector3(0.5, 0.8, 0.35), inox, false)
	_lumiere(c, "LumiereHotte", Vector3(-0.95, 2.05, MUR_FOND + 0.4), 0.3, 2.0, false)

	# --- Plan de travail (assemblage) ---
	_poste(c, "Plan2", 1, "", "Plan de travail", Vector3(0.15, 0, Z_FOND), 1.1)

	# --- Pile d'assiettes ---
	var assiettes := _poste(c, "Assiettes", 0, "assiette", "Assiettes", Vector3(1.25, 0, Z_FOND), 1.1)
	for i in 6:
		var a := Item.visuel("assiette")
		a.name = "Assiette%d" % i
		assiettes.add_child(a)
		a.position = Vector3(0, H + i * 0.02, 0)
		_own_tout(a)

	# --- Croissants ---
	var croissants := _poste(c, "Croissants", 0, "croissant", "Croissants", Vector3(2.35, 0, Z_FOND), 1.1)
	_modele(croissants, "Plateau", "carved_wooden_plate", Vector3(0, H, 0), 0, 1.4)
	_modele(croissants, "Croissant1", "croissant", Vector3(-0.05, H + 0.03, -0.04), 20)
	_modele(croissants, "Croissant2", "croissant", Vector3(0.05, H + 0.03, 0.06), -15)

	# --- Gâteaux ---
	var gateaux := _poste(c, "Gateaux", 0, "gateau", "Gâteaux", Vector3(3.45, 0, Z_FOND), 1.1)
	_modele(gateaux, "Plateau", "carved_wooden_plate", Vector3(0, H, 0), 0, 1.4)
	_modele(gateaux, "Gateau", "strawberry_chocolate_cake", Vector3(0, H + 0.03, 0))

	# --- Plan de travail ---
	var plan3 := _poste(c, "Plan3", 1, "", "Plan de travail", Vector3(4.5, 0, Z_FOND), 1.0)
	_modele(plan3, "Cocotte", "pot_enamel_01", Vector3(0.3, H, -0.15), 30)

	# --- Poubelle ---
	var poub := _poste(c, "Poubelle", 4, "", "Poubelle", Vector3(6.0, 0, -5.62), 1.85, 0.56, false)
	poub.get_node("Collision").position = Vector3(-0.09, 0.45, 0)
	_modele(poub, "Poubelles", "metal_trash_can", Vector3(0, 0, 0))

	# --- Panneaux au-dessus des postes ---
	var panneaux := [["VIANDE", -6.5], ["PAIN", -5.5], ["OIGNONS", -4.4], ["DÉCOUPE", -3.3], ["CUISSON", -0.95], ["ASSIETTES", 1.25], ["CROISSANTS", 2.35], ["GÂTEAUX", 3.45], ["POUBELLE", 6.0]]
	for p in panneaux:
		var y := 2.35 if p[0] != "CUISSON" else 2.62
		if p[0] == "VIANDE":
			y = 2.25
		_panneau(c, p[0], Vector3(p[1], y, MUR_FOND + 0.02), 0, 44)

	# --- Comptoir du passe (entre cuisine et salle) ---
	var passe: Node3D = _noeud(c, Node3D.new(), "Passe")
	for i in 6:
		var x := -6.25 + i * 1.5
		_poste(passe, "Passe%d" % (i + 1), 1, "", "Comptoir", Vector3(x, 0, Z_PASSE), 1.5, 0.6)
	_modele(passe, "Citrons", "wooden_bowl_01", Vector3(-6.4, H, Z_PASSE - 0.1))
	for i in 3:
		_modele(passe, "Citron%d" % i, "lemon", Vector3(-6.4 + (i - 1) * 0.06, H + 0.07, Z_PASSE - 0.1 + (i % 2) * 0.04), i * 40)
	_modele(passe, "Pichet", "jug_01", Vector3(1.6, H, Z_PASSE - 0.1), -30)
	# Bar avec la caisse enregistreuse
	var bar: Node3D = _noeud(c, Node3D.new(), "Bar", Vector3(5.5, 0, Z_PASSE))
	_meuble(bar, 3.0, 0.6)
	var bar_col := StaticBody3D.new()
	_noeud(c, bar_col, "BarCollision", Vector3(5.5, H / 2, Z_PASSE))
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(3.0, H, 0.6)
	cs.shape = sh
	_noeud(bar_col, cs, "Collision")
	_modele(c, "Caisse", "CashRegister_01", Vector3(5.0, H, Z_PASSE), 180, 0.8)
	_modele(c, "Bouteilles", "wine_bottles_01", Vector3(6.3, H, Z_PASSE - 0.05), 0, 0.9)

	# --- Étagère et lumières de la cuisine ---
	_modele(c, "Etagere", "steel_frame_shelves_01", Vector3(-6.75, 0, -3.4), 90, 0.1)
	for i in 3:
		_modele(c, "Lampe%d" % i, "hanging_industrial_lamp", Vector3(-4.5 + i * 4.0, 3.2, -3.9))
		_lumiere(c, "Lumiere%d" % i, Vector3(-4.5 + i * 4.0, 1.75, -3.9), 0.9, 6.0)


func _salle() -> void:
	var s: Node3D = _noeud(racine, Node3D.new(), "Salle")
	var tables := [Vector2(-5.2, 1.0), Vector2(-2.4, 1.0), Vector2(0.4, 1.0), Vector2(-5.2, 4.0), Vector2(-2.4, 4.0), Vector2(0.4, 4.0)]
	for i in tables.size():
		var t: Vector2 = tables[i]
		var table: Node3D = _noeud(s, Node3D.new(), "Table%d" % (i + 1), Vector3(t.x, 0, t.y))
		_modele(table, "Modele", "wooden_table_02", Vector3.ZERO, 90)
		var col := StaticBody3D.new()
		_noeud(table, col, "Collision", Vector3(0, 0.4, 0))
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(0.72, 0.8, 1.13)
		cs.shape = sh
		_noeud(col, cs, "Forme")
		for cote in [-1, 1]:
			var siege := Marker3D.new()
			_noeud(table, siege, "Siege" + ("Est" if cote > 0 else "Ouest"), Vector3(0.66 * cote, 0, 0))
			siege.rotation_degrees.y = 90 * cote   # regarde vers la table
			siege.add_to_group("siege", true)
			siege.set_meta("assiette", Vector3(t.x + 0.22 * cote, 0.8, t.y))
			_modele(table, "Chaise" + ("Est" if cote > 0 else "Ouest"), "dining_chair_02", Vector3(0.7 * cote, 0, 0), -90 * cote)
		_modele(table, "Lampe", "hanging_industrial_lamp", Vector3(0, 3.2, 0))
		_lumiere(table, "Lumiere", Vector3(0, 1.75, 0), 1.0, 4.5, false)

	# Décoration
	_modele(s, "Plante1", "potted_plant_01", Vector3(-6.5, 0, 5.4))
	_modele(s, "Plante2", "potted_plant_01", Vector3(6.5, 0, -0.9), 120)
	_modele(s, "Plante3", "potted_plant_01", Vector3(3.9, 0, 5.5), 60)
	_modele(s, "Horloge", "wall_clock", Vector3(-6.99, 2.3, 2.5), 90, 1.4)
	_modele(s, "Ardoise", "standing_chalkboard_01", Vector3(6.4, 0, 4.6), -110)
	# Grand menu au mur
	_boite(s, "TableauMenu", Vector3(6.97, 1.85, 2.0), Vector3(0.04, 1.2, 1.8), _couleur(Color(0.1, 0.16, 0.12), 0.9), false)
	_panneau(s, "MENU\n\nBurger ........... 8 €\nBurger aux oignons .. 12 €\nCroissant ........ 4 €\nGâteau ........... 7 €", Vector3(6.94, 1.85, 2.0), -90, 34)

	# Points de passage des clients
	var pts: Node3D = _noeud(racine, Node3D.new(), "Points")
	_noeud(pts, Marker3D.new(), "Entree", Vector3(5.5, 0, 8.5))
	_noeud(pts, Marker3D.new(), "Porte", Vector3(5.5, 0, 5.3))
	_noeud(pts, Marker3D.new(), "Allee", Vector3(0, 0, 2.5))


func _joueur() -> void:
	var j := CharacterBody3D.new()
	j.set_script(load("res://scripts/player.gd"))
	_noeud(racine, j, "Joueur", Vector3(0, 0.9, -3.4))
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.7
	cs.shape = cap
	_noeud(j, cs, "Collision")
	var tete: Node3D = _noeud(j, Node3D.new(), "Tete", Vector3(0, 0.7, 0))
	var cam := Camera3D.new()
	cam.fov = 72
	cam.near = 0.03
	cam.current = true
	_noeud(tete, cam, "Camera3D")
