extends "res://prove/nucleo/base_battaglia.gd"
## Sui grandi aerei si passa alle torrette e al traguardo di puntamento, e intanto l'aereo va da solo (R18-R20).


func _b25(gruppi: Array = [], carico: String = "bombe_500_x4", altro: Dictionary = {}) -> Battaglia:
	var io: Dictionary = {"tipo": "b25", "parte": "usa", "ruolo": "bombardiere", "pos": [0, 800, 0], "rotta": 0, "velocita": 82}
	if carico != "":
		io["carico"] = carico
	io.merge(altro, true)
	return _apri(_missione(gruppi, {"giocatore": io}))


func _zero(pos: Array, rotta: float) -> Dictionary:
	# chi vola dritto e non combatte: un bersaglio fermo nel suo modo di muoversi
	return _gruppo("zero", "a6m", "giappone", 1, pos, rotta, {"tipo": "rotta", "punti": [[0, 830, -100000]], "poi": "gira"}, {"velocita": 82})


func _al_posto(n: int, automatico: bool = false) -> ComandiVolo:
	var c: ComandiVolo = ComandiVolo.new()
	c.postazione = n
	c.automatico = automatico
	c.fuoco_automatico = automatico
	return c


func _passi(b: Battaglia, quanti: int, c: ComandiVolo) -> Array[Evento]:
	var tutti: Array[Evento] = []
	for i: int in quanti:
		b.eventi.clear()
		b.passo(c)
		b.passo_n += 1
		tutti.append_array(b.eventi)
	return tutti


func _indice(b: Battaglia, nome: StringName) -> int:
	for i: int in b.postazioni.posti.size():
		if b.postazioni.posti[i].nome == nome:
			return i + 1
	return 0


func prova_i_mitraglieri_lontani_senza_bersaglio_si_guardano_attorno_di_rado() -> void:
	var giro: Dictionary = {"tipo": "rotta", "punti": [[0, 3000, -100000]], "poi": "gira"}
	var b: Battaglia = _apri(_missione([_gruppo("vicini", "b17", "usa", 1, [600, 3000, 0], 0, giro), _gruppo("lontani", "b17", "usa", 1, [0, 3000, 6000], 0, giro)]))
	b.regole["lontani_di_rado"] = true
	for a: Aereo in b.aerei:
		for t: Armi.Torretta in (a.danni as Danni).armamento.torrette:
			t.attesa = 0.0
	_passi(b, 1, ComandiVolo.new())
	var riposi: Array[float] = []
	for a: Aereo in b.aerei:
		if not a.giocatore:
			riposi.append((a.danni as Danni).armamento.torrette[0].attesa)
	verifica(riposi.size() == 2 and is_equal_approx(riposi[0], 0.1) and is_equal_approx(riposi[1], 0.4), "vicino ogni 0,1 s, lontano ogni 0,4 s: %s" % [riposi])


func prova_i_posti_sono_quelli_che_l_aereo_monta() -> void:
	var b: Battaglia = _b25()
	_passi(b, 2, ComandiVolo.new())
	var nomi: Array = b.postazioni.posti.map(func(p: Postazioni.Posto) -> StringName: return p.nome)
	uguale(nomi, [&"dorsale", &"coda", &"puntamento"], "il B-25 di serie ha due torrette e il traguardo")
	var senza: Battaglia = _b25([], "")
	_passi(senza, 2, ComandiVolo.new())
	uguale(senza.postazioni.quanti(), 2, "senza carico il traguardo non c'è")
	var caccia: Battaglia = _apri(_missione([]))
	_passi(caccia, 2, _al_posto(1))
	uguale(caccia.postazioni.quanti(), 0, "su un caccia non ci si sposta")
	uguale(caccia.postazioni.attivo, 0, "e chiedere un posto non fa niente")


func prova_ogni_torretta_scritta_nei_dati_esiste_davvero() -> void:
	var armi: Armi = Armi.new()
	for tipo: StringName in DatiAerei.elenco(DatiAerei.CARTELLA):
		var posti: Array = DatiAerei.di(tipo).get("postazioni", [])
		if posti.is_empty():
			continue
		var nomi: Array = []
		var versioni: Array = [&""]
		versioni.append_array((DatiAerei.parte(tipo, "armamento").get("versioni", {}) as Dictionary).keys())
		for v: Variant in versioni:
			for t: Armi.Torretta in armi.armamento(tipo, StringName(v)).torrette:
				nomi.append(t.nome)
		for p: Dictionary in posti:
			if p.has("torretta"):
				verifica(nomi.has(p["torretta"]), "%s: «%s» non è fra le torrette" % [tipo, p["torretta"]])


