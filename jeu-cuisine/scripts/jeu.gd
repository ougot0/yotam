extends Node3D
## Le chef d'orchestre du jeu : fait venir les clients, compte l'argent,
## gère la durée du service et affiche l'interface.

## Les plats du menu : ingrédients nécessaires dans l'assiette, et prix.
const RECETTES := {
	"Burger": {"ingredients": ["pain", "steak_cuit"], "prix": 8},
	"Burger aux oignons": {"ingredients": ["pain", "steak_cuit", "oignon_coupe"], "prix": 12},
	"Croissant": {"ingredients": ["croissant"], "prix": 4},
	"Gâteau": {"ingredients": ["gateau"], "prix": 7},
}

@export var duree_service := 240.0   # secondes
@export var clients_max := 4

var argent := 0
var servis := 0
var rates := 0
var temps_restant := 0.0
var fini := false
var _prochain_client := 4.0
var _sieges: Array[Marker3D] = []
var _occupes := {}

# Interface
var _l_argent: Label
var _l_temps: Label
var _l_commandes: Label
var _l_aide: Label
var _l_mains: Label
var _l_message: Label
var _fin: PanelContainer
var _l_fin: Label
var _temps_message := 0.0


func _ready() -> void:
	add_to_group("jeu")
	temps_restant = duree_service
	for s in find_children("*", "Marker3D", true, false):
		if s.is_in_group("siege"):
			_sieges.append(s)
	_creer_interface()
	message("Le service commence ! Les clients vont arriver.", 4.0)


func _process(delta: float) -> void:
	if fini:
		return
	temps_restant -= delta
	_prochain_client -= delta
	if _prochain_client <= 0 and temps_restant > 20:
		_faire_venir_client()
		_prochain_client = randf_range(10.0, 18.0)
	if temps_restant <= 0:
		_fin_du_service()
	_maj_interface(delta)


func _unhandled_input(event: InputEvent) -> void:
	if fini and event is InputEventKey and event.pressed and event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER]:
		get_tree().reload_current_scene()


# ---------- Clients ----------

func _faire_venir_client() -> void:
	var libres := _sieges.filter(func(s): return not _occupes.has(s))
	if libres.is_empty() or _occupes.size() >= clients_max:
		return
	var siege: Marker3D = libres.pick_random()
	_occupes[siege] = true
	var c := Client.new()
	c.commande = RECETTES.keys().pick_random()
	c.siege = siege
	add_child(c)
	var entree: Vector3 = $Points/Entree.global_position
	c.global_position = entree
	c.chemin = _chemin_vers(siege)


func _chemin_vers(siege: Marker3D) -> Array[Vector3]:
	var porte: Vector3 = $Points/Porte.global_position
	var allee_z: float = $Points/Allee.global_position.z
	var p: Vector3 = siege.global_position
	var c: Array[Vector3] = [porte, Vector3(porte.x, 0, allee_z), Vector3(p.x, 0, allee_z), Vector3(p.x, 0, p.z)]
	return c


func chemin_sortie(siege: Marker3D) -> Array[Vector3]:
	var aller := _chemin_vers(siege)
	aller.reverse()
	aller.append($Points/Entree.global_position)
	return aller


func liberer_siege(siege: Marker3D) -> void:
	_occupes.erase(siege)


func plat_correspond(contenu: Array[String], commande: String) -> bool:
	var voulu: Array = RECETTES[commande]["ingredients"].duplicate()
	var donne: Array = contenu.duplicate()
	voulu.sort()
	donne.sort()
	return voulu == donne


func client_servi(c: Client, ratio_patience: float) -> void:
	var prix: int = RECETTES[c.commande]["prix"]
	var pourboire := int(round(prix * 0.5 * ratio_patience))
	argent += prix + pourboire
	servis += 1
	if pourboire > 0:
		message("+%d € (dont %d € de pourboire)" % [prix + pourboire, pourboire])
	else:
		message("+%d €" % prix)


func client_parti_fache(_c: Client) -> void:
	rates += 1
	message("Un client est parti, il a trop attendu !")


func _fin_du_service() -> void:
	fini = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_l_fin.text = "Fin du service !\n\nClients servis : %d\nClients partis fâchés : %d\nArgent gagné : %d €\n\nAppuie sur Entrée pour rejouer" % [servis, rates, argent]
	_fin.visible = true


