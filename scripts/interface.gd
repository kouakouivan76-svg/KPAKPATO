# Tout ce qui s'affiche par-dessus la 3D : bulles, boutons, compteurs.
class_name Interface
extends CanvasLayer

var haut: Label
var carnet_bouton: Button
var etiquette: PanelContainer
var etiquette_texte: Label
var bulle: PanelContainer
var texte: Label
var choix: HFlowContainer
var bloc: VBoxContainer
var carnet: PanelContainer
var carnet_texte: Label

func _style(fond: Color, bord: Color, rayon := 18, marge := 16) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fond
	s.border_color = bord
	s.set_border_width_all(3)
	s.set_corner_radius_all(rayon)
	s.set_content_margin_all(marge)
	return s

func _label(taille: int, couleur: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", couleur)
	return l

func bouton(t: String, action: Callable, fond := Color("e87a22")) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(200, 68)
	b.add_theme_font_size_override("font_size", 28)
	for etat in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(etat, Color.WHITE)
	b.add_theme_stylebox_override("normal", _style(fond, fond.darkened(0.35)))
	b.add_theme_stylebox_override("hover", _style(fond.lightened(0.08), fond.darkened(0.35)))
	b.add_theme_stylebox_override("pressed", _style(fond.darkened(0.2), fond.darkened(0.35)))
	b.pressed.connect(action)
	return b

func _ready() -> void:
	var racine := Control.new()
	racine.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	racine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(racine)

	var barre := PanelContainer.new()
	barre.add_theme_stylebox_override("panel", _style(Color(0.08, 0.06, 0.06, 0.88), Color("ffd040"), 16, 12))
	barre.position = Vector2(20, 16)
	haut = _label(28, Color("ffd040"))
	barre.add_child(haut)
	racine.add_child(barre)

	carnet_bouton = bouton("Carnet", func(): carnet.visible = not carnet.visible, Color("1c8c8c"))
	carnet_bouton.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	carnet_bouton.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	carnet_bouton.offset_left = -220
	carnet_bouton.offset_right = -20
	carnet_bouton.offset_top = 16
	carnet_bouton.offset_bottom = 84
	racine.add_child(carnet_bouton)

	carnet = PanelContainer.new()
	carnet.add_theme_stylebox_override("panel", _style(Color("fdf8ec"), Color("221c1c")))
	carnet.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	carnet.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	carnet.offset_left = -620
	carnet.offset_right = -20
	carnet.offset_top = 96
	carnet_texte = _label(24, Color("221c1c"))
	carnet_texte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	carnet_texte.custom_minimum_size = Vector2(560, 0)
	carnet.add_child(carnet_texte)
	carnet.visible = false

	bloc = VBoxContainer.new()
	bloc.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bloc.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bloc.offset_left = 140
	bloc.offset_right = -140
	bloc.offset_bottom = -18
	bloc.offset_top = -18
	bloc.add_theme_constant_override("separation", 6)
	bloc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	racine.add_child(bloc)

	etiquette = PanelContainer.new()
	etiquette.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	etiquette.add_theme_stylebox_override("panel", _style(Color("e87a22"), Color("221c1c"), 14, 8))
	etiquette_texte = _label(26, Color.WHITE)
	etiquette.add_child(etiquette_texte)
	bloc.add_child(etiquette)

	bulle = PanelContainer.new()
	bulle.add_theme_stylebox_override("panel", _style(Color("fffcf2"), Color("221c1c"), 24, 20))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	texte = _label(30, Color("221c1c"))
	texte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texte.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(texte)
	choix = HFlowContainer.new()
	choix.alignment = FlowContainer.ALIGNMENT_CENTER
	choix.add_theme_constant_override("h_separation", 14)
	v.add_child(choix)
	bulle.add_child(v)
	bloc.add_child(bulle)
	racine.add_child(carnet)
	fermer()

# boutons : liste de [texte, action, couleur facultative]
func dire(qui: String, message: String, boutons: Array = []) -> void:
	etiquette.visible = qui != ""
	etiquette_texte.text = qui
	texte.text = message
	for c in choix.get_children():
		choix.remove_child(c)
		c.queue_free()
	for b in boutons:
		choix.add_child(bouton(b[0], b[1], b[2] if b.size() > 2 else Color("e87a22")))
	bloc.visible = true
	carnet.visible = false

func fermer() -> void:
	bloc.visible = false

func ouvert() -> bool:
	return bloc.visible
