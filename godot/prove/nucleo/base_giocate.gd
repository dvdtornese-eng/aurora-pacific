extends Prova
## Gioca una missione intera senza grafica con il pilota finto: gli stessi comandi di una mano vera.

const COSTO_MASSIMO: float = 4.0     ## ms a passo in media sulla macchina delle prove (qui 1,2): oltre, qualcosa si è rotto

const NON_VINTA: Array[StringName] = [&"sconfitta", &"abbandono"]     ## chi vola dritto e basta perde, o esce dall'area


func _gioca(id: StringName, bravura: float, seme: int, difficolta: String = "medio", senza_bordo: bool = false) -> Battaglia:
	var dati: Dictionary = Campagna.missione(id).duplicate(true)
	dati["difficolta"] = difficolta
	if senza_bordo:                       # nessuno lo richiama: si guarda come finisce la battaglia senza di lui
		(dati["area"] as Dictionary).erase("richiamo")
	var b: Battaglia = Battaglia.new()
	b.prepara(dati, seme)
	var chi: PilotaFinto = PilotaMissione.per(id, seme)
	chi.bravura = bravura
	var inizio: int = _lavoro_us()
	while not b.finita and b.secondi() < 600.0:
		b.eventi.clear()
		b.passo(chi.decidi(b))
		b.passo_n += 1
	var costo: float = (_lavoro_us() - inizio) * 0.001 / b.passo_n
	nota("%s, bravura %.1f, seme %d: %s in %.0f s, stelle %s, %.2f ms a passo" % [id, bravura, seme, b.esito, b.secondi(), b.storia.stelle(b), costo])
	verifica(b.finita, "%s finisce" % id)
	verifica(costo < COSTO_MASSIMO, "%s costa %.2f ms a passo" % [id, costo])
	return b


## il minimo di ogni missione nuova (prove/campagna/prova_op7.gd e simili: un metodo per missione): chi gioca vince, chi vola dritto no.
## Quante volte si vince lo misura strumenti/campagna/semi.sh su otto semi
## Una partita sola non basta: una missione che si vince 8 volte su 10 cambierebbe verdetto a ogni ritocco delle regole. Ne servono due
## vinte su tre semi; se le prime due sono vinte la terza non si gioca. Restituisce la prima vinta
func _si_vince_e_si_perde(id: StringName, bravura: float = 0.6, seme: int = 1) -> Battaglia:
	var b: Battaglia = null
	var vinte: int = 0
	for k: int in 3:
		var prova: Battaglia = _gioca(id, bravura, seme + k)
		if prova.esito == &"vittoria":
			vinte += 1
			if vinte == 1:
				b = prova                  # la prima vinta è quella che si guarda da vicino
		elif b == null:
			b = prova
		if vinte == 2 or k - vinte == 1:
			break                          # deciso: due vinte, o due perse
	verifica(vinte == 2, "%s: chi gioca vince due volte su tre (vinte %d)" % [id, vinte])
	verifica(_gioca(id, 0.0, seme).esito in NON_VINTA, "%s: chi non fa niente non vince" % id)
	return b


## microsecondi di lavoro di questo processo: quelli passati ad aspettare la macchina occupata non contano. Dove il sistema non lo dice (Mac), l'orologio
static func _lavoro_us() -> int:
	var f: FileAccess = FileAccess.open("/proc/thread-self/schedstat", FileAccess.READ)
	return f.get_line().get_slice(" ", 0).to_int() / 1000 if f != null else Time.get_ticks_usec()
