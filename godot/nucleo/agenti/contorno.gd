class_name Contorno
extends RefCounted
## La guerra a terra nelle missioni che non la scrivono: dove si volò sopra uno sbarco, due colonne di carri si combattono per conto loro
## vicino al teatro della missione. Niente contraerea né mitragliere: non cambia la difficoltà né l'esito. Lontano dai bersagli.
## Una missione che scrive la sua chiave «agenti» (anche vuota) decide da sé.

const SBARCHI: PackedStringArray = ["guadalcanal", "buna", "wau", "huon", "tarawa", "saipan", "iwo", "kwajalein", "roi", "torokina", "munda", "leyte", "luzon"]
const LONTANO_DAI_BERSAGLI: float = 700.0
const CERCA_FINO_A: float = 9000.0
const QUOTA_MAX: float = 90.0


static func agenti(b: Battaglia, dati: Dictionary) -> Array:
	if not String((dati["ambiente"] as Dictionary)["mappa"]) in SBARCHI or not String(dati.get("id", "")).begins_with("op"):
		return []
	var c: Array = dati["area"]["centro"]
	var difesa: Vector3 = _campo(b, Vector3(c[0], 0.0, c[1]), 0.0, CERCA_FINO_A)
	if is_inf(difesa.x):
		difesa = _campo(b, Vector3(b.inizio_giocatore.x, 0.0, b.inizio_giocatore.z), 0.0, CERCA_FINO_A)
	if is_inf(difesa.x):
		return []
	var sbarco: Vector3 = _campo(b, difesa, 450.0, 1100.0)
	if is_inf(sbarco.x):
		return []
	var d: Array = [difesa.x, difesa.z]
	var s: Array = [sbarco.x, sbarco.z]
	return [
		{"id": "terra_difesa", "cosa": "carro", "parte": "giappone", "quanti": 6, "punto": d, "compito": "difendi", "raggio_m": 300, "rinasce_s": 30},
		{"id": "terra_attacco", "cosa": "carro", "parte": "usa", "quanti": 8, "da": s, "punto": d, "compito": "attacca", "raggio_m": 250, "rinasce_s": 25},
		{"id": "terra_jeep", "cosa": "jeep", "parte": "usa", "quanti": 3, "da": s, "punto": d, "compito": "attacca", "raggio_m": 350, "rinasce_s": 30, "senza_arma": true},
	]


## un posto dove far manovrare dei mezzi, fra `da` e `fino` metri da `centro`: terra bassa anche tutto attorno, lontano dai bersagli
static func _campo(b: Battaglia, centro: Vector3, da: float, fino: float) -> Vector3:
	var r: float = da
	while r <= fino:
		for k: int in (1 if r == 0.0 else 12):
			var a: float = k * Numeri.DUE_PI / 12.0
			var p: Vector3 = centro + Vector3(Numeri.sen(a), 0.0, -Numeri.coseno(a)) * r
			if _adatto(b, p):
				return p
		r += 150.0
	return Vector3(INF, 0.0, 0.0)


static func _adatto(b: Battaglia, p: Vector3) -> bool:
	for v: Vector2 in [Vector2.ZERO, Vector2(120, 0), Vector2(-120, 0), Vector2(0, 120), Vector2(0, -120)]:
		var q: float = b.mondo.quota_suolo(p.x + v.x, p.z + v.y)
		if q <= Schiera.ASCIUTTO or q > QUOTA_MAX:
			return false
	for x: Installazione in b.installazioni.values():
		if not x is Batteria and Compiti.piano(x.pos, p) < LONTANO_DAI_BERSAGLI:
			return false
	return true
