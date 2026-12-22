extends Node
## Gioca una missione nel motore vero, senza grafica, e guarda la storia: è il confronto con la prova a secco.
## Il pilota automatico «ascolta»: quando si apre un obiettivo va ad aiutare chi ha chiesto, come farebbe una persona.
##   godot --headless --path godot res://prove/campagna/gioca_vero.tscn -- --missione=op3-m1 --bravura=0.6 --seme=1 [--difficolta=medio] [--ascolta=salva_tre:zero_b,difendi:kate,...] [--radio]
## Con --piani=/tmp/piani.json (strumenti/campagna/piani.mjs) e --copione=medio gioca il piano di quel giocatore finto della prova a secco e
## dice dove il racconto vero se ne allontana. --cambia=p40:f4f,a5m:a6m mette un aereo al posto di quelli che il nucleo non conosce ancora.
## --metti="navi/yorktown/compito/schiva_m~900;gruppi/val/quanti~6" prova un numero diverso senza toccare la missione (per tarare).
## --pilota gioca il copione di prove/campagna/piloti/<id>.json, lo stesso di strumenti/campagna/semi.sh; --colpi conta chi colpisce chi.
## --dito accende gli automatismi di iPhone e tablet: sparo da solo, muso fuori dall'acqua, carrello e atterraggio.
## Dice in poche righe: esito, obiettivi, chi cade e quando, silenzi lunghi, battute mute perché chi doveva dirle è già caduto.

const SILENZIO: float = 35.0          ## secondi: oltre, la radio sembra rotta (la prova a secco si ferma a 45)


