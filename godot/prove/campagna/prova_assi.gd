extends Prova
## Gli assi nemici con nome: ogni asso c'è davvero nella sua missione, è un caccia nemico, la radio lo annuncia, abbatterlo di mano
## propria (e solo così) lascia il suo emblema, che poi si monta in officina.


## la partita di una missione, come la apre Sessione
func _missione_aperta(m: String) -> Battaglia:
	var b: Battaglia = Battaglia.new()
	b.missione = StringName(m)
	b.prepara(Campagna.missione(StringName(m)).duplicate(true), 1)
	return b


func prova_ogni_asso_e_un_caccia_nemico_annunciato_e_con_il_suo_emblema() -> void:
	verifica(AssiNemici.tutti().size() >= 6, "sei assi")
	var premi: Array = RegoleOfficina.catalogo()["emblemi_premio"]
	uguale(premi.size(), AssiNemici.tutti().size(), "un emblema a testa")
	for m: String in AssiNemici.tutti():
		var a: Dictionary = AssiNemici.di(StringName(m))
		var dati: Dictionary = Campagna.missione(StringName(m))
		var suo: Array = (dati["gruppi"] as Array).filter(func(g: Dictionary) -> bool: return g["id"] == a["gruppo"])
		uguale(suo.size(), 1, m + ": il suo gruppo")
		verifica(suo[0]["parte"] != dati["giocatore"]["parte"], m + ": è un nemico")
		verifica(suo[0]["ruolo"] == "caccia", m + ": è un caccia")
		var richiami: Array = (dati["inneschi"] as Array).filter(func(i: Dictionary) -> bool: return i["id"] == "asso_in_vista")
		uguale(richiami.size(), 1, m + ": l'annuncio alla radio")
		uguale(Campagna.battute(richiami[0]["allora"][0]), [StringName(m + ".radio.asso")] as Array[StringName], m + ": la sua battuta")
		var testo: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string("res://dati/campagna/testi/%s.json" % m)) as Dictionary)["testi"]
		verifica(str(testo[m + ".radio.asso"]["it"]).to_upper().contains(a["nome"]), m + ": la radio dice il nome")
		verifica(premi.has(AssiNemici.emblema(a["nome"])), m + ": emblema a catalogo")
		verifica(ResourceLoader.exists(ScritteAereo.EMBLEMI % AssiNemici.emblema(a["nome"])), m + ": emblema disegnato")
		verifica(ScritteAereo.FASCE.has(a["fascia"]), m + ": fascia")


func prova_la_radio_lo_annuncia_quando_si_avvicina() -> void:
	for m: String in AssiNemici.tutti():
		var b: Battaglia = _missione_aperta(m)
		var io: int = AssiNemici.id_in(b)
		verifica(io >= 0, m + ": il suo aereo c'è")
		verifica(AssiNemici.scritte(b, b.giocatore.id).is_empty(), m + ": chi gioca non si ridipinge")
		uguale(AssiNemici.scritte(b, io)["emblema"], AssiNemici.emblema(AssiNemici.di(StringName(m))["nome"]), m + ": porta il suo emblema")
		# lo si porta davanti a chi gioca, a venti secondi passati
		var gruppo: StringName = StringName(AssiNemici.di(StringName(m))["gruppo"])
		b.entra(gruppo)
		var sentite: Array[StringName] = []
		for passo: int in 30 * 60:
			var suo: Mezzo = b.mezzo(io)
			if suo != null and suo.vivo:
				suo.pos = b.giocatore.pos + Vector3(0, 0, -900)
			b.passo(ComandiVolo.new())
			b.passo_n += 1          # chi chiama passo porta avanti il conto (lo fa Sessione)
			for e: Evento in b.eventi:
				if e.tipo == Evento.Tipo.RADIO:
					sentite.append(e.nome)
			if sentite.has(StringName(m + ".radio.asso")):
				break
		verifica(sentite.has(StringName(m + ".radio.asso")), m + ": annunciato")


func prova_solo_se_lo_abbatti_tu_prendi_il_suo_emblema_e_lo_puoi_montare() -> void:
	var b: Battaglia = _missione_aperta("op2-m3")
	var id: int = AssiNemici.id_in(b)
	b.entra(&"zero")
	uguale(AssiNemici.preso(b), "", "in volo non è preso")
	var altro: Evento = b.evento(Evento.Tipo.ABBATTUTO, Vector3.ZERO, id)
	altro.da = -1
	b.conto.ascolta(altro, b)
	uguale(AssiNemici.preso(b), "", "abbattuto da altri non vale")
	altro.da = b.giocatore.id
	b.conto.ascolta(altro, b)
	uguale(AssiNemici.preso(b), "asso_kagami", "abbattuto da te")

	var c: Dictionary = DocumentoCarriera.vuoto()
	verifica(not RegoleOfficina.emblema_mio(c, "asso_kagami"), "prima non è tuo")
	uguale(RegoleOfficina.perche_no(c, "emblema:asso_kagami"), "no", "non si compra")
	var r: Dictionary = RegoleCarriera.fine_missione(c, {"missione": "op2-m3", "finito": true, "vinta": false, "secondi": 200, "asso": "asso_kagami"})
	uguale(r["asso"], "KAGAMI", "il rapporto lo dice")
	verifica(RegoleOfficina.monta(c, "f4f", "emblema", "asso_kagami", 1), "si monta")
	uguale(RegoleOfficina.spesi(c), 0, "non costa niente")
	r = RegoleCarriera.fine_missione(c, {"missione": "op2-m3", "finito": true, "vinta": false, "secondi": 200, "asso": "asso_kagami"})
	uguale(r["asso"], "", "la seconda volta non è una novità")


## la lama di KUROGANE aveva area zero: si vedevano solo punta e impugnatura
func prova_la_lama_di_kurogane_si_vede() -> void:
	var img: Image = Image.new()
	uguale(img.load_svg_from_string(FileAccess.get_file_as_string("res://interfaccia/emblemi/asso_kurogane.svg")), OK, "il disegno si legge")
	for p: Vector2i in [Vector2i(52, 72), Vector2i(72, 52), Vector2i(92, 32)]:     # a metà della lama, fra impugnatura e punta
		verifica(img.get_pixelv(p).v > 0.6, "lama chiara in %s" % p)
