# Kpakpato - niveau 1 : la cour.
extends Node3D

const NOM_JOUEUR := "janvier"        # change le nom ici
const PORTEE := 1.5                 # distance pour discuter

enum Etape { INTRO, ENQUETE, CONFRONTATION, FIN }

var rumeur := Rumeur.new()
var grille := Grille.new()
var etape := Etape.INTRO
var joueur: Personnage
var voisins := {}
var places := {}                    # nom -> position de départ
var camera: Camera3D
var ui: Interface
var cible := ""                     # voisin vers qui on marche
var avec := ""                      # voisin avec qui on parle
var notes: Array = []
var toits := {}                     # maison -> ses morceaux de toit
var _attente_confrontation := ""
var _horloge := 0.0
var _zoom := 1.0
var _suspect := ""

func _ready() -> void:
	randomize()
	_monde()
	ui = Interface.new()
	add_child(ui)
	rumeur.nouvelle_partie()
	_intro()

# ---------------- mise en place ----------------
static func au_sol(p: Vector2) -> Vector3:
	return Vector3(p.x, 0.0, -p.y)

static func plan(p: Vector3) -> Vector2:
	return Vector2(p.x, -p.z)

func _monde() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("96cce8")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(1, 0.97, 0.93)
	env.environment.ambient_light_energy = 0.3
	add_child(env)
	var soleil := DirectionalLight3D.new()
	soleil.rotation_degrees = Vector3(-52, -28, 0)
	soleil.light_energy = 0.5
	soleil.shadow_enabled = true
	soleil.directional_shadow_max_distance = 40.0
	add_child(soleil)

	var decor: Node3D = load("res://assets/Quartier1.glb").instantiate()
	add_child(decor)
	for n in decor.find_children("Q1_toit*", "MeshInstance3D", true, false):
		var boite: AABB = n.global_transform * n.get_aabb()
		var c := plan(boite.get_center())
		var mieux := ""
		for nom in Grille.MAISONS:
			var centre := Grille.local(nom, Vector2(0, 1.5))
			if mieux == "" or c.distance_to(centre) < c.distance_to(Grille.local(mieux, Vector2(0, 1.5))):
				mieux = nom
		if not toits.has(mieux):
			toits[mieux] = []
		toits[mieux].append(n)

	for nom in Rumeur.VOISINS:
		var p := Personnage.new()
		add_child(p)
		p.installer(nom)
		var repere := decor.find_child("Spot_" + nom, true, false) as Node3D
		p.position = repere.global_position
		p.position.y = 0.0
		p.regard = au_sol(Vector2(0, -3))
		places[nom] = p.position
		voisins[nom] = p
	joueur = Personnage.new()
	add_child(joueur)
	joueur.installer("Joueur")
	joueur.position = au_sol(Vector2(0, -13.0))

	camera = Camera3D.new()
	camera.fov = 38.0
	camera.far = 300.0
	add_child(camera)
	_placer_camera(1.0)

func _placer_camera(poids: float) -> void:
	var voulu := 0.62 if (avec != "" or etape == Etape.INTRO) else (0.85 if etape >= Etape.CONFRONTATION else 1.0)
	_zoom = lerpf(_zoom, voulu, poids)
	var centre := joueur.position
	if etape >= Etape.CONFRONTATION and _suspect != "":
		centre = voisins[_suspect].position
	if avec != "":
		centre = (centre + voisins[avec].position) * 0.5
	var pos: Vector3 = centre + Vector3(0, 13.0, 9.0) * _zoom
	camera.position = camera.position.lerp(pos, poids)
	# le point visé est un peu sous les personnages : la bulle ne les cache pas
	camera.look_at(camera.position - Vector3(0, 13.0, 9.0) * _zoom + Vector3(0, 0.3, 1.5 * _zoom))

func _marcher_vers(p: Personnage, but: Vector3) -> void:
	var points: Array = []
	for q in grille.chemin(plan(p.position), plan(but)):
		points.append(au_sol(q))
	if points.size() > 1:
		points.pop_front()
	p.aller(points)

# ---------------- l'arrivée ----------------
func _intro() -> void:
	etape = Etape.INTRO
	notes = []
	avec = ""
	cible = ""
	joueur.position = au_sol(Vector2(0, -13.0))
	joueur.aller([au_sol(Vector2(0, -8.6))])
	_compteurs()
	ui.dire("", "NIVEAU 1 — La cour Kpakpato", [["Entrer", _presentation]])

