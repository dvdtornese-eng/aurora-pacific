extends SceneTree
## Dai tempi della bocca (strumenti/personaggi/movimenti) alle risorse Battuta che il gioco carica.
##   godot --headless --path godot -s res://strumenti/personaggi/cuoci_battute.gd [-- chiave ...]      senza chiavi, tutte
## Nel gioco non resta nessun calcolo sull'audio e nessun componente esterno: solo un'animazione.

const VOLTO: String = "Modello/Scheletro/Skeleton3D/Volto"
const MOVIMENTI: String = "res://strumenti/personaggi/movimenti"
const ANTICIPO: float = 0.045     ## s: le labbra si muovono un attimo prima del suono
const PASSAGGIO: float = 0.075    ## s: da una forma all'altra
const CODA: float = 0.7           ## s: dopo l'ultima parola il volto torna fermo prima di «finito»
## Le nove forme di Rhubarb scritte con le forme del volto (nomi ARKit).
const FORME: Dictionary[String, Dictionary] = {
	"X": {},
	"A": {"mouthClose": 0.9, "jawOpen": 0.02},
	"B": {"jawOpen": 0.16, "mouthStretch": 0.35, "mouthLowerDown": 0.40, "mouthUpperUp": 0.22},
	"C": {"jawOpen": 0.36, "mouthStretch": 0.22, "mouthLowerDown": 0.20, "mouthUpperUp": 0.28},
	"D": {"jawOpen": 0.64, "mouthLowerDown": 0.20, "mouthUpperUp": 0.24},
	"E": {"jawOpen": 0.34, "mouthFunnel": 0.60},
	"F": {"jawOpen": 0.14, "mouthPucker": 0.90},
	"G": {"jawOpen": 0.10, "mouthRollLower": 1.0, "mouthUpperUp": 0.38},
	"H": {"jawOpen": 0.36, "mouthUpperUp": 0.24, "mouthStretch": 0.12},
}
const BOCCA: Array[String] = ["jawOpen", "mouthClose", "mouthFunnel", "mouthPucker", "mouthStretch", "mouthUpperUp", "mouthLowerDown", "mouthRollLower"]


func _initialize() -> void:
	var elenco: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string(Battuta.CARTELLA + "/battute.json")) as Dictionary)["battute"]
	var solo: PackedStringArray = OS.get_cmdline_user_args()
	for chiave: String in elenco:
		if not solo.is_empty() and not chiave in solo:
			continue
		var scheda: Dictionary = elenco[chiave]
		for lingua: String in (scheda["voci"] as Dictionary):
			var errore: Error = _cuoci(chiave, lingua, scheda)
			if errore != OK:
				printerr("%s %s: %s" % [chiave, lingua, error_string(errore)])
				quit(1)
				return
	quit(0)


func _cuoci(chiave: String, lingua: String, scheda: Dictionary) -> Error:
	var dati: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("%s/%s/%s.json" % [MOVIMENTI, lingua, chiave])) as Dictionary
	var b: Battuta = Battuta.new()
	b.voce = load("%s/%s/%s.ogg" % [Battuta.CARTELLA, lingua, chiave]) as AudioStream
	if dati == null or b.voce == null:
		return ERR_FILE_CANT_READ
	b.chiave = StringName(chiave)
	b.lingua = lingua
	b.chi = StringName(scheda["chi"] as String)
	b.frasi = PackedFloat32Array(dati["frasi"] as Array)
	b.sfondo = StringName(scheda.get("sfondo", "ponte") as String)
	b.priorita = int(scheda.get("priorita", 1))
	b.durata = b.voce.get_length()
	if not scheda.has("tipo"):   # «radio» e «voce» si sentono e basta
		b.durata += CODA
		b.movimenti = _movimenti(dati, b.durata)
	return ResourceSaver.save(b, "%s/%s/%s.res" % [Battuta.CARTELLA, lingua, chiave], ResourceSaver.FLAG_COMPRESS)


