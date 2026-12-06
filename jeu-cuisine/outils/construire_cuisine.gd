extends SceneTree
## Outil : construit la cuisine et l'enregistre dans res://scenes/cuisine.tscn.
## (godot --headless --path . -s outils/construire_cuisine.gd)
## Ensuite tout se modifie dans l'éditeur Godot.

const C := "res://assets/cuisine/%s.glb"
const H := 0.9          # hauteur des plans de travail
const L := 5.0          # demi-largeur de la pièce (x de -5 à 5)
const P := 4.0          # demi-profondeur (z de -4 à 4)
const HP := 3.0         # hauteur sous plafond

var racine: Node3D
var s_station: Script = load("res://scripts/station.gd")
var s_modele: Script = load("res://scripts/modele3d.gd")
var s_item: Script = load("res://scripts/item.gd")
var inox: StandardMaterial3D
var inox_fonce: StandardMaterial3D


func _initialize() -> void:
	racine = Node3D.new()
	racine.name = "Cuisine"
	racine.set_script(load("res://scripts/cuisine.gd"))
	inox = _mat(Color(0.8, 0.81, 0.82), 0.28, 0.95)
	inox_fonce = _mat(Color(0.74, 0.75, 0.77), 0.4, 0.85)
	_environnement()
	_piece()
	_ligne_cuisson()
	_garde_manger()
	_ilot()
	_equipements()
	_deco()
	_passe_et_porte()
	_lumieres()
	_joueur()
	var ps := PackedScene.new()
	var err := ps.pack(racine)
	if err == OK:
		err = ResourceSaver.save(ps, "res://scenes/cuisine.tscn")
	print("Scène enregistrée : ", error_string(err))
	racine.free()
	quit()


# ---------- Outils ----------

func _n(parent: Node, n: Node, nom: String, pos := Vector3.ZERO, rot_y := 0.0) -> Node:
	n.name = nom
	parent.add_child(n)
	if n is Node3D:
		n.position = pos
		n.rotation_degrees.y = rot_y
	n.owner = racine
	return n