func _presentation() -> void:
	joueur.regard = joueur.position + Vector3(0, 0, 3)
	joueur.jouer("salut", 2.0)
	ui.dire(NOM_JOUEUR, "Bonjour ! Moi, c'est %s. Je viens d'arriver ici." % NOM_JOUEUR, [["Suivant", _annonce]])

func _annonce() -> void:
	# la première personne qui en parle y croit, mais n'est pas la source
	var qui: String = rumeur.croyants[1]
	var p: Personnage = voisins[qui]
	p.position = joueur.position + Vector3(1.2, 0, -1.2)
	p.regard = joueur.position
	joueur.regard = p.position
	p.jouer("chuchote", 4.0)
	ui.dire(Rumeur.NOMS[qui], "Tu es au courant ? " + Rumeur.TEXTE, [["Quoi ?!", _decision.bind(qui)]])

func _decision(qui: String) -> void:
	joueur.jouer("surprise", 2.0)
	ui.dire(NOM_JOUEUR, "J'aime pas les rumeurs... Je vais trouver qui a lancé ça.", [["Enquêter", _commencer.bind(qui)]])

func _commencer(qui: String) -> void:
	etape = Etape.ENQUETE
	voisins[qui].position = places[qui]
	voisins[qui].regard = au_sol(Vector2(0, -3))
	joueur.regard = null
	ui.fermer()
	ui.dire("", "Touche le sol pour marcher, touche un voisin pour lui parler.", [["Compris", ui.fermer]])

# ---------------- l'enquête ----------------
func _compteurs() -> void:
	ui.haut.text = "Questions : %d     Y croient : %d/8" % [rumeur.questions, rumeur.croyants.size()]
	ui.carnet_texte.text = "MON CARNET\n\n" + ("Rien pour l'instant." if notes.is_empty() else "\n".join(notes))

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		toucher(event.position)

func toucher(ecran: Vector2) -> void:
	if etape != Etape.ENQUETE or ui.ouvert():
		return
	ui.carnet.visible = false
	var choisi := ""
	var mieux := 80.0
	for nom in voisins:
		var d := ecran.distance_to(camera.unproject_position(voisins[nom].position + Vector3(0, 1.0, 0)))
		if d < mieux:
			mieux = d
			choisi = nom
	if choisi != "":
		aborder(choisi)
		return
	var origine := camera.project_ray_origin(ecran)
	var rayon := camera.project_ray_normal(ecran)
	if rayon.y < -0.01:
		cible = ""
		_marcher_vers(joueur, origine - rayon * (origine.y / rayon.y))

func aborder(nom: String) -> void:
	cible = nom
	var p: Personnage = voisins[nom]
	var de: Vector3 = (joueur.position - p.position).normalized()
	_marcher_vers(joueur, p.position + de * 1.1)

func _discuter(nom: String) -> void:
	cible = ""
	avec = nom
	var p: Personnage = voisins[nom]
	joueur.regard = p.position
	p.regard = joueur.position
	p.jouer("salut", 1.5)
	_menu("Bonjour %s. Tu veux savoir quoi ?" % NOM_JOUEUR)

func _menu(message: String) -> void:
	var b: Array = [["Qui te l'a dit ?", _question.bind(1)], ["Tu l'as dit à qui ?", _question.bind(2)],
		["C'est toi !", _accuser, Color("c8322a")], ["Au revoir", _quitter, Color("6a6464")]]
	ui.dire(Rumeur.NOMS[avec], message, b)

func _question(numero: int) -> void:
	var p: Personnage = voisins[avec]
	var r := rumeur.demander(avec, numero)
	if r.is_empty():
		_menu("Tu n'as plus de question. Il est temps d'accuser quelqu'un.")
		return
	joueur.jouer("parle", 1.2)
	p.jouer(r.anim, 3.0)
	if not notes.has("• " + r.note):
		notes.append("• " + r.note)
	_compteurs()
	_menu(r.texte)

func _quitter() -> void:
	voisins[avec].regard = au_sol(Vector2(0, -3))
	joueur.regard = null
	avec = ""
	ui.fermer()