# ---------- Interface ----------

func message(texte: String, duree := 2.5) -> void:
	if _l_message:
		_l_message.text = texte
		_temps_message = duree


## Appelé par le joueur : texte de ce qu'il vise et de ce qu'il tient.
func afficher_aide(aide: String, mains: String) -> void:
	_l_aide.text = aide
	_l_mains.text = "Dans tes mains : " + mains if mains != "" else "Mains vides"


func _label(parent: Node, taille: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	parent.add_child(l)
	return l


func _creer_interface() -> void:
	var calque := CanvasLayer.new()
	add_child(calque)
	var ecran := Control.new()
	ecran.set_anchors_preset(Control.PRESET_FULL_RECT)
	ecran.mouse_filter = Control.MOUSE_FILTER_IGNORE
	calque.add_child(ecran)

	_l_argent = _label(ecran, 30)
	_l_argent.position = Vector2(20, 14)
	_l_argent.add_theme_color_override("font_color", Color(1, 0.85, 0.3))

	_l_temps = _label(ecran, 26)
	_l_temps.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_l_temps.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_l_temps.offset_left = -200
	_l_temps.offset_right = 200
	_l_temps.offset_top = 14

	_l_commandes = _label(ecran, 18)
	_l_commandes.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_l_commandes.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_l_commandes.offset_left = -360
	_l_commandes.offset_right = -20
	_l_commandes.offset_top = 14
	_l_commandes.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	var viseur := _label(ecran, 26)
	viseur.text = "+"
	viseur.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	viseur.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	viseur.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	viseur.offset_left = -20
	viseur.offset_right = 20
	viseur.offset_top = -20
	viseur.offset_bottom = 20

	_l_aide = _label(ecran, 24)
	_l_aide.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_l_aide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_l_aide.offset_left = -500
	_l_aide.offset_right = 500
	_l_aide.offset_top = 40
	_l_aide.offset_bottom = 80

	_l_message = _label(ecran, 28)
	_l_message.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_l_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_l_message.offset_left = -600
	_l_message.offset_right = 600
	_l_message.offset_top = -160
	_l_message.offset_bottom = -110
	_l_message.add_theme_color_override("font_color", Color(1, 0.95, 0.6))

	_l_mains = _label(ecran, 22)
	_l_mains.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_l_mains.offset_left = 20
	_l_mains.offset_top = -50
	_l_mains.offset_right = 900
	_l_mains.offset_bottom = -16

	var touches := _label(ecran, 16)
	touches.text = "ZQSD : bouger    Souris : regarder    E ou clic : utiliser\nMaj : courir    Échap : libérer la souris"
	touches.position = Vector2(22, 56)
	touches.modulate = Color(1, 1, 1, 0.75)

	_fin = PanelContainer.new()
	_fin.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_fin.offset_left = -300
	_fin.offset_right = 300
	_fin.offset_top = -180
	_fin.offset_bottom = 180
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.08, 0.1, 0.9)
	style.set_corner_radius_all(16)
	style.set_content_margin_all(30)
	_fin.add_theme_stylebox_override("panel", style)
	_fin.visible = false
	ecran.add_child(_fin)
	_l_fin = _label(_fin, 28)
	_l_fin.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_l_fin.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


func _maj_interface(delta: float) -> void:
	_l_argent.text = "%d €" % argent
	var t := maxi(0, int(temps_restant))
	_l_temps.text = "Service : %d:%02d" % [t / 60, t % 60]
	var lignes := ["Commandes :"]
	for c in get_children():
		if c is Client and c.etat == Client.Etat.ATTEND:
			lignes.append("%s  (%d s)" % [c.commande, int(ceil(c.patience))])
	if lignes.size() == 1:
		lignes.append("aucune")
	lignes.append("")
	lignes.append("Menu :")
	for r in RECETTES:
		var ing := []
		for k in RECETTES[r]["ingredients"]:
			ing.append(Item.NOMS[k].to_lower())
		lignes.append("%s (%d €)" % [r, RECETTES[r]["prix"]])
		lignes.append("   = " + " + ".join(ing))
	_l_commandes.text = "\n".join(lignes)
	_temps_message -= delta
	if _temps_message <= 0:
		_l_message.text = ""