func _ready() -> void:
	var o: Dictionary[String, String] = {}
	for a: String in OS.get_cmdline_user_args():
		o[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1)
	var dati: Dictionary = Campagna.missione(StringName(o.get("missione", "op3-m1"))).duplicate(true)
	for x: String in o.get("cambia", "").split(",", false):
		for g: Dictionary in [dati["giocatore"]] + (dati["gruppi"] as Array):
			if g["tipo"] == x.get_slice(":", 0):
				g["tipo"] = x.get_slice(":", 1)
	for x: String in o.get("metti", "").split(";", false):
		_metti(dati, x.get_slice("~", 0).split("/"), JSON.parse_string(x.get_slice("~", 1)))
	dati["difficolta"] = o.get("difficolta", "medio")
	var aiuti: PackedStringArray = o.get("ascolta", "").split(",", false)      # obiettivo:gruppo, in ordine di importanza
	var b: Battaglia = Battaglia.new()
	b.prepara(dati, o.get("seme", "1").to_int())
	var chi: PilotaFinto = PilotaFinto.new()
	var piano: Dictionary = {}
	if o.has("piani"):
		piano = JSON.parse_string(FileAccess.get_file_as_string(o["piani"]))[o["missione"]][o["copione"]]
		chi = PilotaCopione.new(piano["piano"], piano["ogni"], b)
	else:
		if o.has("pilota"):
			chi = PilotaMissione.per(StringName(o["missione"]), o.get("seme", "1").to_int())
		chi.bravura = o.get("bravura", "0.6").to_float()
	var dette: Array[Array] = []           # [quando, battuta]
	var caduti: PackedStringArray = []
	var presi: PackedStringArray = []
	var mute: PackedStringArray = []
	var bombe: PackedStringArray = []
	var colpi: Dictionary[String, int] = {}      # «chi spara > chi li prende» → quanti colpi a segno
	var altrui: PackedStringArray = []     # le bombe e i siluri degli altri: chi li sgancia e quanto lontano, che nave prendono
	var giri: Dictionary[String, int] = {}
	while b.secondi() < 700.0 and not b.finita:
		b.eventi.clear()
		chi.preferiti.clear()
		for x: String in aiuti:
			if b.storia.stati.get(x.get_slice(":", 0), &"") == &"aperto":
				chi.preferiti.append(StringName(x.get_slice(":", 1)))
		var c: ComandiVolo = chi.decidi(b)
		c.automatico = o.has("dito")
		c.fuoco_automatico = o.has("dito")
		b.passo(c)
		b.passo_n += 1
		var sentite: Array[StringName] = []
		for e: Evento in b.eventi:
			_navi(b, e, altrui)
			if e.tipo == Evento.Tipo.RADIO:
				sentite.append(e.nome)
				dette.append([b.secondi(), String(e.nome).get_slice(".", 2)])
			elif e.tipo == Evento.Tipo.SCOPPIO_BOMBA and b.gruppo_di(e.da) == &"giocatore":
				bombe.append("%s@%.0f%s" % [e.nome, b.secondi(), _quanto_manca(b, e)])
			elif e.tipo == Evento.Tipo.COLPO_AEREO:
				var k: String = "%s > %s" % [b.gruppo_di(e.da), b.gruppo_di(e.chi)]
				colpi[k] = colpi.get(k, 0) + 1
			elif e.tipo == Evento.Tipo.ABBATTUTO:
				var g: GruppoMissione = b.gruppi.get(b.gruppo_di(e.chi))
				if g != null and g.squadra == b.giocatore.squadra:
					caduti.append("%s@%.0f da %s (%s%s)" % [g.nome, b.secondi(), b.gruppo_di(e.da), _perche(b, e.chi), ", era protetto" if b.secondi() < g.protetto_fino else ""])
				elif g != null:
					presi.append("%s@%.0f da %s" % [g.nome, b.secondi(), b.gruppo_di(e.da)])
		for i: Dictionary in dati["inneschi"]:
			var id: String = i["id"]
			if b.storia.volte.get(id, 0) == giri.get(id, 0):
				continue
			giri[id] = b.storia.volte[id]
			for a: Dictionary in i["allora"]:
				if a["tipo"] == "radio" and not Campagna.battute(a).any(func(k: StringName) -> bool: return k in sentite):
					mute.append("%s@%.0f (%s è caduto)" % [String(Campagna.battute(a)[0]).get_slice(".", 2), b.secondi(), a.get("da", "?")])
		if o.has("ogni") and b.passo_n % (o["ogni"].to_int() * 60) == 0:
			_dove(b)
	var silenzi: PackedStringArray = []
	for k: int in range(1, dette.size()):
		if float(dette[k][0]) - float(dette[k - 1][0]) > SILENZIO:
			silenzi.append("%.0f s fra %s e %s" % [float(dette[k][0]) - float(dette[k - 1][0]), dette[k - 1][1], dette[k][1]])
	var perso: String = "" if b.finita else " (MAI FINITA)"
	print("%s bravura %s seme %s %s: %s a %.0f s%s, salute %.2f, stelle %s, obiettivi %s" % [o.get("missione", "op3-m1"), o.get("copione", o.get("bravura", "0.6")), o.get("seme", "1"), dati["difficolta"], b.esito, b.secondi(), perso, b.giocatore.salute, b.storia.stelle(b), b.storia.stati])
	print("   caduti: %s" % ", ".join(caduti))
	print("   nemici presi: %s" % ", ".join(presi))
	if o.has("colpi"):
		print("   colpi a segno: %s" % colpi)
	if not bombe.is_empty():
		print("   bombe del giocatore: %s" % ", ".join(bombe))
	print("   sulle navi: %s" % ", ".join(altrui))
	print("   battute mute: %s" % ", ".join(mute))
	print("   silenzi: %s" % ", ".join(silenzi))
	if not piano.is_empty():
		var p: Dictionary = piano["previsto"]
		print("   a secco: %s a %d s, stelle %s; il piano è arrivato al passo %d di %d" % [p["esito"], p["durata"], p["stelle"], (chi as PilotaCopione).k + 1, (piano["piano"] as Array).size()])
		print("   non scattati, a secco sì: %s" % ", ".join((p["scattano"] as Array).filter(func(i: String) -> bool: return not b.storia.scattati.has(i))))
		print("   scattati, a secco no: %s" % ", ".join(b.storia.scattati.keys().filter(func(i: String) -> bool: return not (p["scattano"] as Array).has(i))))
	if o.has("radio"):
		print("   radio: %s" % " ".join(dette.map(func(x: Array) -> String: return "%s@%.0f" % [x[1], x[0]])))
	get_tree().quit()