func _mat(c: Color, rugo := 0.8, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rugo
	m.metallic = metal
	return m


func _tex(nom: String, echelle: float, teinte := Color.WHITE) -> ORMMaterial3D:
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
	return m


func _boite(parent: Node, nom: String, pos: Vector3, taille: Vector3, mat: Material, collision := true) -> Node3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = taille
	mi.mesh = bm
	mi.material_override = mat
	if not collision:
		return _n(parent, mi, nom, pos)
	var sb: StaticBody3D = _n(parent, StaticBody3D.new(), nom, pos)
	_n(sb, mi, "Mesh")
	_forme(sb, Vector3.ZERO, taille)
	return sb


func _forme(sb: Node, pos: Vector3, taille: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = taille
	cs.shape = sh
	_n(sb, cs, "Collision", pos)


## Un modèle téléchargé (Modele3D), à la bonne taille.
func _modele(parent: Node, nom: String, fichier: String, pos: Vector3, rot_y := 0.0,
		hauteur := 0.0, largeur := 0.0, pieces := [], correction := Vector3.ZERO) -> Node3D:
	var m := Node3D.new()
	m.set_script(s_modele)
	m.set("fichier", C % fichier)
	m.set("pieces", PackedStringArray(pieces))
	m.set("hauteur", hauteur)
	m.set("largeur", largeur)
	m.set("correction", correction)
	return _n(parent, m, nom, pos, rot_y)


func _item(parent: Node, k: String, pos: Vector3, rot_y := 0.0) -> void:
	var it := Node3D.new()
	it.set_script(s_item)
	it.set("kind", k)
	_n(parent, it, "Deco_" + k, pos, rot_y)


func _station(parent: Node, nom_noeud: String, type: int, produit: String, nom: String,
		pos: Vector3, taille: Vector3, rot_y := 0.0, point := Vector3(0, H, 0)) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.set_script(s_station)
	_n(parent, sb, nom_noeud, pos, rot_y)
	sb.set("type", type)
	sb.set("produit", produit)
	sb.set("nom", nom)
	_forme(sb, Vector3(0, taille.y / 2, 0), taille)
	_n(sb, Marker3D.new(), "Point", point)
	return sb


## Meuble inox : caisson, plan de travail, plinthe et poignées.
func _carrelage(c: Color, taille: float, joint: Color, rugo: float, variation := 0.04, marbrure := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/carrelage.gdshader")
	m.set_shader_parameter("couleur", c)
	m.set_shader_parameter("couleur_joint", joint)
	m.set_shader_parameter("taille", taille)
	m.set_shader_parameter("rugosite", rugo)
	m.set_shader_parameter("variation", variation)
	m.set_shader_parameter("marbrure", marbrure)
	return m


## Table inox de cuisine pro : plateau, pieds carrés, étagère-grille en bas.
func _meuble_inox(parent: Node, largeur: float, prof: float, dosseret := true) -> void:
	_boite(parent, "Plateau", Vector3(0, H - 0.02, 0), Vector3(largeur, 0.04, prof), inox, false)
	_boite(parent, "Ceinture", Vector3(0, H - 0.07, 0), Vector3(largeur - 0.08, 0.06, prof - 0.08), inox_fonce, false)
	if dosseret:
		_boite(parent, "Dosseret", Vector3(0, H + 0.05, -prof / 2 + 0.01), Vector3(largeur, 0.1, 0.02), inox, false)
	var px := largeur / 2 - 0.04
	var pz := prof / 2 - 0.04
	for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		_boite(parent, "Pied", Vector3(c.x * px, (H - 0.04) / 2, c.y * pz), Vector3(0.04, H - 0.04, 0.04), inox_fonce, false)
		_boite(parent, "Patin", Vector3(c.x * px, 0.01, c.y * pz), Vector3(0.05, 0.02, 0.05), _mat(Color(0.1, 0.1, 0.1), 0.6), false)
	# Étagère-grille du bas : cadre + barreaux
	var y := 0.2
	for sz in [-1, 1]:
		_boite(parent, "Longeron", Vector3(0, y, sz * pz), Vector3(largeur - 0.08, 0.03, 0.025), inox_fonce, false)
	for sx in [-1, 1]:
		_boite(parent, "Traverse", Vector3(sx * px, y, 0), Vector3(0.025, 0.03, prof - 0.08), inox_fonce, false)
	var nb := int((largeur - 0.1) / 0.045)
	for i in nb:
		var x: float = -largeur / 2 + 0.07 + i * (largeur - 0.14) / maxi(1, nb - 1)
		_boite(parent, "Barreau%d" % i, Vector3(x, y + 0.015, 0), Vector3(0.012, 0.012, prof - 0.08), inox, false)


## Étagère murale inox à 4 niveaux, garnie.
func _etagere(parent: Node, nom: String, pos: Vector3, rot_y: float, largeur := 1.2, prof := 0.45) -> void:
	var e: Node3D = _n(parent, StaticBody3D.new(), nom, pos, rot_y)
	_forme(e, Vector3(0, 0.9, 0), Vector3(largeur, 1.8, prof))
	for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		_boite(e, "Montant", Vector3(c.x * (largeur / 2 - 0.02), 0.9, c.y * (prof / 2 - 0.02)), Vector3(0.03, 1.8, 0.03), inox_fonce, false)
	var niveaux := [0.15, 0.6, 1.05, 1.5]
	for n in niveaux.size():
		_boite(e, "Niveau%d" % n, Vector3(0, niveaux[n], 0), Vector3(largeur, 0.025, prof), inox, false)
	# Garniture : piles d'assiettes, casseroles, nourriture
	for k in 3:
		for h in 5:
			_modele(e, "Assiette%d_%d" % [k, h], "kitset", Vector3(-0.35 + k * 0.32, 1.515 + h * 0.012, 0), 0, 0.0, 0.26, ["SM_Plate_01_Dishes"])
	_modele(e, "Faitout1", "kitset", Vector3(-0.3, 1.065, 0), 0, 0.0, 0.34, ["SM_Pot_02_Coockware_0"])
	_modele(e, "Faitout2", "kitset", Vector3(0.25, 1.065, 0), 30, 0.0, 0.34, ["SM_Pot_02_Coockware_0"])
	var aliments := [["Loaf of Bread", 0.32], ["Half Cheese Wheel", 0.24], ["Russet Potato", 0.1], ["Potato", 0.08], ["Mandarin", 0.08], ["Red Pepper", 0.07]]
	for i in aliments.size():
		_modele(e, "Aliment%d" % i, "nourriture", Vector3(-0.4 + (i % 3) * 0.38, 0.615 if i < 3 else 0.165, 0.02 * (i % 2)), i * 35, 0.0, aliments[i][1], [aliments[i][0]])


# ---------- Construction ----------

func _environnement() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.02, 0.025)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.95, 0.96, 1.0)
	env.ambient_light_energy = 0.3
	env.reflected_light_source = Environment.REFLECTION_SOURCE_BG
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.ssao_enabled = true
	env.ssao_radius = 0.6
	env.ssao_intensity = 1.4
	env.ssil_enabled = true
	env.ssr_enabled = true
	env.ssr_max_steps = 48
	env.glow_enabled = true
	env.glow_intensity = 0.3
	env.glow_hdr_threshold = 1.2
	var we := WorldEnvironment.new()
	we.environment = env
	_n(racine, we, "WorldEnvironment")
	# Sonde de reflets pour que l'inox reflète la cuisine.
	var rp := ReflectionProbe.new()
	rp.size = Vector3(2 * L, HP, 2 * P)
	rp.box_projection = true
	rp.enable_shadows = true
	rp.update_mode = ReflectionProbe.UPDATE_ONCE
	rp.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	_n(racine, rp, "Reflets", Vector3(0, HP / 2, 0))


func _piece() -> void:
	var b: Node3D = _n(racine, Node3D.new(), "Piece")
	var mur := _carrelage(Color(0.93, 0.93, 0.92), 0.3, Color(0.6, 0.6, 0.6), 0.15, 0.03)
	var plafond := _mat(Color(0.13, 0.09, 0.06), 0.85)
	_boite(b, "Sol", Vector3(0, -0.05, 0), Vector3(2 * L, 0.1, 2 * P), _carrelage(Color(0.3, 0.31, 0.32), 0.6, Color(0.55, 0.55, 0.55), 0.3, 0.05, 0.12))
	var bois := _tex("kitchen_wood", 1.0, Color(0.35, 0.25, 0.18))
	for i in 8:
		_boite(b, "Poutre%d" % i, Vector3(-L + 0.6 + i * 1.25, HP - 0.1, 0), Vector3(0.16, 0.2, 2 * P), bois, false)
	for z in [-2.0, 2.0]:
		_boite(b, "Solive%.0f" % z, Vector3(0, HP - 0.25, z), Vector3(2 * L, 0.12, 0.2), bois, false)
	_boite(b, "Plafond", Vector3(0, HP + 0.05, 0), Vector3(2 * L + 0.4, 0.1, 2 * P + 0.4), plafond)
	_boite(b, "MurFond", Vector3(0, HP / 2, -P - 0.1), Vector3(2 * L + 0.4, HP, 0.2), mur)
	_boite(b, "MurGauche", Vector3(-L - 0.1, HP / 2, 0), Vector3(0.2, HP, 2 * P), mur)
	_boite(b, "MurDroit", Vector3(L + 0.1, HP / 2, 0), Vector3(0.2, HP, 2 * P), mur)
	# Mur de devant avec l'ouverture de la porte (x de 1.75 à 3.85, hauteur 2.3)
	_boite(b, "MurDevantG", Vector3((-L + 1.75) / 2, HP / 2, P + 0.1), Vector3(L + 1.75, HP, 0.2), mur)
	_boite(b, "MurDevantD", Vector3((3.85 + L) / 2, HP / 2, P + 0.1), Vector3(L - 3.85, HP, 0.2), mur)
	_boite(b, "Linteau", Vector3(2.8, 2.65, P + 0.1), Vector3(2.1, 0.7, 0.2), mur)
	# Crédence carrelée derrière la ligne de cuisson et le garde-manger
	# Plinthe murale
	for m in [["PlintheFond", Vector3(0, 0.05, -P + 0.01), Vector3(2 * L, 0.1, 0.02)], ["PlintheD", Vector3(L - 0.01, 0.05, 0), Vector3(0.02, 0.1, 2 * P)]]:
		_boite(b, m[0], m[1], m[2], inox_fonce, false)
	# Couloir sombre derrière la porte (la salle viendra plus tard)
	_boite(b, "CouloirSol", Vector3(2.8, -0.05, P + 1.0), Vector3(2.4, 0.1, 1.8), _mat(Color(0.25, 0.22, 0.2), 0.6))
	_boite(b, "CouloirFond", Vector3(2.8, HP / 2, P + 1.9), Vector3(2.4, HP, 0.2), _mat(Color(0.15, 0.13, 0.12), 0.9))
	_boite(b, "CouloirG", Vector3(1.6, HP / 2, P + 1.0), Vector3(0.2, HP, 1.8), _mat(Color(0.15, 0.13, 0.12), 0.9))
	_boite(b, "CouloirD", Vector3(4.0, HP / 2, P + 1.0), Vector3(0.2, HP, 1.8), _mat(Color(0.15, 0.13, 0.12), 0.9))
	var bloc := StaticBody3D.new()
	_n(b, bloc, "BarriereSalle", Vector3(2.8, 1.0, P + 0.7))
	_forme(bloc, Vector3.ZERO, Vector3(2.1, 2.0, 0.1))
	var panneau := Label3D.new()
	panneau.text = "SALLE\n(bientôt)"
	panneau.font_size = 48
	panneau.pixel_size = 0.004
	panneau.modulate = Color(1, 1, 1, 0.6)
	_n(b, panneau, "PanneauSalle", Vector3(2.8, 1.6, P + 1.79), 180)


func _ligne_cuisson() -> void:
	var c: Node3D = _n(racine, Node3D.new(), "LigneCuisson")
	var z := -P + 0.38
	# Friteuse pro sur un meuble inox
	var m1: Node3D = _boite(c, "MeubleFriteuse", Vector3(-4.3, 0, z), Vector3(1.4, 0.01, 0.76), inox, false)
	m1.position.y = 0
	_meuble_inox(m1, 1.4, 0.76)
	var col := StaticBody3D.new()
	_n(c, col, "MeubleFriteuseCol", Vector3(-4.3, H / 2, z))
	_forme(col, Vector3.ZERO, Vector3(1.4, H, 0.76))
	_modele(c, "Friteuse", "friteuse", Vector3(-4.3, H, z), 0, 0.0, 0.6)
	# Piano de cuisson 6 feux avec deux poêles (postes de cuisson)
	_modele(c, "Piano", "piano", Vector3(-2.5, 0, z + 0.05), 0, 0.92)
	var piano_col := StaticBody3D.new()
	_n(c, piano_col, "PianoCol", Vector3(-2.5, 0.46, z))
	_forme(piano_col, Vector3.ZERO, Vector3(1.4, 0.92, 0.76))
	for i in 2:
		var x := -2.85 + i * 0.7
		var feu := _station(c, "Cuisson%d" % (i + 1), 3, "", "Poêle", Vector3(x, 0.93, z + 0.05), Vector3(0.6, 0.12, 0.6), 0, Vector3(0, 0.03, 0))
		_modele(feu, "Poele", "kitset", Vector3(0, -0.01, 0), 0, 0.0, 0.52, ["SM_Pan_02_Coockware_0"])
	_modele(c, "Hotte", "hotte", Vector3(-2.5, 1.95, z - 0.08), 0, 0.0, 1.6)
	# Plans de travail inox
	for d in [["Plan1", -0.95, 1.5], ["Plan2", 0.6, 1.6]]:
		var p := _station(c, d[0], 1, "", "Plan de travail", Vector3(d[1], 0, z), Vector3(d[2], H, 0.76))
		_meuble_inox(p, d[2], 0.76)
	_modele(c, "Salamandre", "salamandre", Vector3(-0.95, 1.45, z - 0.05), 0, 0.0, 0.85)
	_boite(c, "ConsoleSalamandre", Vector3(-0.95, 1.43, z - 0.1), Vector3(0.95, 0.03, 0.5), inox)
	_modele(c, "Casserole", "kitset", Vector3(1.05, H, z - 0.1), 20, 0.0, 0.32, ["SM_Pot_02_Coockware_0"])
	# Évier inox
	var ev: Node3D = _n(c, Node3D.new(), "Evier", Vector3(2.15, 0, z))
	_meuble_inox(ev, 1.5, 0.76)
	_modele(ev, "Bac", "evier2", Vector3(0, H - 0.17, 0.02), 0, 0.0, 1.0)
	var evc := StaticBody3D.new()
	_n(ev, evc, "Col", Vector3(0, H / 2, 0))
	_forme(evc, Vector3.ZERO, Vector3(1.5, H, 0.76))
	# Frigo pro (source de steaks)
	var frigo := _station(c, "Frigo", 0, "steak_cru", "Frigo (steaks)", Vector3(4.15, 0, z + 0.02), Vector3(1.3, 2.0, 0.8), 0, Vector3(0, 1.1, 0.45))
	_modele(frigo, "Modele", "frigo52", Vector3.ZERO, 0, 2.0)


func _equipements() -> void:
	var e: Node3D = _n(racine, Node3D.new(), "Equipements")
	# Four + cuisinière pro contre le mur droit
	_modele(e, "FourCuisiniere", "fourset", Vector3(L - 0.36, 0, -1.4), -90, 0.0, 1.05)
	var fc := StaticBody3D.new()
	_n(e, fc, "FourCol", Vector3(L - 0.36, 0.5, -1.4))
	_forme(fc, Vector3.ZERO, Vector3(0.72, 1.0, 1.1))
	# Plan inox + micro-ondes à côté
	var pm: Node3D = _n(e, Node3D.new(), "PlanMicro", Vector3(L - 0.38, 0, 0.0), -90)
	_meuble_inox(pm, 1.4, 0.76)
	var pmc := StaticBody3D.new()
	_n(pm, pmc, "Col", Vector3(0, H / 2, 0))
	_forme(pmc, Vector3.ZERO, Vector3(1.4, H, 0.76))
	_modele(pm, "MicroOndes", "micro", Vector3(-0.3, H, -0.08), 0, 0.0, 0.52)
	_modele(pm, "Bol", "kpack", Vector3(0.35, H, 0.0), 0, 0.0, 0.26, ["Bowl"])
	_modele(pm, "Fouet", "kpack", Vector3(0.35, H + 0.1, 0.05), 30, 0.0, 0.3, ["Whisk"])
	_etagere(e, "EtagereDroite", Vector3(L - 0.25, 0, 1.4), -90, 1.0)
	_etagere(e, "EtagereGauche", Vector3(-L + 0.25, 0, 2.75), 90, 1.1)
	_modele(e, "PorteCasseroles", "rackpoeles", Vector3(-L + 0.25, 1.75, -0.7), 0, 0.42)
	var lv := StaticBody3D.new()
	_n(e, lv, "LaveVaisselle", Vector3(-4.3, 0, P - 0.45), 180)
	_forme(lv, Vector3(0, 0.75, 0), Vector3(0.95, 1.5, 0.9))
	_modele(lv, "Modele", "lavevaisselle", Vector3.ZERO, 0, 2.2)
	# Cartons de livraison dans le coin
	_modele(e, "Carton1", "carton1", Vector3(L - 0.4, 0, 2.2), 10, 0.5)
	_modele(e, "Carton2", "carton2", Vector3(L - 0.45, 0, 2.85), -5, 0.4)
	_modele(e, "Carton3", "carton2", Vector3(L - 0.42, 0.4, 2.8), 20, 0.35)
	_modele(e, "Journaux", "journaux", Vector3(L - 0.4, 0.5, 2.2), 0, 0.0, 0.3)


## Tous les petits objets qui rendent la cuisine vivante.
func _deco() -> void:
	var d: Node3D = _n(racine, Node3D.new(), "Deco")
	var zf := -P + 0.38
	# Étagère murale au-dessus des plans du fond : épices, sauces
	_boite(d, "EtagereMurale", Vector3(1.4, 1.75, -P + 0.15), Vector3(3.0, 0.03, 0.28), inox, false)
	for x in [0.05, 2.75]:
		_boite(d, "Console", Vector3(x, 1.68, -P + 0.12), Vector3(0.03, 0.14, 0.22), inox_fonce, false)
	for i in 5:
		_modele(d, "Epices%d" % i, "epices", Vector3(0.2 + i * 0.12, 1.765, -P + 0.15), i * 30, 0.12)
	for i in 4:
		_modele(d, "Sauce%d" % i, "condiment", Vector3(1.1 + i * 0.1, 1.765, -P + 0.14), 0, 0.2)
	_modele(d, "Balance", "balance", Vector3(2.1, 1.765, -P + 0.15), 0, 0.28)
	_modele(d, "Toque", "toque", Vector3(2.6, 1.765, -P + 0.15), 20, 0.22)
	# Sur les plans de travail
	_modele(d, "Essuietout", "essuietout", Vector3(1.25, H, zf - 0.2), 0, 0.3)
	_modele(d, "Planche", "planche2", Vector3(-1.4, H, zf - 0.05), 10, 0.0, 0.45)
	_modele(d, "Oeufs", "oeufs", Vector3(-0.55, H, zf - 0.05), -15, 0.0, 0.3)
	_modele(d, "Louche", "louche", Vector3(0.2, H, zf + 0.05), 60, 0.0, 0.35)
	_modele(d, "Huile", "huile20l", Vector3(-3.4, 0, zf + 0.1), 20, 0.42)
	_modele(d, "Challah", "challah", Vector3(L - 0.4, H, 0.45), 30, 0.0, 0.32)
	_modele(d, "Ailes", "ailes", Vector3(-0.35, H, P - 0.4), 0, 0.0, 0.26)
	_modele(d, "Salade", "cuisine211209", Vector3(-L + 0.45, H, -0.1), 0, 0.0, 0.2)
	# Woks posés sur le porte-casseroles
	for i in 2:
		_modele(d, "Wok%d" % i, "wok", Vector3(-L + 0.25, 1.95, -1.2 + i * 0.6), 90, 0.0, 0.45)
	# Cagettes de légumes
	_modele(d, "Cagettes", "cagette", Vector3(L - 0.3, 0.17, 1.4), 90, 0.0, 0.8)
	_modele(d, "Cagette", "cagette2", Vector3(-L + 0.35, 0, 1.85), 90, 0.0, 0.55)
	for i in 3:
		_modele(d, "Aubergine%d" % i, "aubergine", Vector3(-L + 0.3 + i * 0.05, 0.14, 1.75 + i * 0.08), 90 + i * 25, 0.0, 0.2)
	_modele(d, "Eau", "bouteilles", Vector3(-L + 0.35, 0.62, 2.75), 90, 0.0, 0.4)
	# Murs : horloge, extincteur, boîtier électrique
	_modele(d, "Horloge", "horloge", Vector3(-L + 0.03, 2.2, -1.6), 90, 0.0, 0.4)
	_modele(d, "Extincteur", "extincteur", Vector3(1.55, 0, P - 0.15), 180, 0.55)
	_modele(d, "BoitierElec", "boitierelec", Vector3(-L + 0.1, 1.2, 3.6), 90, 0.6)
	_modele(d, "Seau", "seau", Vector3(L - 0.5, 0, 3.45), -30, 0.0, 0.55)


func _garde_manger() -> void:
	var g: Node3D = _n(racine, Node3D.new(), "GardeManger")
	var x := -L + 0.38
	var liste := [["Pain", "pain", "Pains à burger"], ["Fromage", "fromage", "Cheddar"], ["Salade", "salade", "Salade"], ["Tomate", "tomate", "Tomates"], ["Oignons", "oignon", "Oignons"]]
	for i in liste.size():
		var z := -2.4 + i * 0.85
		var s := _station(g, liste[i][0], 0, liste[i][1], liste[i][2], Vector3(x, 0, z), Vector3(0.76, H, 0.85), 90)
		_meuble_inox(s, 0.85, 0.76)
		_modele(s, "Bac", "kitset", Vector3(0, H, 0), 0, 0.0, 0.55, ["SM_DishTray_03_Trays_0"])
		for k in 3:
			_item(s, liste[i][1], Vector3(-0.12 + k * 0.12, H + 0.01, 0.03 * (k % 2)), k * 40)
		var t := Label3D.new()
		t.text = liste[i][2].to_upper()
		t.font_size = 28
		t.pixel_size = 0.003
		t.modulate = Color(0.15, 0.15, 0.17)
		t.outline_size = 0
		_n(s, t, "Etiquette", Vector3(0, 1.55, -0.37))
	# Planche murale avec ustensiles
	_modele(g, "Ustensiles", "kitset", Vector3(-L + 0.2, 1.55, 1.6), 90, 0.0, 0.5, ["SM_Ladle", "SM_Spatula", "SM_BigSpoon"])


func _ilot() -> void:
	var i: Node3D = _n(racine, Node3D.new(), "Ilot")
	var z := 0.0
	var postes := [["Decoupe1", 2, -1.2], ["Decoupe2", 2, -0.4], ["PlanIlot", 1, 0.4], ["Assiettes", 0, 1.2]]
	for p in postes:
		var nom := "Planche à découper" if p[1] == 2 else ("Assiettes" if p[1] == 0 else "Plan de travail")
		var s := _station(i, p[0], p[1], "assiette" if p[1] == 0 else "", nom, Vector3(p[2], 0, z), Vector3(0.8, H, 1.0), 0, Vector3(0, H + 0.012, 0.12))
		_meuble_inox(s, 0.8, 1.0, false)
		if p[0] in ["Decoupe2", "PlanIlot"]:
			_modele(s, "Faitout", "kitset", Vector3(0, 0.22, 0.15), 15, 0.0, 0.4, ["SM_Pot_02_Coockware_0"])
		if p[1] == 2:
			_modele(s, "Planche", "kitset", Vector3(0, H, 0.1), 0, 0.0, 0.5, ["SM_CuttingBoard_Small_Trays_0"])
			var cout := _modele(s, "Couteau", "couteau", Vector3(0.23, H + 0.012, 0.05), 0, 0.0, 0.0, [], Vector3(0, 0, 90))
			cout.rotation_degrees = Vector3(0, 0, -90)
			cout.scale = Vector3.ONE * 0.72
		elif p[1] == 0:
			for k in 6:
				var a := Node3D.new()
				a.set_script(s_item)
				a.set("kind", "assiette")
				_n(s, a, "Pile%d" % k, Vector3(0, H + k * 0.014, -0.15))
	# Rail à tickets et terminal de paiement au passe : voir _passe_et_porte


func _passe_et_porte() -> void:
	var pa: Node3D = _n(racine, Node3D.new(), "Passe")
	var z := P - 0.38
	var serv := _station(pa, "Envoi", 5, "", "Passe", Vector3(0.4, 0, z), Vector3(2.0, H, 0.76), 0, Vector3(0, H, -0.05))
	_meuble_inox(serv, 2.0, 0.76)
	_boite(serv, "BandeChauffante", Vector3(0, 1.6, 0.1), Vector3(1.9, 0.06, 0.3), inox, false)
	var lc := SpotLight3D.new()
	lc.light_color = Color(1.0, 0.6, 0.35)
	lc.light_energy = 2.0
	lc.spot_range = 1.2
	lc.spot_angle = 50
	_n(serv, lc, "LumiereChauffante", Vector3(0, 1.55, 0.05))
	lc.rotation_degrees.x = -90
	var p2 := _station(pa, "PlanPasse", 1, "", "Plan de travail", Vector3(-1.4, 0, z), Vector3(1.4, H, 0.76))
	_meuble_inox(p2, 1.4, 0.76)
	_modele(pa, "Sauces", "sauces", Vector3(-1.05, H, z - 0.05), 90, 0.0, 0.0, [], Vector3.ZERO)
	_modele(pa, "Caisse", "caisse", Vector3(-1.75, H, z - 0.05), 160, 0.0, 0.45)
	_modele(pa, "Terminal", "pos", Vector3(1.2, H, z + 0.1), 180, 0.14)
	# Poubelle à pédale
	var pb := _station(pa, "Poubelle", 4, "", "Poubelle", Vector3(-3.2, 0, z), Vector3(0.45, 0.7, 0.45))
	_modele(pb, "Modele", "poubelle", Vector3.ZERO, 180, 0.65)
	# Rail à tickets (le texte est mis à jour par le jeu)
	_modele(racine, "EcranCommandes", "tv", Vector3(0.4, 1.75, P - 0.04), 180, 0.0, 1.3)
	var tk := Label3D.new()
	tk.font_size = 30
	tk.pixel_size = 0.0032
	tk.modulate = Color(0.85, 1.0, 0.9)
	tk.outline_size = 0
	tk.shaded = false
	tk.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_n(racine, tk, "Tickets", Vector3(0.4, 2.08, P - 0.08), 180)
	# Porte battante double vers la salle
	var porte: Node3D = _n(racine, Node3D.new(), "Porte", Vector3(2.8, 0, P + 0.1))
	porte.set_script(load("res://scripts/porte.gd"))
	_modele(porte, "Cadre", "porte", Vector3.ZERO, 0, 2.45, 0.0, ["Doorframe", "DoorBordure"])
	for cote in [-1, 1]:
		var bat: Node3D = _n(porte, Node3D.new(), "BattantGauche" if cote < 0 else "BattantDroit", Vector3(cote * 1.0, 0, 0))
		_modele(bat, "Feuille", "porte", Vector3(-cote * 1.0, 0, 0), 0, 2.45, 0.0, ["Door_Door", "Window frame", "Handel", "Doorglasses", "DoorHolder"])


func _lumieres() -> void:
	var l: Node3D = _n(racine, Node3D.new(), "Lumieres")
	var led := _mat(Color(1, 1, 1))
	led.emission_enabled = true
	led.emission = Color(1, 0.98, 0.95)
	led.emission_energy_multiplier = 3.0
	# Dalles LED encastrées au plafond
	var k := 0
	for x in [-3.2, 0.0, 3.2]:
		for z in [-2.6, 1.0]:
			var r: Node3D = _n(l, Node3D.new(), "Reglette%d" % k, Vector3(x, 2.55, z))
			_boite(r, "Boitier", Vector3(0, 0.03, 0), Vector3(1.4, 0.07, 0.26), _mat(Color(0.25, 0.26, 0.27), 0.4, 0.6), false)
			for t in 3:
				_boite(r, "Tube%d" % t, Vector3(0, -0.015, -0.07 + t * 0.07), Vector3(1.3, 0.025, 0.025), led, false)
			for cx in [-0.55, 0.55]:
				_boite(r, "Cable", Vector3(cx, (HP - 2.55) / 2, 0), Vector3(0.006, HP - 2.55, 0.006), _mat(Color(0.05, 0.05, 0.05)), false)
			var o := OmniLight3D.new()
			o.light_color = Color(1, 0.97, 0.93)
			o.light_energy = 1.3
			o.omni_range = 5.5
			o.shadow_enabled = k % 2 == 0
			_n(l, o, "Lumiere%d" % k, Vector3(x, 2.4, z))
			k += 1
	# Suspension linéaire au-dessus de l'îlot
	var s := SpotLight3D.new()
	s.light_energy = 2.5
	s.spot_range = 3.0
	s.spot_angle = 60
	s.shadow_enabled = true
	_n(l, s, "LumiereIlot", Vector3(0, HP - 1.15, 0))
	s.rotation_degrees.x = -90
	# Suspensions modernes au-dessus du passe
	_modele(l, "SuspensionPasse", "lampe_aim", Vector3(0.4, HP, P - 0.6), 0, 1.1)


func _joueur() -> void:
	var j := CharacterBody3D.new()
	j.set_script(load("res://scripts/player.gd"))
	_n(racine, j, "Joueur", Vector3(0.4, 0.9, 1.6), 0)
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.28
	cap.height = 1.7
	cs.shape = cap
	_n(j, cs, "Collision")
	var tete: Node3D = _n(j, Node3D.new(), "Tete", Vector3(0, 0.7, 0))
	var cam := Camera3D.new()
	cam.fov = 75
	cam.near = 0.03
	cam.current = true
	_n(tete, cam, "Camera3D")
