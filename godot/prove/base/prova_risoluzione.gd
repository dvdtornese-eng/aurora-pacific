extends Prova
## La scala del 3D segue la scheda grafica. 22/12, Mac di Davide a schermo intero (2880x1800): 40-51 fotogrammi al secondo in battaglia e 20
## vicino alle nuvole grandi, dove ne servono 60.

const OBIETTIVO: float = 1000.0 / 60.0


## una scheda che impiega `costo` ms a piena risoluzione e `fisso` ms di lavoro che non dipende dai pixel; `processore` ms per il resto
func _vola(r: Risoluzione.Regolatore, secondi: float, costo: float, si_sa: bool, processore: float = 5.0, fisso: float = 1.0) -> int:
	var cambi: int = 0
	var t: float = 0.0
	while t < secondi * 1000.0:
		var scheda: float = fisso + costo * r.scala * r.scala
		var ms: float = maxf(maxf(scheda, processore), OBIETTIVO)      # lo schermo a 60 Hz non va più svelto
		t += ms
		if r.senti(ms, scheda if si_sa else 0.0):
			cambi += 1
	return cambi


func prova_scende_quanto_serve() -> void:
	for si_sa: bool in [true, false]:
		var r: Risoluzione.Regolatore = Risoluzione.Regolatore.new(1.0, 0.5)
		_vola(r, 8.0, 24.0, si_sa)
		verifica(1.0 + 24.0 * r.scala * r.scala <= OBIETTIVO, "in 8 secondi torna a 60 (scala %.2f, tempo della scheda noto: %s)" % [r.scala, si_sa])
		verifica(r.scala >= 0.67, "senza buttare via risoluzione (%.2f)" % r.scala)


## ogni cambio ferma il gioco 130 ms: in dieci minuti di battaglia, col carico che va e viene, non più di due
func prova_in_volo_scende_e_basta() -> void:
	for si_sa: bool in [true, false]:
		var r: Risoluzione.Regolatore = Risoluzione.Regolatore.new(1.0, 0.5)
		var cambi: int = 0
		for giro: int in 10:
			cambi += _vola(r, 40.0, 24.0, si_sa)
			cambi += _vola(r, 20.0, 9.0, si_sa)
		verifica(cambi <= 2, "dieci minuti: %d cambi (tempo noto: %s)" % [cambi, si_sa])
		verifica(r.scala < 1.0, "resta dove regge il momento peggiore")


## quello che si impara in un volo serve al volo dopo: parte già dalla scala giusta, senza secondi lenti e senza cambi
func prova_il_volo_dopo_parte_giusto() -> void:
	for si_sa: bool in [true, false]:
		var primo: Risoluzione.Regolatore = Risoluzione.Regolatore.new(1.0, 0.5)
		_vola(primo, 300.0, 24.0, si_sa)
		verifica(primo.ha_imparato(), "ha imparato")
		vicino(primo.prossima(), primo.scala, 0.001, "stesso carico: si riparte da lì")
		var dopo: Risoluzione.Regolatore = Risoluzione.Regolatore.new(1.0, 0.5)
		dopo.parti_da(primo.prossima())
		uguale(_vola(dopo, 300.0, 24.0, si_sa), 0, "il secondo volo non cambia mai scala")
		var leggero: Risoluzione.Regolatore = Risoluzione.Regolatore.new(1.0, 0.5)
		leggero.parti_da(0.5)
		_vola(leggero, 300.0, 9.0, si_sa)
		vicino(leggero.prossima(), 0.58, 0.001, "un volo leggero: il prossimo parte un gradino più su")


func prova_un_volo_breve_non_insegna_niente() -> void:
	var r: Risoluzione.Regolatore = Risoluzione.Regolatore.new(1.0, 0.5)
	_vola(r, 10.0, 9.0, true)
	verifica(not r.ha_imparato(), "dieci secondi tranquilli non dicono quanto regge")


func prova_se_il_freno_e_il_processore_non_tocca_niente() -> void:
	var r: Risoluzione.Regolatore = Risoluzione.Regolatore.new(1.0, 0.5)
	uguale(_vola(r, 30.0, 6.0, true, 25.0), 0, "scheda scarica: la risoluzione non c'entra")
	r = Risoluzione.Regolatore.new(1.0, 0.5)
	_vola(r, 30.0, 6.0, false, 25.0)
	vicino(r.scala, 1.0, 0.001, "al buio prova una volta, non serve, torna su")


func prova_gli_intoppi_non_contano() -> void:
	var r: Risoluzione.Regolatore = Risoluzione.Regolatore.new(1.0, 0.5)
	for i: int in 200:
		verifica(not r.senti(900.0, 0.0), "un caricamento non è una scheda lenta")
	vicino(r.scala, 1.0, 0.001, "scala ferma")


func prova_limiti_dei_profili() -> void:
	for nome: String in ["low", "mobile", "medium", "high", "ultra"]:
		var p: ProfiloGrafico = load("res://profili/%s.tres" % nome) as ProfiloGrafico
		var r: Risoluzione.Regolatore = Risoluzione.Regolatore.new(Risoluzione.tetto(p, Vector2i(1280, 720)), p.scala_minima)
		vicino(r.scala, p.scala_3d, 0.001, nome + ": su uno schermo piccolo si parte dalla scala del profilo")
		_vola(r, 120.0, 200.0, true, 5.0, 0.0)
		vicino(r.scala, p.scala_minima, 0.001, nome + ": e non si va sotto la minima")
	var high: ProfiloGrafico = load("res://profili/high.tres") as ProfiloGrafico
	var retina: float = Risoluzione.tetto(high, Vector2i(2880, 1800))
	verifica(2880.0 * 1800.0 * retina * retina <= high.pixel_3d_max * 1.001, "Mac Retina a schermo intero: il 3D parte entro il limite (scala %.2f)" % retina)
