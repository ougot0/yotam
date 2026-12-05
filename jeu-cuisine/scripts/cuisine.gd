extends Node3D
## Le chef d'orchestre de la cuisine : commandes (tickets), argent, chrono, interface.

const RECETTES := {
	"Burger": {"ingredients": ["pain", "steak_cuit"], "prix": 10},
	"Cheeseburger": {"ingredients": ["pain", "steak_cuit", "fromage"], "prix": 12},
	"Burger oignons": {"ingredients": ["pain", "steak_cuit", "oignon_coupe"], "prix": 13},
	"Burger du Chef": {"ingredients": ["pain", "steak_cuit", "fromage", "salade", "tomate", "oignon_coupe"], "prix": 19},
}

@export var duree_service := 300.0
@export var commandes_max := 4
@export var patience := 120.0

var argent := 0
var servis := 0
var rates := 0
var temps_restant := 0.0
var fini := false
var commandes: Array = []   # [{nom, reste}]
var _prochaine := 3.0
var _numero := 0

var _l_argent: Label
var _l_temps: Label
var _l_aide: Label
var _l_mains: Label
var _l_message: Label
var _l_commandes: Label
var _fin: PanelContainer
var _l_fin: Label
var _temps_message := 0.0


func _ready() -> void:
	add_to_group("jeu")
	temps_restant = duree_service
	_interface()
	message("Le service commence ! Regarde les tickets au passe.", 4.0)


func _process(delta: float) -> void:
	if fini:
		return
	temps_restant -= delta
	_prochaine -= delta
	if _prochaine <= 0 and temps_restant > 30 and commandes.size() < commandes_max:
		_numero += 1
		commandes.append({"nom": RECETTES.keys().pick_random(), "reste": patience, "n": _numero})
		_prochaine = randf_range(18.0, 30.0)
		message("Nouvelle commande !")
	for c in commandes.duplicate():
		c["reste"] -= delta
		if c["reste"] <= 0:
			commandes.erase(c)
			rates += 1
			message("Commande n°%d annulée : trop d'attente !" % c["n"])
	if temps_restant <= 0:
		_terminer()
	_maj(delta)


func _unhandled_input(event: InputEvent) -> void:
	if fini and event is InputEventKey and event.pressed and event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER]:
		get_tree().reload_current_scene()


## Appelé par le passe : renvoie true si l'assiette correspond à une commande.
func envoyer(contenu: Array) -> bool:
	for c in commandes:
		var voulu: Array = RECETTES[c["nom"]]["ingredients"].duplicate()
		var donne: Array = contenu.duplicate()
		voulu.sort()
		donne.sort()
		if voulu == donne:
			commandes.erase(c)
			var prix: int = RECETTES[c["nom"]]["prix"]
			var pourboire := int(round(prix * 0.5 * c["reste"] / patience))
			argent += prix + pourboire
			servis += 1
			message("Commande n°%d envoyée : +%d € (pourboire %d €)" % [c["n"], prix + pourboire, pourboire])
			return true
	message("Aucune commande ne correspond à cette assiette.")
	return false


func _terminer() -> void:
	fini = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_l_fin.text = "Fin du service !\n\nPlats envoyés : %d\nCommandes perdues : %d\nArgent gagné : %d €\n\nEntrée pour rejouer" % [servis, rates, argent]
	_fin.visible = true


func message(texte: String, duree := 2.5) -> void:
	if _l_message:
		_l_message.text = texte
		_temps_message = duree


func afficher_aide(aide: String, mains: String) -> void:
	_l_aide.text = aide
	_l_mains.text = "En main : " + mains if mains != "" else ""


func _texte_ticket(c: Dictionary) -> String:
	var ing := []
	for k in RECETTES[c["nom"]]["ingredients"]:
		ing.append(Item.NOMS[k].to_lower())
	return "#%d  %s  (%d s)\n   %s" % [c["n"], c["nom"], int(ceil(c["reste"])), ", ".join(ing)]


func _maj(delta: float) -> void:
	_l_argent.text = "%d €" % argent
	var t := maxi(0, int(temps_restant))
	_l_temps.text = "%d:%02d" % [t / 60, t % 60]
	var lignes := []
	for c in commandes:
		lignes.append(_texte_ticket(c))
	_l_commandes.text = "COMMANDES\n" + ("\n".join(lignes) if lignes.size() > 0 else "aucune pour l'instant")
	var rail := get_node_or_null("Tickets")
	if rail:
		var l2 := []
		for c in commandes:
			l2.append("#%d %s  %ds" % [c["n"], c["nom"], int(ceil(c["reste"]))])
		rail.text = "\n".join(l2)
	_temps_message -= delta
	if _temps_message <= 0:
		_l_message.text = ""


func _label(parent: Node, taille: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 6)
	parent.add_child(l)
	return l


func _interface() -> void:
	var calque := CanvasLayer.new()
	add_child(calque)
	var e := Control.new()
	e.set_anchors_preset(Control.PRESET_FULL_RECT)
	e.mouse_filter = Control.MOUSE_FILTER_IGNORE
	calque.add_child(e)
	_l_argent = _label(e, 30)
	_l_argent.position = Vector2(24, 16)
	_l_argent.add_theme_color_override("font_color", Color(1, 0.85, 0.35))
	_l_temps = _label(e, 26)
	_l_temps.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_l_temps.offset_left = -100
	_l_temps.offset_right = 100
	_l_temps.offset_top = 16
	_l_temps.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_l_commandes = _label(e, 17)
	_l_commandes.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_l_commandes.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_l_commandes.offset_top = 16
	_l_commandes.offset_right = -20
	var aide := _label(e, 15)
	aide.text = "ZQSD bouger · Souris regarder · E / clic utiliser · Maj courir · Échap souris"
	aide.position = Vector2(24, 58)
	aide.modulate = Color(1, 1, 1, 0.7)
	var viseur := _label(e, 22)
	viseur.text = "·"
	viseur.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	viseur.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	viseur.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	viseur.offset_left = -20
	viseur.offset_right = 20
	viseur.offset_top = -20
	viseur.offset_bottom = 20
	_l_aide = _label(e, 22)
	_l_aide.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_l_aide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_l_aide.offset_left = -500
	_l_aide.offset_right = 500
	_l_aide.offset_top = 36
	_l_aide.offset_bottom = 70
	_l_message = _label(e, 24)
	_l_message.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_l_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_l_message.offset_left = -600
	_l_message.offset_right = 600
	_l_message.offset_top = -150
	_l_message.offset_bottom = -110
	_l_message.add_theme_color_override("font_color", Color(1, 0.95, 0.7))
	_l_mains = _label(e, 20)
	_l_mains.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_l_mains.offset_left = 24
	_l_mains.offset_top = -46
	_l_mains.offset_right = 900
	_l_mains.offset_bottom = -16
	_fin = PanelContainer.new()
	_fin.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_fin.offset_left = -300
	_fin.offset_right = 300
	_fin.offset_top = -170
	_fin.offset_bottom = 170
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.06, 0.06, 0.07, 0.92)
	st.set_corner_radius_all(18)
	st.set_content_margin_all(30)
	_fin.add_theme_stylebox_override("panel", st)
	_fin.visible = false
	e.add_child(_fin)
	_l_fin = _label(_fin, 26)
	_l_fin.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
