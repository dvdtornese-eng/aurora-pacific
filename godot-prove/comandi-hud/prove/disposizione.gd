extends SceneTree
## (b) Nessun elemento fuori dall'area sicura, nessuna sovrapposizione, bersagli >= 44 x 44 pt, scritte che ci stanno.
## Cinque formati x sette lingue x destro e mancino. Uso: [-- --sposta=nome,dx,dy | --rimpicciolisci=nome,lato]

const Formati := preload("res://prove/formati.gd")
const Hud := preload("res://hud.gd")
const Pezzo := preload("res://pezzi/pezzo.gd")
const Contatori := preload("res://pezzi/contatori.gd")


func _initialize() -> void:
	await process_frame
	var hud: Hud = (load("res://hud.tscn") as PackedScene).instantiate()
	root.add_child(hud)
	await process_frame
	var errori: PackedStringArray = PackedStringArray()
	var controlli: int = 0
	for f: Dictionary in Formati.ELENCO:
		for lingua: String in Formati.LINGUE:
			for mancino: bool in [false, true]:
				hud.dimensioni = f["dim"]
				hud.sicura = f["sicura"]
				hud.con_tocco = f["tocco"]
				hud.lingua = lingua
				hud.mancino = mancino
				hud.disponi()
				await process_frame
				_guasta(hud)
				# lo stato peggiore per le scritte: ogni ordine ai gregari, e il pieno in corso
				for ordine: String in Hud.BASE_ORDINI:
					var o: Control = hud.pezzo("ordini")
					o.set("testo", hud.t(ordine))
					for male: String in o.testi_stretti():
						errori.append("%s %s: %s" % [f["nome"], lingua, male])
				(hud.pezzo("contatori") as Contatori).servizio = true
				for male: String in (hud.pezzo("contatori") as Contatori).testi_stretti():
					errori.append("%s %s (pieno): %s" % [f["nome"], lingua, male])
				(hud.pezzo("contatori") as Contatori).servizio = false
				var dove: String = "%s %s%s" % [f["nome"], lingua, " mancino" if mancino else ""]
				controlli += _controlla(hud, f, dove, errori)
	for e: String in errori.slice(0, 25):
		printerr("ROSSO " + e)
	print("disposizione: %d controlli, %d errori" % [controlli, errori.size()])
	quit(0 if errori.is_empty() else 1)


func _guasta(hud: Hud) -> void:
	for a: String in OS.get_cmdline_user_args():
		var v: PackedStringArray = a.get_slice("=", 1).split(",")
		if a.begins_with("--sposta="):
			hud.pezzo(v[0]).position += Vector2(float(v[1]), float(v[2]))
		elif a.begins_with("--rimpicciolisci="):
			hud.pezzo(v[0]).size = Vector2(float(v[1]), float(v[1]))


func _si_toccano(a: Pezzo, b: Pezzo) -> bool:
	var ra: Rect2 = a.get_global_rect()
	var rb: Rect2 = b.get_global_rect()
	if a.tondo and b.tondo:
		return ra.get_center().distance_to(rb.get_center()) < (ra.size.x + rb.size.x) / 2.0 - 0.01
	if a.tondo != b.tondo:
		var c: Pezzo = a if a.tondo else b
		var altro: Rect2 = rb if a.tondo else ra
		var cc: Vector2 = c.get_global_rect().get_center()
		return cc.distance_to(cc.clamp(altro.position, altro.end)) < c.size.x / 2.0 - 0.01
	return ra.grow(-0.01).intersects(rb)


func _controlla(hud: Hud, f: Dictionary, dove: String, errori: PackedStringArray) -> int:
	var s: Array = f["sicura"]
	var dim: Vector2 = f["dim"]
	var buono: Rect2 = Rect2(s[3], s[0], dim.x - s[1] - s[3], dim.y - s[0] - s[2]).grow(0.01)
	var elementi: Array[Pezzo] = hud.elementi()
	var n: int = 0
	# gli elementi permessi: se ne sparisce uno la prova non deve passare «a vuoto»
	var attesi: int = 21 if f["tocco"] else 10
	n += 1
	if elementi.size() != attesi:
		errori.append("%s: %d elementi invece di %d" % [dove, elementi.size(), attesi])
	for i: int in elementi.size():
		var e: Pezzo = elementi[i]
		var r: Rect2 = e.get_global_rect()
		n += 2
		if not buono.encloses(r):
			errori.append("%s: %s fuori dall'area sicura %s" % [dove, e.name, r])
		if e.tocco and (r.size.x < 44.0 - 0.01 or r.size.y < 44.0 - 0.01):
			errori.append("%s: %s è un bersaglio di %s pt" % [dove, e.name, r.size])
		for male: String in e.testi_stretti():
			errori.append("%s: %s" % [dove, male])
		for j: int in range(i + 1, elementi.size()):
			n += 1
			if _si_toccano(e, elementi[j]):
				errori.append("%s: %s sovrapposto a %s" % [dove, e.name, elementi[j].name])
	# nessun carattere mancante nei font del gioco
	for frase: String in (hud.testi[hud.lingua] as Dictionary).values():
		for k: int in frase.length():
			var u: int = frase.unicode_at(k)
			n += 1
			if u > 32 and not (Pezzo.TITOLO.has_char(u) or Pezzo.GIAPPONESE_700.has_char(u)):
				errori.append("%s: nel carattere dei titoli manca «%s»" % [dove, char(u)])
			if u > 32 and not (Pezzo.MACCHINA.has_char(u) or Pezzo.GIAPPONESE_400.has_char(u)):
				errori.append("%s: nel carattere della radio manca «%s»" % [dove, char(u)])
	return n