func _movimenti(dati: Dictionary, durata: float) -> Animation:
	var cue: Array = dati["bocca"]
	var volume: PackedFloat32Array = PackedFloat32Array(dati["volume"] as Array)
	var passo: float = dati["passo_volume"]
	var a: Animation = Animation.new()
	a.length = durata
	for forma: String in BOCCA:
		var punti: PackedVector2Array = PackedVector2Array([Vector2.ZERO])   # (secondo, valore)
		for c: Array in cue:
			var da: float = c[0]
			var fino: float = c[1]
			var v: float = (FORME[c[2]] as Dictionary).get(forma, 0.0)
			if forma == "jawOpen":
				v *= lerpf(0.72, 1.18, _picco(volume, int(da / passo), int(fino / passo)))   # più forte la voce, più aperta la bocca
			var inizio: float = da - ANTICIPO + PASSAGGIO * 0.5
			var fine: float = fino - ANTICIPO - PASSAGGIO * 0.5
			if fine <= inizio:
				inizio = (inizio + fine) * 0.5
				fine = inizio
			punti.append(Vector2(maxf(inizio, punti[-1].x + 0.01), v))
			if fine > punti[-1].x + 0.01:
				punti.append(Vector2(fine, v))
		punti.append(Vector2(durata - CODA + 0.12, 0.0))
		punti.append(Vector2(durata, 0.0))
		_scrivi(a, _traccia(a, forma), punti)
	_accenti(a, volume, passo, durata)
	return a


## Fra due valori diversi il passaggio è morbido e non li supera mai. L'interpolazione cubica di Godot li superava fino a un quarto:
## le labbra si deformavano al contrario prima di ogni suono (prova_battute_complete lo controlla).
func _scrivi(a: Animation, t: int, punti: PackedVector2Array) -> void:
	for i: int in punti.size():
		var qui: Vector2 = punti[i]
		var uguale_prima: bool = i > 0 and punti[i - 1].y == qui.y
		var uguale_dopo: bool = i < punti.size() - 1 and punti[i + 1].y == qui.y
		if not (uguale_prima and uguale_dopo):
			a.blend_shape_track_insert_key(t, qui.x, qui.y)
		if i < punti.size() - 1 and not uguale_dopo:
			for k: float in [0.25, 0.5, 0.75]:
				a.blend_shape_track_insert_key(t, lerpf(qui.x, punti[i + 1].x, k), lerpf(qui.y, punti[i + 1].y, smoothstep(0.0, 1.0, k)))


## Sopracciglia e testa seguono il volume della voce, ammorbidito.
func _accenti(a: Animation, volume: PackedFloat32Array, passo: float, durata: float) -> void:
	var su: int = _traccia(a, "browInnerUp")
	var giu: int = _traccia(a, "browDown")
	var testa: int = a.add_track(Animation.TYPE_VALUE)
	a.track_set_path(testa, NodePath(".:cenno"))
	var forza: float = 0.0
	for i: int in ceili(durata / 0.1) + 1:
		var q: float = minf(i * 0.1, durata)
		var k: int = int(q / passo)
		forza = lerpf(forza, _picco(volume, k - 2, k + 2), 0.45)
		var coda: float = clampf((durata - q) / CODA, 0.0, 1.0)   # tutto torna a zero alla fine
		a.blend_shape_track_insert_key(su, q, clampf(forza * 1.1 - 0.45, 0.0, 0.6) * coda)
		a.blend_shape_track_insert_key(giu, q, (0.35 + 0.25 * sin(q * 0.8)) * minf(q * 2.0, 1.0) * coda)
		a.track_insert_key(testa, q, forza * coda)


func _traccia(a: Animation, forma: String) -> int:
	var t: int = a.add_track(Animation.TYPE_BLEND_SHAPE)
	a.track_set_path(t, NodePath("%s:%s" % [VOLTO, forma]))
	return t


func _picco(volume: PackedFloat32Array, da: int, fino: int) -> float:
	var m: float = 0.0
	for i: int in range(maxi(da, 0), mini(fino + 1, volume.size())):
		m = maxf(m, volume[i])
	return m
