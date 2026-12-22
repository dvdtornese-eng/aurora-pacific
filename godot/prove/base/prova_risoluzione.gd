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


func prova_non_balla() -> void:
	for si_sa: bool in [true, false]:
		var r: Risoluzione.Regolatore = Risoluzione.Regolatore.new(1.0, 0.5)
		var cambi: int = _vola(r, 600.0, 24.0, si_sa)
		verifica(cambi <= (2 if si_sa else 12), "dieci minuti allo stesso carico: %d cambi (tempo noto: %s)" % [cambi, si_sa])


func prova_risale_quando_avanza() -> void:
	for si_sa: bool in [true, false]:
		var r: Risoluzione.Regolatore = Risoluzione.Regolatore.new(1.0, 0.5)
		_vola(r, 20.0, 45.0, si_sa)
		verifica(r.scala <= 0.58, "vicino alle nuvole scende (%.2f)" % r.scala)
		_vola(r, 180.0, 9.0, si_sa)
		vicino(r.scala, 1.0, 0.001, "e poi risale fino in cima (tempo noto: %s)" % si_sa)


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
