extends "res://prove/nucleo/base_giocate.gd"
## Mar dei Coralli, giocate intere: chi gioca vince, chi vola dritto e basta no.


## la bomba si mette anticipando la nave, e i siluranti tornano tutti solo se qualcuno li difende
func prova_la_shoho() -> void:
	_si_vince_e_si_perde(&"op2-m3")


## i siluranti si prendono bassi, dove rallentano: a chi li aspetta altrove la nave affonda
func prova_la_lady_lex() -> void:
	_si_vince_e_si_perde(&"op2-m4")


## il ponte resta intero solo se qualcuno rompe il gruppo dei picchiatori, e dopo l'ordine si vince andandosene
func prova_ultima_pattuglia() -> void:
	_si_vince_e_si_perde(&"op2-g1")


## dopo l'ordine gli ultimi tre restano sulla nave: vengono via solo se qualcuno batte le ali accanto a loro, ed è la terza stella
func prova_chi_batte_le_ali_li_porta_via() -> void:
	# rispondere rispondono sempre; che uno di loro torni vivo dipende anche dai Wildcat: basta una partita su tre
	var stella: bool = false
	for seme: int in [1, 2, 3]:
		var b: Battaglia = _batte_le_ali(seme)
		verifica(b.storia.scattati.has(&"mi_seguono"), "seme %d: rispondono al segno" % seme)
		stella = b.esito == &"vittoria" and b.vivi(&"tardi") > 0 and b.storia.stelle(b)[2]
		if stella:
			break
	verifica(stella, "si esce dalla zona con almeno uno di loro dietro: è la terza stella")


func _batte_le_ali(seme: int) -> Battaglia:
	var b: Battaglia = Battaglia.new()
	b.prepara(Campagna.missione(&"op2-g1").duplicate(true), seme)
	var chi: PilotaFinto = PilotaMissione.per(&"op2-g1", seme)
	chi.bravura = 0.6
	var saluta_da: int = -1
	while not b.finita and b.secondi() < 600.0:
		b.eventi.clear()
		var c: ComandiVolo = chi.decidi(b)
		var loro: Aereo = b.primo_di(&"tardi")
		if b.giocatore.vivo and loro != null and b.storia.scattati.has(&"girano_ancora") and not b.storia.scattati.has(&"mi_seguono"):
			if saluta_da < 0 or b.passo_n - saluta_da > 160:
				c.azzera()
				chi._in_piano(b, b.giocatore, c, loro.pos + loro.vel * 4.0, loro.pos.y + 60.0)
				c.manetta = 1.0
				saluta_da = b.passo_n if (loro.pos - b.giocatore.pos).length() < 700.0 else -1
			else:
				c.rollio = 1.0 if (b.passo_n - saluta_da) % 80 < 40 else -1.0
		b.passo(c)
		b.passo_n += 1
	return b


## in sei portano il siluro: ne arrivano almeno tre solo se qualcuno si fa inseguire al posto loro
func prova_la_scorta_del_mattino() -> void:
	_si_vince_e_si_perde(&"op2-g2")


## un colpo solo basta: la coppia che scende sugli aerosiluranti li lascia e si gira verso chi ha sparato; se nessuno la tocca, uno brucia.
## Quanto si avvicinano dipende da dove scappa chi ha sparato: in due partite su tre almeno, a meno di seicento metri
func prova_un_colpo_e_ti_inseguono() -> void:
	var addosso: int = 0
	for seme: int in [1, 2, 3]:
		var b: Battaglia = Battaglia.new()
		b.prepara(Campagna.missione(&"op2-g2").duplicate(true), seme)
		var chi: PilotaFinto = PilotaMissione.per(&"op2-g2", seme)
		chi.bravura = 0.6
		var vicini: float = INF
		var bersaglio: Array = []
		while not b.finita and b.secondi() < 68.0:
			b.eventi.clear()
			b.passo(chi.decidi(b))
			b.passo_n += 1
			var alto: Aereo = b.primo_di(&"alti")
			if alto != null and b.storia.scattati.has(&"mi_guardano") and not b.storia.scattati.has(&"alti_via"):
				bersaglio = b.gruppi[&"alti"].compito.get("gruppi", [])
				vicini = minf(vicini, (alto.pos - b.giocatore.pos).length())
		verifica(b.storia.scattati.has(&"mi_guardano"), "colpiti, cambiano bersaglio")
		uguale(bersaglio, ["giocatore"], "e il bersaglio è chi ha sparato")
		uguale(b.vivi(&"kate2"), 3, "nessun aerosilurante cade")
		if vicini < 600.0:
			addosso += 1
	verifica(addosso >= 2, "gli vanno addosso (%d partite su 3)" % addosso)
	var fermo: Battaglia = Battaglia.new()
	fermo.prepara(Campagna.missione(&"op2-g2").duplicate(true), 1)
	while not fermo.finita and fermo.secondi() < 68.0:
		fermo.eventi.clear()
		fermo.passo(ComandiVolo.new())
		fermo.passo_n += 1
	verifica(not fermo.storia.scattati.has(&"mi_guardano"), "chi vola dritto non li distrae")
	uguale(fermo.vivi(&"kate2"), 2, "e un aerosilurante brucia")