func prova_il_copilota_tiene_la_quota_e_la_zona() -> void:
	var b: Battaglia = _b25([], "bombe_500_x4", {"pos": [0, 600, 0]})
	_passi(b, 60, ComandiVolo.new())
	var quota: float = b.giocatore.pos.y
	_passi(b, 1, _al_posto(1))
	_passi(b, 60 * 40, _al_posto(1))
	vicino(b.giocatore.pos.y, quota, 60.0, "la quota di quando ci si è alzati")
	verifica(absf(b.giocatore.bancata) < 0.3, "vola dritto, non si avvita: %.2f" % b.giocatore.bancata)
	verifica(Compiti.piano(b.giocatore.pos, b.centro()) < b.raggio(), "resta nella zona")


## Davide, 23/12: chi ha la barra in mano può schiantarsi; il copilota che porta l'aereo no
func prova_il_copilota_non_va_in_acqua() -> void:
	var b: Battaglia = _b25([], "bombe_500_x4", {"pos": [0, 110, 0]})
	_passi(b, 2, ComandiVolo.new())
	b.giocatore.vel.y = -30.0                     # ci si alza dal posto in piena picchiata, basso sul mare
	_passi(b, 60 * 12, _al_posto(1))
	verifica(b.giocatore.vivo, "è ancora in volo")
	verifica(b.giocatore.pos.y > 20.0, "si è ripreso: %.0f m" % b.giocatore.pos.y)


## 23/12: chi lasciava i comandi appena staccato dalla portaerei finiva in acqua
func prova_al_decollo_basso_e_lento_non_ci_si_alza() -> void:
	var b: Battaglia = _b25([], "bombe_500_x4", {"pos": [0, 20, 0], "velocita": 42})
	_passi(b, 2, ComandiVolo.new())
	b.postazioni.cambia(b, b.giocatore, 1)
	uguale(b.postazioni.attivo, 0, "a 20 m e 150 km/h si resta ai comandi")
	b.giocatore.pos.y = 90.0
	b.postazioni.cambia(b, b.giocatore, 1)
	uguale(b.postazioni.attivo, 1, "preso quota, ci si può alzare")


func prova_il_copilota_scende_con_chi_guida() -> void:
	var guida: Dictionary = _gruppo("guida", "b25", "usa", 1, [60, 900, -250], 0, {"tipo": "rotta", "punti": [[60, 500, -100000]], "poi": "gira"},
		{"velocita": 82, "ruolo": "bombardiere", "obbedisce": false})
	var b: Battaglia = _b25([guida], "bombe_500_x4", {"pos": [0, 900, 0]})
	_passi(b, 2, ComandiVolo.new())
	_passi(b, 60 * 40, _al_posto(1))
	var capo: Aereo = b.primo_di(&"guida")
	verifica(capo.pos.y < 700.0, "chi guida è sceso: %.0f m" % capo.pos.y)
	vicino(b.giocatore.pos.y, capo.pos.y, 60.0, "il copilota lo segue in quota")
	verifica(Compiti.piano(b.giocatore.pos, capo.pos) < 600.0, "e gli resta vicino: %.0f m" % Compiti.piano(b.giocatore.pos, capo.pos))


## op7-g1: sganciato il siluro non restava niente da segnare e l'aereo tirava dritto, senza mai uscire
func prova_scarico_il_copilota_va_dove_si_va_dopo() -> void:
	var b: Battaglia = _apri(_missione([], {"giocatore": {"tipo": "b25", "parte": "usa", "ruolo": "bombardiere", "pos": [0, 800, 0], "rotta": 0, "velocita": 82},
		"punti": {"campo": [5000, 800, 0]}, "obiettivi": [{"id": "lancia", "testo": "", "genere": "principale",
			"segna": [{"cosa": "nave", "col_carico": true}], "poi": [{"cosa": "campo", "casa": true}], "riesce": {"tipo": "tempo", "secondi": 100000}, "fallisce": {"tipo": "vivi", "gruppo": "giocatore", "al_massimo": 0}}]}))
	_passi(b, 2, ComandiVolo.new())
	var prima: float = Compiti.piano(b.giocatore.pos, b.luogo(&"campo"))
	_passi(b, 60 * 40, _al_posto(1))
	verifica(Compiti.piano(b.giocatore.pos, b.luogo(&"campo")) < prima - 1500.0, "va verso il campo: da %.0f a %.0f m" % [prima, Compiti.piano(b.giocatore.pos, b.luogo(&"campo"))])


