extends Node
## Gioca una missione senza grafica e la racconta: serve a tararla.
##   godot --headless --path godot res://prove/nucleo/racconta.tscn -- --missione=op3-m1 --bravura=1 --seme=3 [--prima=zero_a,kate] [--difficolta=medio]
## Con --nave=hiryu --poi=sand il pilota finto porta il suo carico su quella nave e poi vola a quel punto.
## Le missioni che hanno un copione (prove/campagna/piloti/) lo usano da sole.
## I voli liberi hanno gli stessi comandi: --missione=dogfight, libera, sopravvivenza.
## Con --volo=realistica il giocatore vola col modello a forze, come chi lo sceglie nel menu.
## Con --cambia=tbd:tbf si prova una missione prima che ci siano tutti i suoi aerei.

var passo_copione: int = -1


func _ready() -> void:
	var o: Dictionary = {}
	for a: String in OS.get_cmdline_user_args():
		o[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1)
	if Modi.ha(StringName(o.get("missione", ""))):               # un volo libero: --aereo=f4u --carico=bombe, il seme decide anche la missione
		Modi.missione(StringName(o["missione"]), {"aereo": o.get("aereo", "f6f"), "carico": o.get("carico", "pulito"), "seme": (o.get("seme", "1") as String).to_int(), "difficolta": o.get("difficolta", "medio")})
	var dati: Dictionary = Campagna.missione(StringName(o["missione"])).duplicate(true) if o.has("missione") else {}
	dati["difficolta"] = o.get("difficolta", "medio")
	if o.has("volo"):                                          # --volo=realistica: il profilo che si sceglie nel menu
		dati["volo"] = {"profilo": o["volo"]}
	for x: String in (o.get("cambia", "") as String).split(",", false):
		for g: Dictionary in ([dati["giocatore"]] + (dati["gruppi"] as Array)):
			if g["tipo"] == x.get_slice(":", 0):
				g["tipo"] = x.get_slice(":", 1)
	for k: Dictionary in dati.get("contraerea", []):            # per tarare: --flak=2 raddoppia quella nemica
		if k["parte"] != (dati["giocatore"] as Dictionary)["parte"]:
			k["efficacia"] = minf(float(k["efficacia"]) * (o.get("flak", "1") as String).to_float(), 1.0)
	var b: Battaglia = Battaglia.new()
	b.prepara(dati, (o.get("seme", "1") as String).to_int())
	var id: StringName = StringName(o.get("missione", ""))
	var chi: PilotaFinto = PilotaMissione.per(id, (o.get("seme", "1") as String).to_int())
	chi.bravura = (o.get("bravura", "1") as String).to_float()
	for g: String in (o.get("prima", "") as String).split(",", false):
		chi.preferiti.append(StringName(g))
	chi.nave = StringName(o.get("nave", chi.nave))
	chi.poi = StringName(o.get("poi", chi.poi))
	# chi guarda il filmato d'apertura vola dritto finché non finisce; --fermo=0 è chi lo salta subito
	var fermo: float = (o.get("fermo", str(dati.get("apertura_s", 0))) as String).to_float()
	# fino in fondo anche le missioni lunghe: a 480 secondi op4-m4, che ne può durare 860, risultava persa quando era solo a metà
	var fine: float = maxf(480.0, float((dati.get("durata_prevista_s", [0, 0]) as Array)[1]) + 60.0)
	var massimo: int = int((o.get("fino", str(fine)) as String).to_float() * 60.0)
	var zitto: bool = o.has("riassunto")
	var addosso: Dictionary[String, int] = {}
	var dati_colpi: int = 0
	var fuoco: int = 0
	var usati: int = 0
	var peggio: int = 0
	while b.passo_n < massimo and not b.finita:
		b.eventi.clear()
		var c: ComandiVolo = ComandiVolo.new()
		if b.secondi() >= fermo:
			c = chi.decidi(b)
		else:
			b.tieni_dritto(c)
		var t0: int = Time.get_ticks_usec()
		b.passo(c)
		var t: int = Time.get_ticks_usec() - t0
		usati += t
		peggio = maxi(peggio, t)
		b.passo_n += 1
		fuoco += int(c.fuoco)
		for e: Evento in b.eventi:
			if e.da == b.giocatore.id and e.tipo in [Evento.Tipo.COLPO_AEREO, Evento.Tipo.COLPO_NAVE]:
				dati_colpi += 1
			if e.chi == b.giocatore.id and e.tipo == Evento.Tipo.COLPO_AEREO:
				var di: String = "%s %s" % [b.gruppo_di(e.da), e.nome]
				addosso[di] = addosso.get(di, 0) + 1
			elif e.chi == b.giocatore.id and e.tipo != Evento.Tipo.SPARO and not (zitto and e.tipo != Evento.Tipo.ABBATTUTO):
				print("%6.1f  giocatore: %s %s %.2f da %s, salute %.2f, pilota %.2f, colpi %s" % [b.secondi(), Evento.Tipo.keys()[e.tipo], e.nome, e.forza, b.gruppo_di(e.da), b.giocatore.salute, (b.giocatore.danni as Danni).salute_pilota, addosso])
		if zitto:
			continue
		for e: Evento in b.eventi:
			if e.tipo == Evento.Tipo.COLPO_NAVE or e.tipo == Evento.Tipo.COLLISIONE or e.tipo in [Evento.Tipo.SPARO, Evento.Tipo.COLPO_AEREO, Evento.Tipo.COLPO_MARE, Evento.Tipo.COLPO_TERRA, Evento.Tipo.FUMO, Evento.Tipo.SCOPPIO_FLAK, Evento.Tipo.PEZZO_PERSO, Evento.Tipo.SCHIANTO_MARE, Evento.Tipo.SCHIANTO_TERRA, Evento.Tipo.PARACADUTE, Evento.Tipo.INCENDIO]:
				continue
			print("%6.1f  %-14s chi %-14s da %-14s %s %s" % [b.secondi(), Evento.Tipo.keys()[e.tipo], b.gruppo_di(e.chi), b.gruppo_di(e.da), e.nome, "" if e.forza == 0.0 else "%.1f" % e.forza])
		if o.has("ogni") and b.passo_n % int((o["ogni"] as String).to_float() * 60.0) == 0:
			if chi is PilotaMissione:
				passo_copione = (chi as PilotaMissione).passo_ora
			_stato(b)
	var presi: PackedStringArray = []
	for g: GruppoMissione in b.elenco:
		if g.squadra != b.giocatore.squadra:
			presi.append("%s %d+%d/%d" % [g.nome, g.abbattuti(&"giocatore"), g.caduti.size() - g.abbattuti(&"giocatore"), g.membri.size()])
		else:
			presi.append("%s %d/%d" % [g.nome, g.vivi(), g.membri.size()])
	print("  ".join(presi))
	print("giocatore: %.1f s di fuoco, %d colpi a segno, %d presi" % [fuoco / 60.0, dati_colpi, (b.giocatore.danni as Danni).colpi_presi])
	print("esito %s a %.1f s, stelle %s, salute %.2f, %.3f ms a passo (peggiore %.1f), aerei %d" % [b.esito, b.secondi(), b.storia.stelle(b), b.giocatore.salute, usati * 0.001 / maxi(b.passo_n, 1), peggio * 0.001, b.aerei.size()])
	get_tree().quit()


func _stato(b: Battaglia) -> void:
	var io: Aereo = b.giocatore
	var suolo: float = b.mondo.quota_suolo(io.pos.x, io.pos.z)
	var r: PackedStringArray = ["%6.1f io %.0f m/s, %.0f m sul suolo%s" % [b.secondi(), io.tas, io.pos.y - suolo, "" if passo_copione < 0 else ", passo %d" % passo_copione]]
	for g: GruppoMissione in b.gruppi.values():
		var a: Aereo = b.primo_di(g.nome) if g.nome != &"giocatore" else b.giocatore
		if a == null:
			r.append("%s –" % g.nome)
			continue
		r.append("%s×%d [%d %d %d] %.0f d%.0f %s" % [g.nome, b.in_scena(g.nome).size(), a.pos.x, a.pos.y, a.pos.z, a.tas, (a.pos - b.giocatore.pos).length(), a.intento.nota])
	for n: Nave in b.navi:
		r.append("%s [%d %d] %.0f nodi rotta %.0f bombe %d" % [n.nome, n.pos.x, n.pos.z, n.nodi, n.rotta / Numeri.GRADI, n.bombe])
	print(" | ".join(r))
