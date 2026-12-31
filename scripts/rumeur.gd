# La logique de la rumeur (aucune 3D ici).
class_name Rumeur
extends RefCounted

const VOISINS := ["Affoue", "Yao", "Aya", "Koffi", "Moussa", "Adjoua", "Mariam", "Didier"]
const NOMS := {"Affoue": "Tantie Affoué", "Yao": "Yao", "Aya": "Aya", "Koffi": "Koffi",
	"Moussa": "Moussa", "Adjoua": "Adjoua", "Mariam": "Mariam", "Didier": "Didier"}
const TEXTE := "Demain, il n'y aura plus d'eau !"
const QUESTIONS_MAX := 12

var source := ""
var menteur := ""
var distrait := ""
var exagerateur := ""
var croyants: Array = []          # dans l'ordre où ils ont appris la rumeur
var dit_par := {}                 # qui l'a appris de qui (la source n'a personne)
var questions := QUESTIONS_MAX
var posees := 0
var _memoire := {}                # la même question redonne la même réponse, sans coûter

func nouvelle_partie() -> void:
	var tous := VOISINS.duplicate()
	tous.shuffle()
	source = tous[0]
	# les trois rôles spéciaux sont tirés parmi les autres
	var autres := tous.slice(1)
	autres.shuffle()
	menteur = autres[0]
	distrait = autres[1]
	exagerateur = autres[2]
	croyants = [source]
	dit_par = {}
	_memoire = {}
	questions = QUESTIONS_MAX
	posees = 0
	for i in 3:
		_propager()

func _propager() -> void:
	var libres := VOISINS.filter(func(v): return not croyants.has(v))
	if libres.is_empty():
		return
	var nouveau: String = libres.pick_random()
	dit_par[nouveau] = croyants.pick_random()
	croyants.append(nouveau)

func a_dit_a(qui: String) -> Array:
	return dit_par.keys().filter(func(v): return dit_par[v] == qui)

func _faux_nom(sauf: Array) -> String:
	var choix := croyants.filter(func(v): return not sauf.has(v))
	if choix.is_empty():
		choix = VOISINS.filter(func(v): return not sauf.has(v))
	return choix.pick_random()

# question : 1 = « Qui te l'a dit ? », 2 = « Tu l'as dit à qui ? »
# Renvoie {texte, anim, note}. Vide si plus aucune question.
func demander(qui: String, question: int) -> Dictionary:
	# la clé change quand la situation change : on peut alors redemander
	var cle := "%s%d %s %d" % [qui, question, croyants.has(qui), a_dit_a(qui).size() if question == 2 else 0]
	if _memoire.has(cle):
		return _memoire[cle]
	if questions <= 0:
		return {}
	questions -= 1
	posees += 1
	var r := _repondre(qui, question)
	_memoire[cle] = r
	if posees % 2 == 0:          # la rumeur avance toutes les deux questions
		_propager()
	return r

func _repondre(qui: String, question: int) -> Dictionary:
	var moi: String = NOMS[qui]
	if not croyants.has(qui):
		return {"texte": "Moi ? Je ne suis au courant de rien.", "anim": "non", "note": "%s : pas au courant (pour l'instant)." % moi}
	if qui == distrait and randf() < 0.5:
		return {"texte": "Euh... je ne sais plus, hein.", "anim": "non", "note": "%s : ne sait plus." % moi}
	var plus := " Et pendant un mois entier !" if qui == exagerateur else ""
	if question == 1:
		var de := ""
		if qui == source:
			de = _faux_nom([qui])                      # la source se cache derrière quelqu'un
		elif qui == menteur:
			de = _faux_nom([qui, dit_par[qui]])
		else:
			de = dit_par[qui]
		return {"texte": "C'est %s qui me l'a dit.%s" % [NOMS[de], plus], "anim": "parle",
			"note": "%s dit : « %s me l'a dit »." % [moi, NOMS[de]]}
	var liste := a_dit_a(qui)
	if qui == menteur:
		liste = [_faux_nom([qui] + liste)]
	if liste.is_empty():
		return {"texte": "Moi ? Je n'ai encore rien dit à personne.", "anim": "non", "note": "%s : ne l'a dit à personne." % moi}
	var noms := ", ".join(liste.map(func(v): return NOMS[v]))
	return {"texte": "Je l'ai dit à %s.%s" % [noms, plus], "anim": "parle", "note": "%s dit l'avoir dit à : %s." % [moi, noms]}

func score() -> int:
	return 100 + questions * 50
