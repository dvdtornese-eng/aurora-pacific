extends Prova
## La scuola di volo: nove passi in fila, ognuno finisce quando la cosa è fatta, e nessuno resta fermo.

const AEREI: Array[String] = ["f6f", "f4u", "p38", "p40", "sbd", "a6m"]


func _apri(aereo: String, seme: int) -> Battaglia:
	var b: Battaglia = Battaglia.new()
	b.prepara(Modi.missione(&"scuola", {"aereo": aereo, "seme": seme}), seme)
	return b


## vola la lezione fino in fondo; restituisce i secondi a cui è cominciato ogni passo
func _vola(b: Battaglia, p: PilotaScuola, fino: float) -> Dictionary:
	while not b.finita and b.secondi() < fino:
		b.eventi.clear()
		b.passo(p.decidi(b))
		b.passo_n += 1
	return b.storia.scattati


func prova_si_fa_tutta() -> void:
	for i: int in AEREI.size():
		var b: Battaglia = _apri(AEREI[i], i + 1)
		var s: Dictionary = _vola(b, PilotaScuola.new(), 700.0)
		var riga: PackedStringArray = []
		for x: Dictionary in ModoScuola.PASSI:
			verifica(s.has("fatto_" + x["id"]), "%s: il passo «%s» si fa" % [AEREI[i], x["id"]])
			riga.append("%s %d" % [x["id"], s.get("p_" + x["id"], -1.0)])
		print("  %s: %s, a terra %d, fine %d s, stelle %s" % [AEREI[i], ", ".join(riga), s.get("fatto_casa", -1.0), b.secondi(), b.storia.stelle(b)])
		uguale(b.esito, &"vittoria", "%s: la lezione finisce bene" % AEREI[i])
		verifica(b.secondi() <= 100.0, "%s: chi fa tutto subito finisce in meno di cento secondi, a una persona restano un minuto o due (%d s)" % [AEREI[i], b.secondi()])


## chi non riesce a fare una cosa va avanti lo stesso
func prova_non_ci_si_ferma() -> void:
	for x: String in ["su", "schivata"]:
		var b: Battaglia = _apri("f6f", 3)
		var p: PilotaScuola = PilotaScuola.new()
		p.pigro = StringName(x)
		var s: Dictionary = _vola(b, p, 140.0)
		var dopo: String = "p_giu" if x == "su" else "p_mira"
		verifica(s.get("fatto_" + x, INF) > s.get(dopo, INF), "«%s» non era fatto quando si è passati oltre" % x)
		verifica(s.has("p_mira"), "senza fare «%s» si arriva lo stesso a sparare" % x)


## chi tiene il dito giù e basta fa il giro della morte: il passo si deve fare lo stesso, e in fretta
func prova_chi_tiene_il_dito_fermo() -> void:
	for x: String in ["su", "giu"]:
		var b: Battaglia = _apri("f6f", 4)
		_vola(b, PilotaScuola.new(), 60.0)
		verifica(b.storia.scattati.get("fatto_" + x, 99.0) - b.storia.scattati["p_" + x] < 8.0, "«%s» fatto in pochi secondi" % x)


## i bersagli facili non sparano e si presentano davanti al muso
func prova_i_bersagli_sono_davanti() -> void:
	var b: Battaglia = _apri("f6f", 5)
	var p: PilotaScuola = PilotaScuola.new()
	while not b.storia.scattati.has("p_mira") and b.secondi() < 200.0:
		b.eventi.clear()
		b.passo(p.decidi(b))
		b.passo_n += 1
	var a: Aereo = b.gruppi[&"facile"].membri[0]
	var d: Vector3 = a.pos - b.giocatore.pos
	verifica(d.length() < 800.0 and b.giocatore.avanti().dot(d.normalized()) > 0.8, "è a tiro davanti (%d m, %.2f)" % [d.length(), b.giocatore.avanti().dot(d.normalized())])
	var spari: int = 0
	for i: int in 900:
		b.eventi.clear()
		b.passo(ComandiVolo.new())
		b.passo_n += 1
		spari += b.eventi.filter(func(e: Evento) -> bool: return e.tipo == Evento.Tipo.SPARO and e.chi == a.id).size()
	uguale(spari, 0, "e non spara")


## ogni passo ha il suo segno e la sua riga di aiuto per dito, tasti e controller
func prova_ogni_passo_si_spiega() -> void:
	Modi.missione(&"scuola", {"aereo": "f6f", "seme": 1})
	for x: Dictionary in ModoScuola.PASSI:
		for k: String in ["segno", "dito", "tasti", "pad"]:
			for l: String in Traduzioni.LINGUE:
				verifica(Campagna.testo(StringName("scuola.%s.%s" % [k, x["segno"]]), StringName(l)) != "", "%s.%s in %s" % [k, x["segno"], l])
