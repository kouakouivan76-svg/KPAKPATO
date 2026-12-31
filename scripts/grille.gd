# Où l'on peut marcher. Les mesures sont celles du plan Blender (x, y).
class_name Grille
extends RefCounted

const PAS := 0.25
const ORIGINE := Vector2(-12.25, -13.0)
const MAISONS := {
	"Yao": [-5.2, 7.0, 0.0], "Aya": [0.0, 7.4, 0.0], "Mariam": [5.2, 7.0, 0.0],
	"Koffi": [-7.8, 2.8, 68.0], "Adjoua": [-7.8, -2.6, 68.0], "Moussa": [7.8, 2.8, -68.0],
	"Affoue": [8.3, -6.6, -68.0], "Didier": [-8.3, -7.6, 68.0]}

var astar := AStarGrid2D.new()
var blocs: Array = []      # [centre, demi-tailles, angle]

static func local(maison: String, p: Vector2) -> Vector2:
	var m: Array = MAISONS[maison]
	return Vector2(m[0], m[1]) + p.rotated(deg_to_rad(m[2]))

func _bloc(c: Vector2, taille: Vector2, angle := 0.0) -> void:
	blocs.append([c, taille / 2.0, deg_to_rad(angle)])

func _init() -> void:
	for nom in MAISONS:
		var a: float = MAISONS[nom][2]
		_bloc(local(nom, Vector2(0, 3.14)), Vector2(4.2, 0.12), a)          # fond
		for s in [-1, 1]:
			_bloc(local(nom, Vector2(s * 2.04, 1.6)), Vector2(0.12, 3.2), a)  # côtés
		_bloc(local(nom, Vector2(-1.75, 0.06)), Vector2(0.7, 0.12), a)      # façade, sans la porte
		_bloc(local(nom, Vector2(0.825, 0.06)), Vector2(2.55, 0.12), a)
	_bloc(local("Yao", Vector2(0.8, -0.95)), Vector2(2.0, 0.55))
	_bloc(local("Aya", Vector2(1.1, -0.9)), Vector2(1.1, 0.65))
	_bloc(local("Mariam", Vector2(1.0, -1.0)), Vector2(1.15, 0.65))
	_bloc(local("Adjoua", Vector2(1.0, -1.0)), Vector2(0.55, 0.55), 68)
	_bloc(local("Koffi", Vector2(1.6, -0.8)), Vector2(0.7, 0.7), 68)
	_bloc(Vector2(2.0, -0.4), Vector2(0.6, 0.6))              # manguier
	_bloc(Vector2(1.7, -1.9), Vector2(1.8, 0.42))             # banc
	_bloc(Vector2(-2.5, 1.25), Vector2(1.6, 1.0))             # robinet
	_bloc(Vector2(7.2, -1.5), Vector2(4.0, 1.75), -65)        # gbaka
	_bloc(Vector2(5.0, -5.6), Vector2(1.7, 0.8), -25)         # alloco
	_bloc(Vector2(-7.05, -11.5), Vector2(10.3, 0.3))          # clôture
	_bloc(Vector2(7.05, -11.5), Vector2(10.3, 0.3))
	_bloc(Vector2(0, 10.7), Vector2(25.5, 0.3))
	astar.region = Rect2i(0, 0, 99, 95)
	astar.cell_size = Vector2(PAS, PAS)
	astar.offset = ORIGINE
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.update()
	for i in astar.region.size.x:
		for j in astar.region.size.y:
			if occupe(ORIGINE + Vector2(i, j) * PAS):
				astar.set_point_solid(Vector2i(i, j))

func occupe(p: Vector2, marge := 0.17) -> bool:
	for b in blocs:
		var d: Vector2 = (p - b[0]).rotated(-b[2])
		if absf(d.x) < b[1].x + marge and absf(d.y) < b[1].y + marge:
			return true
	return false

func _case(p: Vector2) -> Vector2i:
	var c := Vector2i(((p - ORIGINE) / PAS).round()).clamp(Vector2i.ZERO, astar.region.size - Vector2i.ONE)
	if not astar.is_point_solid(c):
		return c
	for r in range(1, 14):               # la case libre la plus proche
		var mieux := Vector2i(-1, -1)
		for i in range(-r, r + 1):
			for j in range(-r, r + 1):
				var q := c + Vector2i(i, j)
				if astar.region.has_point(q) and not astar.is_point_solid(q):
					if mieux.x < 0 or (q - c).length_squared() < (mieux - c).length_squared():
						mieux = q
		if mieux.x >= 0:
			return mieux
	return c

func chemin(de: Vector2, a: Vector2) -> PackedVector2Array:
	return astar.get_point_path(_case(de), _case(a))

static func dans_maison(p: Vector2) -> String:
	for nom in MAISONS:
		var m: Array = MAISONS[nom]
		var d := (p - Vector2(m[0], m[1])).rotated(deg_to_rad(-m[2]))
		if absf(d.x) < 2.1 and d.y > 0.0 and d.y < 3.2:
			return nom
	return ""