## il cacciatorpediniere resta nella rada solo se i siluranti ci arrivano tutti e con i cannoni fermi
func prova_la_rada_di_tulagi() -> void:
	_si_vince_e_si_perde(&"op2-m2")


## chi torna basso a guardare manda sei siluranti sulla nave che scappa; chi si fida dei racconti ne manda tre, e lei se ne va
func prova_chi_guarda_decide_dove_vanno_i_siluranti() -> void:
	for guarda: bool in [true, false]:
		var b: Battaglia = Battaglia.new()
		b.prepara(Campagna.missione(&"op2-m2").duplicate(true), 1)
		var chi: PilotaFinto = PilotaMissione.per(&"op2-m2", 1)
		chi.bravura = 0.6
		var fermo: ComandiVolo = ComandiVolo.new()
		while not b.finita and b.secondi() < 170.0 and not b.storia.scattati.has(&"siluranti_tutti") and not b.storia.scattati.has(&"non_risponde"):
			b.eventi.clear()
			b.passo(chi.decidi(b) if guarda else fermo)
			b.passo_n += 1
		uguale(b.storia.scattati.has(&"visto"), guarda, "le navi si vedono solo tornando indietro bassi")
		for _i: int in 4:
			b.passo(fermo)
			b.passo_n += 1
		uguale(b.in_scena(&"siluria").size() + b.in_scena(&"silurib").size(), 6 if guarda else 3, "e i siluranti vanno dove dice chi ha guardato")


## il rapporto arriva solo a chi va a vedere le navi e poi passa basso e lento sul ponte
func prova_due_portaerei_forse() -> void:
	_si_vince_e_si_perde(&"op2-s1")


## sul ponte si passa bassi e piano: troppo veloci il foglio finisce in mare, e bisogna rifare il giro
func prova_il_foglio_cade_solo_se_si_va_piano() -> void:
	for veloce: bool in [true, false]:
		var b: Battaglia = Battaglia.new()
		b.prepara(Campagna.missione(&"op2-s1").duplicate(true), 1)
		var chi: PilotaFinto = PilotaMissione.per(&"op2-s1", 1)
		chi.bravura = 0.6
		var passati: bool = false
		while not b.finita and b.secondi() < 430.0 and not passati:
			b.eventi.clear()
			var c: ComandiVolo = chi.decidi(b)
			if veloce and b.storia.scattati.has(&"casa"):
				c.manetta = 1.0
				c.emergenza = true
				c.freno = false
			b.passo(c)
			b.passo_n += 1
			passati = b.storia.scattati.has(&"consegnato") or b.storia.scattati.has(&"troppo_veloce")
		uguale(b.storia.scattati.has(&"troppo_veloce"), veloce, "a tutta manetta il foglio non si lancia")
		uguale(b.storia.scattati.has(&"consegnato"), not veloce, "piano sì")


## il primo contatto è un amico, il secondo no: chi va a guardare li distingue
func prova_l_occhio_sopra_la_flotta() -> void:
	_si_vince_e_si_perde(&"op2-s2")


## chi si mette accanto al ricognitore lo salva; chi tira dritto sente il compagno sparargli, e la seconda stella è persa
func prova_chi_non_guarda_perde_un_amico() -> void:
	for guarda: bool in [true, false]:
		var b: Battaglia = Battaglia.new()
		b.prepara(Campagna.missione(&"op2-s2").duplicate(true), 1)
		var chi: PilotaFinto = PilotaMissione.per(&"op2-s2", 1)
		chi.bravura = 0.6
		var dritto: ComandiVolo = ComandiVolo.new()
		dritto.manetta = 0.7
		while not b.finita and b.secondi() < 120.0 and not b.storia.scattati.has(&"un_altro"):
			b.eventi.clear()
			b.passo(chi.decidi(b) if guarda else dritto)
			b.passo_n += 1
		uguale(b.storia.scattati.has(&"riconosciuto"), guarda, "lo riconosce solo chi gli va accanto")
		uguale(b.storia.scattati.has(&"era_nostro"), not guarda, "a chi esita il compagno non dà tempo")
		var amico: Aereo = b.primo_di(&"amico")
		uguale(amico != null and amico.vivo, guarda, "il ricognitore resta in volo")