func prova_la_torretta_spara_e_il_suo_mitragliere_tace() -> void:
	var b: Battaglia = _b25()
	_passi(b, 2, ComandiVolo.new())
	var n: int = _indice(b, &"coda")
	var c: ComandiVolo = _al_posto(n)
	c.fuoco = true
	var e: Array[Evento] = _passi(b, 60, c)
	var io: int = b.giocatore.id
	var spari: Array = e.filter(func(x: Evento) -> bool: return x.tipo == Evento.Tipo.SPARO and x.chi == io)
	verifica(spari.size() >= 6, "in un secondo la torretta di coda spara: %d colpi" % spari.size())
	verifica((spari[0] as Evento).pos.z > b.giocatore.pos.z, "i colpi partono dalla coda")
	var d: Danni = b.giocatore.danni as Danni
	uguale(d.armamento.torrette_occupate, 1 << b.postazioni.posto().torretta, "quel mitragliere non spara da sé")
	verifica(b.postazioni.sparando, "l'HUD sa che sta sparando")
	_passi(b, 2, ComandiVolo.new())
	uguale(b.postazioni.attivo, 0, "tornati a pilotare")
	uguale(d.armamento.torrette_occupate, 0, "e il mitragliere torna al suo posto")


func prova_la_barra_gira_la_mira_e_la_torretta_si_ferma_al_suo_settore() -> void:
	var b: Battaglia = _b25()
	_passi(b, 2, ComandiVolo.new())
	_passi(b, 1, _al_posto(_indice(b, &"dorsale")))
	var prima: float = b.postazioni.mira_lato
	var c: ComandiVolo = _al_posto(_indice(b, &"dorsale"))
	c.rollio = 1.0
	_passi(b, 30, c)
	vicino(wrapf(b.postazioni.mira_lato - prima, -PI, PI), Postazioni.GIRO * 0.5, 0.02, "mezzo secondo di barra a fondo")
	_passi(b, 1, _al_posto(_indice(b, &"coda")))
	c = _al_posto(_indice(b, &"coda"))
	c.rollio = 1.0
	_passi(b, 200, c)
	var p: Postazioni.Posto = b.postazioni.posto()
	var dentro: float = b.postazioni.direzione(b.giocatore).dot(b.giocatore.assetto_volo * p.asse)
	verifica(dentro >= p.coseno - 0.01, "la torretta di coda non gira oltre il suo settore: %.2f" % dentro)


func prova_chi_mira_vicino_al_nemico_lo_prende() -> void:
	# uno Zero dietro, poco sopra: la torretta di coda entrando lo cerca, e col dito spara da sé
	var b: Battaglia = _b25([_zero([0, 830, 380], 0)])
	_passi(b, 2, ComandiVolo.new())
	var n: int = _indice(b, &"coda")
	var e: Array[Evento] = _passi(b, 90, _al_posto(n, true))
	var z: Aereo = b.aerei.filter(func(a: Aereo) -> bool: return a.tipo == &"a6m")[0]
	uguale(b.postazioni.preso, z.id, "è nel mirino della torretta")
	verifica(_quanti(e, Evento.Tipo.SPARO) > 3, "lo sparo automatico apre il fuoco")
	verifica(e.any(func(x: Evento) -> bool: return x.tipo == Evento.Tipo.COLPO_AEREO and x.da == b.giocatore.id), "e lo colpisce")


