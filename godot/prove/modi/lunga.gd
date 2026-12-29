extends Node
## Gioca a lungo la battaglia aperta senza grafica e ogni minuto dice come va: serve a tararla e a vedere che niente cresca col tempo.
##   godot --headless --path godot res://prove/modi/lunga.tscn -- --minuti=30 --seme=3 --aereo=f6f --bravura=1 [--fermo] [--episodi] [--navi] [--ondate] [--carico=bombe] [--scenario=natale] [--computer]
## Con --fermo chi gioca vola dritto e non fa niente: la battaglia deve andare avanti lo stesso.

var _stati: Dictionary = {}


func _ready() -> void:
	var o: Dictionary = {}
	for a: String in OS.get_cmdline_user_args():
		o[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1)
	var seme: int = (o.get("seme", "1") as String).to_int()
	var dati: Dictionary = Modi.missione(&"atollo", {"aereo": o.get("aereo", "f6f"), "carico": o.get("carico", "pulito"), "seme": seme, "difficolta": o.get("difficolta", "medio"),
		"scenario": o.get("scenario", "midway"), "computer": o.has("computer")})
	dati["difficolta"] = o.get("difficolta", "medio")
	dati["senza_danni"] = not o.has("danni")
	var b: Battaglia = Battaglia.new()
	b.prepara(dati, seme)
	var chi: PilotaFinto = PilotaFinto.new()
	chi.bravura = (o.get("bravura", "1") as String).to_float()
	var aperti: Dictionary = {}
	var usati: int = 0
	var peggio: int = 0
	var vuoti: int = 0
	var vuoto: int = 0
	var vuoto_max: int = 0
	var vicini: float = 0.0
	while b.passo_n < int((o.get("minuti", "10") as String).to_float() * 3600.0) and not b.finita:
		b.eventi.clear()
		var c: ComandiVolo = ComandiVolo.new()
		if o.has("fermo"):
			b.tieni_dritto(c)
		else:
			c = chi.decidi(b)
		var t0: int = Time.get_ticks_usec()
		b.passo(c)
		var t: int = Time.get_ticks_usec() - t0
		usati += t
		peggio = maxi(peggio, t)
		b.passo_n += 1
		if b.passo_n % 6 == 0:
			var n: int = 0
			for a: Aereo in b.aerei:
				n += int(a.vivo and a.squadra != b.giocatore.squadra and not a.modello is Rullaggio and a.pos.distance_to(b.giocatore.pos) < Infinita.ADDOSSO)
			vicini += n
			vuoto = vuoto + 1 if n == 0 else 0
			vuoti += int(n == 0)
			vuoto_max = maxi(vuoto_max, vuoto)
		if o.has("navi"):
			_navi(b)
		if o.has("ondate"):
			_ondate(b)
		if o.has("episodi") and b.infinita.aperti != aperti:
			for p: String in b.infinita.aperti:
				if aperti.get(p) != b.infinita.aperti[p]:
					print("%6.0f  %s: comincia %s" % [b.secondi(), p, b.infinita.aperti[p]])
			for p: String in aperti:
				if b.infinita.aperti.get(p) != aperti[p]:
					print("%6.0f  %s: %s %s" % [b.secondi(), p, aperti[p], b.storia.stati.get(aperti[p], &"?")])
			aperti = b.infinita.aperti.duplicate()
		if b.passo_n % 3600 == 0:
			var i: Infinita = b.infinita
			print("min %2d  punti %6d  grado %d  episodi %d/%d  vantaggio %+d | in volo %2d (elenco %2d), navi %d a galla %d, oggetti %d, congedati %d | nemici vicini %.1f, vuoto %2.0f%% (al massimo %.0f s) | passo %.2f ms, peggio %.1f | oggetti %d, %.0f MB" % [
				b.passo_n / 3600, i.punti, i.grado, i.fatti, i.fatti + i.persi, i.vantaggio, i.in_aria(b), b.aerei.size(), b.navi.size(),
				b.navi.filter(func(x: Nave) -> bool: return x.vivo and not x.affonda).size(), b.altri.size(), b.congedati.size(), vicini / 600.0, vuoti / 6.0, vuoto_max / 10.0, usati / 3600.0e3, peggio / 1000.0,
				int(Performance.get_monitor(Performance.OBJECT_COUNT)), OS.get_static_memory_usage() / 1048576.0])
			usati = 0
			peggio = 0
			vicini = 0.0
			vuoti = 0
			vuoto_max = 0
	var persi: PackedStringArray = []
	for a: Aereo in b._per_id.values():
		persi.append("%d %s" % [a.id, b.gruppo_di(a.id)])
	print("ricordati: %d (%s), eventi radio %d" % [persi.size(), ", ".join(persi), b.storia.scattati.size()])
	print("fine a %.0f s, giocatore %s, giri %s" % [b.secondi(), "vivo" if b.giocatore.vivo else "caduto", b.infinita.giro])
	get_tree().quit()


