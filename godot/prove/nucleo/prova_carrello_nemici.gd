extends Prova
## Richiesta di Davide (18/12): «gli avversari giocano coi carrelli abbassati: devi prevedere un cervello che capisca da solo queste
## cose». In partita, chi ha il carrello che rientra lo tiene giù solo a terra, in decollo e in finale: mai per aria a combattere.

const ALTO_M: float = 300.0       ## sopra quest'altezza da terra o dal mare le ruote devono essere dentro
const SECONDI: float = 200.0


func _guarda(dati: Dictionary, chi: Variant, nome: String) -> void:
	dati["senza_danni"] = true
	var b: Battaglia = Battaglia.new()
	b.prepara(dati, 2)
	var visti: Dictionary[int, bool] = {}
	var sbagliati: Dictionary[int, String] = {}
	for i: int in int(SECONDI / Partita.DT):
		if b.finita:
			break
		b.eventi.clear()
		b.passo(chi.decidi(b))
		b.passo_n += 1
		if i % 60 != 0:
			continue
		for a: Aereo in b.aerei:
			if a.giocatore or not a.vivo or a.a_terra or a.secondi_carrello <= 0.0:
				continue
			if a.pos.y - maxf(b.mondo.quota_suolo(a.pos.x, a.pos.z), 0.0) < ALTO_M:
				continue
			visti[a.id] = true
			if a.carrello > 0.05 and not sbagliati.has(a.id):
				sbagliati[a.id] = "%s %s a %.0f s, %.0f m" % [a.tipo, b.gruppo_di(a.id), b.secondi(), a.pos.y]
	verifica(visti.size() >= 3, "%s: in volo si vedono aerei col carrello che rientra (%d)" % [nome, visti.size()])
	uguale(sbagliati.values(), [] as Array[String], "%s: per aria le ruote sono dentro" % nome)


func prova_nelle_missioni() -> void:
	for id: StringName in [&"op1-m1", &"op4-m1", &"op5-m2"]:
		_guarda(Campagna.missione(id).duplicate(true), PilotaMissione.per(id, 2), String(id))


func prova_nella_battaglia_aperta() -> void:
	var m: Dictionary = Modi.missione(&"atollo", {"aereo": "f6f", "seme": 2})
	m["difficolta"] = "medio"
	_guarda(m, PilotaFinto.new(), "battaglia aperta")