# ---------------- la confrontation ----------------
func _accuser() -> void:
	var nom := avec
	ui.dire(NOM_JOUEUR, "Emmener tout le monde devant chez %s ?" % Rumeur.NOMS[nom],
		[["Oui, allons-y", _rassembler.bind(nom), Color("c8322a")], ["Pas encore", _menu.bind("Tu voulais me demander autre chose ?")]])

func _rassembler(nom: String) -> void:
	etape = Etape.CONFRONTATION
	avec = ""
	_attente_confrontation = nom
	_suspect = nom
	ui.dire(NOM_JOUEUR, "Venez tous avec moi !")
	joueur.regard = null
	voisins[nom].vitesse = 3.4
	_marcher_vers(voisins[nom], au_sol(Grille.local(nom, Vector2(-0.92, -1.1))))
	var concernes: Array = rumeur.croyants.filter(func(v): return v != nom)
	for i in concernes.size():
		var a := lerpf(-1.25, 1.25, i / maxf(1.0, concernes.size() - 1.0))
		var p: Personnage = voisins[concernes[i]]
		p.vitesse = 3.4
		_marcher_vers(p, au_sol(Grille.local(nom, Vector2(-0.92 + sin(a) * 2.6, -1.3 - cos(a) * 1.5))))
	joueur.vitesse = 3.4
	_marcher_vers(joueur, au_sol(Grille.local(nom, Vector2(-0.92, -2.4))))

func _designer() -> void:
	var nom := _attente_confrontation
	_attente_confrontation = ""
	for v in voisins:
		voisins[v].regard = voisins[nom].position
	voisins[nom].regard = joueur.position
	joueur.regard = voisins[nom].position
	ui.dire(NOM_JOUEUR, "C'est %s qui a lancé la rumeur !" % Rumeur.NOMS[nom],
		[["Je confirme", _verdict.bind(nom), Color("c8322a")]])

func _verdict(nom: String) -> void:
	etape = Etape.FIN
	var trajet := _histoire()
	if nom == rumeur.source:
		joueur.jouer("rire")
		voisins[nom].jouer("surprise")
		ui.dire("Gagné ! Score : %d" % rumeur.score(), "Oui, c'est %s qui a tout inventé.\n%s" % [Rumeur.NOMS[nom], trajet],
			[["Rejouer", _rejouer]])
	else:
		voisins[nom].jouer("non")
		voisins[rumeur.source].jouer("rire")
		ui.dire("Perdu !", "%s n'a rien inventé. C'était %s.\n%s" % [Rumeur.NOMS[nom], Rumeur.NOMS[rumeur.source], trajet],
			[["Rejouer", _rejouer]])

func _histoire() -> String:
	var liens: Array = []
	for v in rumeur.croyants.slice(1):
		liens.append("%s → %s" % [Rumeur.NOMS[rumeur.dit_par[v]], Rumeur.NOMS[v]])
	return "Le trajet : " + ", ".join(liens) + ".\nLe menteur était %s." % Rumeur.NOMS[rumeur.menteur]

func _rejouer() -> void:
	for nom in voisins:
		var p: Personnage = voisins[nom]
		p.aller([])
		p.position = places[nom]
		p.regard = au_sol(Vector2(0, -3))
		p.vitesse = 2.6
		p.jouer("attente")
	joueur.vitesse = 2.6
	joueur.jouer("attente")
	joueur.regard = null
	rumeur.nouvelle_partie()
	_intro()

# ---------------- à chaque image ----------------
func _process(delta: float) -> void:
	_placer_camera(minf(1.0, delta * 3.0))
	if cible != "" and (joueur.position.distance_to(voisins[cible].position) < PORTEE or not joueur.marche()):
		if joueur.position.distance_to(voisins[cible].position) < PORTEE + 0.6:
			joueur.aller([])
			joueur.jouer("attente")
			_discuter(cible)
		cible = ""
	if _attente_confrontation != "" and not voisins.values().any(func(p): return p.marche()) and not joueur.marche():
		_designer()
	var dedans := Grille.dans_maison(plan(joueur.position))
	for nom in toits:
		for t in toits[nom]:
			t.visible = nom != dedans
	# de temps en temps, ceux qui y croient chuchotent : la rumeur se voit
	_horloge += delta
	if etape == Etape.ENQUETE and _horloge > 3.5:
		_horloge = 0.0
		var v: String = rumeur.croyants.pick_random()
		if v != avec:
			voisins[v].jouer("chuchote", 2.5)