## gli sganci degli altri e che cosa prendono: chi, quando, a quanti metri dalla nave, quanti nodi faceva lei
func _navi(b: Battaglia, e: Evento, r: PackedStringArray) -> void:
	if e.tipo == Evento.Tipo.SGANCIO:
		var g: GruppoMissione = b.gruppi.get(b.gruppo_di(e.chi))
		if g == null or g.nome == &"giocatore" or not g.compito.has("bersagli") or not b.per_nave.has(StringName(g.compito["bersagli"][0])):
			return
		var n: Nave = b.per_nave[StringName(g.compito["bersagli"][0])]
		r.append("%s@%.0f a %.0f m (%.0f nodi)" % [g.nome, b.secondi(), Compiti.piano(e.pos, n.pos), n.nodi])
	elif e.tipo == Evento.Tipo.SILURO_A_SEGNO or e.tipo == Evento.Tipo.NAVE_COLPITA:
		r.append("%s@%.0f prende %s%s" % [b.gruppo_di(e.da), b.secondi(), b.gruppo_di(e.chi), " (siluro)" if e.tipo == Evento.Tipo.SILURO_A_SEGNO else ""])


## cambia un valore della missione: negli elenchi si cerca per id
func _metti(dove: Variant, passi: PackedStringArray, valore: Variant) -> void:
	for k: int in passi.size():
		if dove is Array:
			var trovati: Array = (dove as Array).filter(func(x: Variant) -> bool: return x is Dictionary and x.get("id", "") == passi[k])
			assert(trovati.size() == 1, "non c'è: " + passi[k])
			dove = trovati[0]
		elif k == passi.size() - 1:
			dove[passi[k]] = valore
		else:
			dove = dove[passi[k]]


## dove sta ciascuno: gruppo×quanti [x y z], distanza dal giocatore, che cosa sta facendo; poi le cose a terra ancora in piedi
func _dove(b: Battaglia) -> void:
	var r: PackedStringArray = ["%4.0f io [%d %d %d] %.0f m/s, salute %.2f" % [b.secondi(), b.giocatore.pos.x, b.giocatore.pos.y, b.giocatore.pos.z, b.giocatore.tas, b.giocatore.salute]]
	for g: GruppoMissione in b.elenco:
		var a: Aereo = b.primo_di(g.nome)
		if a != null:
			r.append("%s×%d [%d %d %d] a %.0f %s" % [g.nome, b.in_scena(g.nome).size(), a.pos.x, a.pos.y, a.pos.z, (a.pos - b.giocatore.pos).length(), a.intento.nota])
	for n: Nave in b.navi:
		if n.classe == &"portaerei":
			r.append("%s [%d %d] %.0f nodi, integra %.2f%s" % [n.nome, n.pos.x, n.pos.z, n.nodi, n.integrita, ", affonda" if n.affonda else ""])
	r.append("in piedi %d di %d" % [b.installazioni.values().filter(func(x: Installazione) -> bool: return x.vivo).size(), b.installazioni.size()])
	print(" | ".join(r))


## una bomba in mare o a terra: quanto è lontana dalla cosa nemica più vicina
func _quanto_manca(b: Battaglia, e: Evento) -> String:
	var meglio: float = INF
	var chi: StringName = b.gruppo_di(e.chi)
	for n: Nave in b.navi:
		if n.squadra != b.giocatore.squadra and Compiti.piano(n.pos, e.pos) < meglio:
			meglio = Compiti.piano(n.pos, e.pos)
			chi = n.nome
	for x: Installazione in b.installazioni.values():
		if x.squadra != b.giocatore.squadra and Compiti.piano(x.pos, e.pos) < meglio:
			meglio = Compiti.piano(x.pos, e.pos)
			chi = x.nome
	return " a %.0f m da %s" % [meglio, chi]


## di che cosa è caduto: chi è «protetto» dalla storia non dovrebbe cadere mai, e questo dice da dove è passato il guaio
func _perche(b: Battaglia, chi: int) -> String:
	var a: Aereo = null
	for m: Mezzo in b.gruppi[b.gruppo_di(chi)].membri:
		if m.id == chi:
			a = m as Aereo
	if a == null:
		return "?"
	var d: Danni = a.danni as Danni
	if d.calore_massimo() >= 1.0:
		return "motore grippato"
	if d.piloti_vivi <= 0:
		return "pilota colpito"
	if d.parti_mancanti != 0:
		return "pezzi persi a %.1f g, stato %s" % [a.carico, Danni.Stato.keys()[d.stato]]
	return "stato %s, fuoco %.2f" % [Danni.Stato.keys()[d.stato], d.fuoco]
