extends Node
## Gioca una missione nel motore vero, senza grafica, e guarda la storia: è il confronto con la prova a secco.
## Il pilota automatico «ascolta»: quando si apre un obiettivo va ad aiutare chi ha chiesto, come farebbe una persona.
##   godot --headless --path godot res://prove/campagna/gioca_vero.tscn -- --missione=op3-m1 --bravura=0.6 --seme=1 [--difficolta=medio] [--ascolta=salva_tre:zero_b,difendi:kate,...] [--radio]
## Dice in poche righe: esito, obiettivi, chi cade e quando, silenzi lunghi, battute mute perché chi doveva dirle è già caduto.

const SILENZIO: float = 35.0          ## secondi: oltre, la radio sembra rotta (la prova a secco si ferma a 45)


func _ready() -> void:
	var o: Dictionary[String, String] = {}
	for a: String in OS.get_cmdline_user_args():
		o[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1)
	var dati: Dictionary = Campagna.missione(StringName(o.get("missione", "op3-m1"))).duplicate(true)
	dati["difficolta"] = o.get("difficolta", "medio")
	var aiuti: PackedStringArray = o.get("ascolta", "").split(",", false)      # obiettivo:gruppo, in ordine di importanza
	var b: Battaglia = Battaglia.new()
	b.prepara(dati, o.get("seme", "1").to_int())
	var chi: PilotaFinto = PilotaFinto.new()
	chi.bravura = o.get("bravura", "0.6").to_float()
	var dette: Array[Array] = []           # [quando, battuta]
	var caduti: PackedStringArray = []
	var mute: PackedStringArray = []
	var giri: Dictionary[String, int] = {}
	while b.secondi() < 700.0 and not b.finita:
		b.eventi.clear()
		chi.preferiti.clear()
		for x: String in aiuti:
			if b.storia.stati.get(x.get_slice(":", 0), &"") == &"aperto":
				chi.preferiti.append(StringName(x.get_slice(":", 1)))
		b.passo(chi.decidi(b))
		b.passo_n += 1
		var sentite: Array[StringName] = []
		for e: Evento in b.eventi:
			if e.tipo == Evento.Tipo.RADIO:
				sentite.append(e.nome)
				dette.append([b.secondi(), String(e.nome).get_slice(".", 2)])
			elif e.tipo == Evento.Tipo.ABBATTUTO:
				var g: GruppoMissione = b.gruppi.get(b.gruppo_di(e.chi))
				if g != null and g.squadra == b.giocatore.squadra:
					caduti.append("%s@%.0f da %s (%s%s)" % [g.nome, b.secondi(), b.gruppo_di(e.da), _perche(b, e.chi), ", era protetto" if b.secondi() < g.protetto_fino else ""])
		for i: Dictionary in dati["inneschi"]:
			var id: String = i["id"]
			if b.storia.volte.get(id, 0) == giri.get(id, 0):
				continue
			giri[id] = b.storia.volte[id]
			for a: Dictionary in i["allora"]:
				if a["tipo"] == "radio" and not Campagna.battute(a).any(func(k: StringName) -> bool: return k in sentite):
					mute.append("%s@%.0f (%s è caduto)" % [String(Campagna.battute(a)[0]).get_slice(".", 2), b.secondi(), a.get("da", "?")])
	var silenzi: PackedStringArray = []
	for k: int in range(1, dette.size()):
		if float(dette[k][0]) - float(dette[k - 1][0]) > SILENZIO:
			silenzi.append("%.0f s fra %s e %s" % [float(dette[k][0]) - float(dette[k - 1][0]), dette[k - 1][1], dette[k][1]])
	var perso: String = "" if b.finita else " (MAI FINITA)"
	print("%s bravura %s seme %s %s: %s a %.0f s%s, salute %.2f, stelle %s, obiettivi %s" % [o.get("missione", "op3-m1"), o.get("bravura", "0.6"), o.get("seme", "1"), dati["difficolta"], b.esito, b.secondi(), perso, b.giocatore.salute, b.storia.stelle(b), b.storia.stati])
	print("   caduti: %s" % ", ".join(caduti))
	print("   battute mute: %s" % ", ".join(mute))
	print("   silenzi: %s" % ", ".join(silenzi))
	if o.has("radio"):
		print("   radio: %s" % " ".join(dette.map(func(x: Array) -> String: return "%s@%.0f" % [x[1], x[0]])))
	get_tree().quit()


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
