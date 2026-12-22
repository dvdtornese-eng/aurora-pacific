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
	var b: Battaglia = Battaglia.new()
	b.prepara(Campagna.missione(&"op2-g1").duplicate(true), 1)
	var chi: PilotaFinto = PilotaMissione.per(&"op2-g1", 1)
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
	verifica(b.storia.scattati.has(&"mi_seguono"), "rispondono al segno")
	uguale(b.esito, &"vittoria", "e si esce dalla zona")
	verifica(b.vivi(&"tardi") > 0, "con almeno uno di loro dietro")
	uguale(b.storia.stelle(b)[2], true, "è la terza stella")


## in sei portano il siluro: ne arrivano almeno tre solo se qualcuno si fa inseguire al posto loro
func prova_la_scorta_del_mattino() -> void:
	_si_vince_e_si_perde(&"op2-g2")


## un colpo solo basta: la coppia che scende sugli aerosiluranti li lascia e si gira verso chi ha sparato; se nessuno la tocca, uno brucia
func prova_un_colpo_e_ti_inseguono() -> void:
	for tocca: bool in [true, false]:
		var b: Battaglia = Battaglia.new()
		b.prepara(Campagna.missione(&"op2-g2").duplicate(true), 1)
		var chi: PilotaFinto = PilotaMissione.per(&"op2-g2", 1)
		chi.bravura = 0.6
		var fermo: ComandiVolo = ComandiVolo.new()
		var vicini: float = INF
		while not b.finita and b.secondi() < 68.0:
			b.eventi.clear()
			b.passo(chi.decidi(b) if tocca else fermo)
			b.passo_n += 1
			var alto: Aereo = b.primo_di(&"alti")
			if alto != null and b.storia.scattati.has(&"mi_guardano"):
				vicini = minf(vicini, (alto.pos - b.giocatore.pos).length())
		var caduti: int = 3 - b.vivi(&"kate2")
		if tocca:
			verifica(b.storia.scattati.has(&"mi_guardano"), "colpiti, cambiano bersaglio")
			uguale(b.gruppi[&"alti"].compito.get("gruppi", []), ["giocatore"], "e il bersaglio è chi ha sparato")
			verifica(vicini < 600.0, "gli vanno addosso (%.0f m)" % vicini)
			uguale(caduti, 0, "nessun aerosilurante cade")
		else:
			verifica(not b.storia.scattati.has(&"mi_guardano"), "chi vola dritto non li distrae")
			uguale(caduti, 1, "e un aerosilurante brucia")
