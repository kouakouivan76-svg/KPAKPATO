# Un personnage : ses animations et sa marche.
class_name Personnage
extends Node3D

var nom := ""
var vitesse := 2.6
var trajet: Array = []
var lecteur: AnimationPlayer
var regard = null          # point à regarder à l'arrêt (Vector3 ou null)
var _anim := ""
var _ponctuel := 0.0

func installer(n: String) -> void:
	nom = n
	name = n
	var modele: Node3D = load("res://assets/%s.glb" % n).instantiate()
	add_child(modele)
	lecteur = modele.find_children("*", "AnimationPlayer", true, false)[0]
	jouer("attente")

func _trouver(court: String) -> String:
	for a in lecteur.get_animation_list():
		if a.ends_with("_" + court):
			return a
	return ""

func jouer(court: String, duree := 0.0) -> void:
	_ponctuel = duree
	if court == _anim:
		return
	var a := _trouver(court)
	if a == "":
		return
	_anim = court
	lecteur.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	lecteur.play(a, 0.2)

func aller(points: Array) -> void:
	trajet = points

func marche() -> bool:
	return not trajet.is_empty()

func _tourner(vers: Vector3, delta: float) -> void:
	var d := vers - position
	if Vector2(d.x, d.z).length() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), minf(1.0, delta * 10.0))

func _process(delta: float) -> void:
	if marche():
		jouer("marche")
		var reste := vitesse * delta
		_tourner(trajet[0], delta)
		while reste > 0.0 and marche():
			var d: Vector3 = trajet[0] - position
			if d.length() <= reste:
				position = trajet.pop_front()
				reste -= d.length()
			else:
				position += d.normalized() * reste
				reste = 0.0
		return
	if _anim == "marche":
		jouer("attente")
	if regard != null:
		_tourner(regard, delta)
	if _ponctuel > 0.0:
		_ponctuel -= delta
		if _ponctuel <= 0.0:
			jouer("attente")