## Davide, 24/12 12:52: un aiuto minimo, come per le armi sulle ali. Col nemico nel mirino ma di lato i colpi girano appena verso di lui
func prova_alla_torretta_l_aiuto_e_un_minimo() -> void:
	var b: Battaglia = _b25([_zero([30, 830, 380], 0)])
	_passi(b, 2, ComandiVolo.new())
	var n: int = _indice(b, &"coda")
	_passi(b, 1, _al_posto(n))
	var z: Aereo = b.aerei.filter(func(a: Aereo) -> bool: return a.tipo == &"a6m")[0]
	var io: Aereo = b.giocatore
	# le canne qualche grado di lato rispetto al nemico: con l'aiuto di prima i colpi andavano comunque su di lui
	var lui: Vector3 = (z.pos - io.pos).normalized()
	b.postazioni._rivolgi(io, lui.rotated(Vector3.UP, 0.06))
	var c: ComandiVolo = _al_posto(n)
	c.fuoco = true
	var colpi: int = 0
	var fuori: float = 0.0
	for i: int in 45:
		var e: Array[Evento] = _passi(b, 1, c)
		for x: Evento in e:
			if x.tipo == Evento.Tipo.SPARO and x.chi == io.id:
				colpi += 1
				fuori = maxf(fuori, x.verso.angle_to(b.postazioni.direzione(io)))
	uguale(b.postazioni.preso, z.id, "il nemico è nel mirino, di lato")
	verifica(colpi > 3, "la torretta spara (%d)" % colpi)
	verifica(fuori > 0.01 and fuori < 0.02 + b.presa.piega, "e i colpi girano poco, mai oltre il massimo (%.3f rad)" % fuori)


func prova_dal_traguardo_si_sgancia() -> void:
	var b: Battaglia = _b25()
	_passi(b, 2, ComandiVolo.new())
	var n: int = _indice(b, &"puntamento")
	_passi(b, 2, _al_posto(n))
	verifica(b.postazioni.al_traguardo(), "al traguardo")
	var prima: int = b.giocatore.carico_rimasto
	var c: ComandiVolo = _al_posto(n)
	c.sgancio = true
	_passi(b, 1, c)
	uguale(b.giocatore.carico_rimasto, prima - 1, "una bomba via")


func prova_a_terra_si_pilota() -> void:
	var b: Battaglia = _b25()
	_passi(b, 2, ComandiVolo.new())
	b.giocatore.a_terra = true
	b.postazioni.cambia(b, b.giocatore, 1)
	uguale(b.postazioni.attivo, 0, "a terra non ci si alza")


func prova_il_posto_entra_nel_replay() -> void:
	var r: Registrazione = Registrazione.new()
	var c: ComandiVolo = _al_posto(3)
	c.rollio = 0.5
	r.aggiungi(c)
	var d: ComandiVolo = ComandiVolo.new()
	r.leggi(0, d)
	uguale(d.postazione, 3, "il posto")
	vicino(d.rollio, c.rollio, 0.001, "e la barra")


func prova_stessi_comandi_stessa_partita() -> void:
	var impronte: Array[int] = []
	for giro: int in 2:
		var b: Battaglia = _b25([_zero([0, 830, 380], 0)])
		_passi(b, 2, ComandiVolo.new())
		var c: ComandiVolo = _al_posto(_indice(b, &"coda"), true)
		_passi(b, 120, c)
		c.rollio = -0.3
		_passi(b, 60, c)
		var copia: Battaglia = Copia.di(b) as Battaglia if giro == 1 else b
		_passi(copia, 120, c)
		impronte.append(_impronta(copia))
	uguale(impronte[1], impronte[0], "anche ripartendo da un ritratto")


## Davide, 29/12: «non posso cambiare la visuale delle mitragliatrici». Chi ha torrette nel modello di volo ha almeno un posto da occupare
func prova_chi_ha_un_mitragliere_ha_anche_il_suo_posto() -> void:
	var con_torrette: int = 0
	for tipo: StringName in DatiAerei.elenco(DatiAerei.CARTELLA):
		if (DatiAerei.parte(tipo, "armamento").get("torrette", []) as Array).is_empty():
			continue
		con_torrette += 1
		var posti: Array = DatiAerei.di(tipo).get("postazioni", [])
		verifica(posti.any(func(p: Dictionary) -> bool: return p.has("torretta")), "%s: ha le torrette ma nessun posto da mitragliere" % tipo)
	verifica(con_torrette >= 14, "gli aerei con torrette (%d)" % con_torrette)