## che cosa stanno facendo le navi e chi sbarca, a ogni cambio di idea; i colpi a segno; e ogni minuto dove sono
func _navi(b: Battaglia) -> void:
	for p: Flotta.Plancia in b.schiera.flotta.plance:
		var n: Nave = b.per_nave[p.nave]
		var ora: String = "in fondo al mare" if not n.vivo else ("affonda" if n.affonda else String(p.stato))
		if _stati.get(p.nave) != ora:
			_stati[p.nave] = ora
			var c: Nave = b.per_nave.get(p.nemica)
			print("%6.0f  %-16s %-10s %3.0f%%  [%.0f, %.0f]%s" % [b.secondi(), p.nave, ora, n.integrita * 100.0, n.pos.x, n.pos.z, "" if c == null else "  contro %s a %.0f m" % [p.nemica, Compiti.piano(c.pos, n.pos)]])
		if n.vivo and b.mondo.quota_suolo(n.pos.x, n.pos.z) > 0.5 and not _stati.has("secca" + p.nave):
			_stati["secca" + p.nave] = true
			print("%6.0f  %s IN SECCA [%.0f, %.0f]" % [b.secondi(), p.nave, n.pos.x, n.pos.z])
	for e: Evento in b.eventi:
		if e.tipo == Evento.Tipo.NAVE_COLPITA:
			var n: Nave = b.mezzo(e.chi) as Nave
			var da: Mezzo = b.mezzo(e.da)
			print("%6.0f    %s colpita da %s: resta al %.0f%%" % [b.secondi(), n.nome, (da as Nave).nome if da is Nave else b.gruppo_di(e.da), n.integrita * 100.0])
	if b.passo_n % 3600 == 0:
		for id: StringName in [&"mezzi", &"sbarcati", &"marines", &"marines_jeep"]:
			printraw("%s %d  " % [id, b.schiera.vivi(b, id)])
		print("| edifici in piedi: loro %d, nostri %d" % [_in_piedi(b, true), _in_piedi(b, false)])
		for n: Nave in b.navi:
			printraw("%s [%.0f, %.0f] %.0f  " % [n.nome, n.pos.x / 100.0, n.pos.z / 100.0, n.nodi])
		print("")


## le ondate e le ronde: chi parte, da dove, contro chi, quanti ne tornano, e chi si perde sul ponte
func _ondate(b: Battaglia) -> void:
	for v: Ondate.Volo in b.infinita.ondate.voli:
		var k: String = "o%d" % v.get_instance_id()
		if _stati.get(k) != v.stato:
			_stati[k] = v.stato
			var s: StringName = StringName("scorta_" + v.id)
			print("%6.0f  %-9s %-15s %-8s da %-10s contro %-20s %d + %d%s" % [b.secondi(), v.parte, v.id, v.stato, v.ponte, ",".join(v.bersagli), b.gruppi[v.id].vivi(), b.gruppi[s].vivi() if b.gruppi.has(s) else 0,
				"  danni %d, tornano %d, in %.0f s" % [v.danni, v.tornano, b.secondi() - v.partita_a] if v.stato == &"finita" else ("  mancano %.0f m, quota %.0f" % [b.infinita.ondate.manca(b, v.id), b.primo_di(v.id).pos.y] if v.stato == &"in_volo" and b.primo_di(v.id) != null else "")])
	for r: Dictionary in b.infinita.dati["ronde"]:
		var g: GruppoMissione = b.gruppi[StringName(r["id"])]
		var ora: String = "%s %d%s" % [g.in_volo, g.vivi() if g.in_volo else 0, " ponte" if g.partenza == GruppoMissione.Partenza.SUL_PONTE else ""]
		if _stati.get(r["id"]) != ora:
			_stati[r["id"]] = ora
			print("%6.0f    ronda %s: %s" % [b.secondi(), r["id"], ora])
	for e: Evento in b.eventi:
		if e.tipo in [Evento.Tipo.ABBATTUTO, Evento.Tipo.SCHIANTO_MARE, Evento.Tipo.SCHIANTO_TERRA]:
			var a: Aereo = b.mezzo(e.chi) as Aereo
			if a != null and (a.modello is Rullaggio or e.da < 0 or b.gruppi[b.gruppo_di(a.id)].partenza == GruppoMissione.Partenza.SUL_PONTE):
				print("%6.0f    PERSO %s %s di %s%s a quota %.0f" % [b.secondi(), Evento.Tipo.keys()[e.tipo], a.tipo, b.gruppo_di(a.id), " sul ponte" if a.modello is Rullaggio else "", a.pos.y])


func _in_piedi(b: Battaglia, loro: bool) -> int:
	var n: int = 0
	for x: Installazione in b.installazioni.values():
		n += int(not x is Veicolo and x.vivo and (x.squadra != b.giocatore.squadra) == loro)
	return n
