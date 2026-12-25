extends "res://interfaccia/hud/pezzo.gd"
## I segni delle due viste della regia. Niente parole.
## - Guardando dove cade la bomba: un cerchio con quattro tacche sul punto, e una riga sottile dalla bomba fino a lì.
## - Guardando il nemico: quattro angoli attorno a lui, così si sa quale si sta guardando anche in mezzo agli altri. Se lo ha scelto
##   chi gioca, gli angoli gli restano addosso anche dopo.

const SCURO: Color = Color(0.02, 0.04, 0.05)
const RAGGIO: float = 12.0
const TRATTI: int = 14

var regia: Regia = null
var _punto: Vector2 = Vector2.INF        ## punti; INF = niente da disegnare
var _bomba: Vector2 = Vector2.INF
var _lui: Vector2 = Vector2.INF
var _forza: float = 0.0                  ## quanto è aperta la vista sul nemico


func aggiorna(camera: Camera3D) -> void:
	var c_era: bool = _punto.is_finite() or _lui.is_finite()
	_punto = Vector2.INF
	_bomba = Vector2.INF
	_lui = Vector2.INF
	if regia != null and camera != null:
		if regia.bomba.attiva:
			_punto = _sullo_schermo(camera, Mondo.in_scena(regia.bomba.punto))
			var v: VistaMezzo = regia.viste.get(regia.bomba.bomba)
			if v != null and not regia.bomba.vicina:
				_bomba = _sullo_schermo(camera, v.global_position)
		var lui: VistaMezzo = regia.viste.get(regia.bersaglio.chi)
		if lui != null and (regia.bersaglio.quanto > 0.0 or (regia.bersaglio.scelto and not regia.bomba.attiva)):
			_lui = _sullo_schermo(camera, lui.global_position)
			_forza = 1.0 if regia.bersaglio.scelto else regia.bersaglio.quanto
	if c_era or _punto.is_finite() or _lui.is_finite():
		queue_redraw()


func _sullo_schermo(camera: Camera3D, p: Vector3) -> Vector2:
	return Vector2.INF if camera.is_position_behind(p) else camera.unproject_position(p) / k


func _draw() -> void:
	if _punto.is_finite():
		var col: Color = TemaUI.AMBRA
		if _bomba.is_finite() and _bomba.distance_to(_punto) > RAGGIO * 2.0:
			# a tratti, dalla bomba fin quasi al cerchio: si legge sul mare come sulle nuvole senza coprire niente
			var fine: Vector2 = _punto + (_bomba - _punto).normalized() * (RAGGIO + 3.0)
			for i: int in TRATTI:
				tratto(_bomba.lerp(fine, float(i) / TRATTI), _bomba.lerp(fine, (i + 0.55) / TRATTI), Color(col, 0.8), 1.2)
		cerchio_vuoto(_punto, RAGGIO, Color(SCURO, 0.7), 3.6)
		cerchio_vuoto(_punto, RAGGIO, col, 1.8)
		for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			tratto(_punto + d * (RAGGIO - 3.0), _punto + d * (RAGGIO + 6.0), col, 1.8)
	if _lui.is_finite():
		var col: Color = Color(TemaUI.nemico(), _forza)
		var r: float = lerpf(34.0, 20.0, _forza)            # gli angoli si stringono su di lui
		for verso: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			var a: Vector2 = _lui + verso * r
			for giro: Array in [[Color(SCURO, 0.25 * _forza), 3.0], [Color(col, 0.28 * _forza), 2.2], [Color(col, 0.85 * _forza), 1.1]]:
				tratto(a, a - Vector2(verso.x * 8.0, 0.0), giro[0], giro[1])
				tratto(a, a - Vector2(0.0, verso.y * 8.0), giro[0], giro[1])
