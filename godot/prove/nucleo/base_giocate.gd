extends Prova
## Gioca una missione intera senza grafica con il pilota finto: gli stessi comandi di una mano vera.

const COSTO_MASSIMO: float = 4.0     ## ms a passo in media sulla macchina delle prove (qui 1,2): oltre, qualcosa si è rotto

const NON_VINTA: Array[StringName] = [&"sconfitta", &"abbandono"]     ## chi vola dritto e basta perde, o esce dall'area


func _gioca(id: StringName, bravura: float, seme: int, difficolta: String = "medio", nave: StringName = &"", poi: StringName = &"", senza_bordo: bool = false) -> Battaglia:
	var dati: Dictionary = Campagna.missione(id).duplicate(true)
	dati["difficolta"] = difficolta
	if senza_bordo:                       # nessuno lo richiama: si guarda come finisce la battaglia senza di lui
		(dati["area"] as Dictionary).erase("richiamo")
	var b: Battaglia = Battaglia.new()
	b.prepara(dati, seme)
	var chi: PilotaFinto = PilotaMissione.per(id, seme) if PilotaMissione.COPIONI.has(id) else PilotaFinto.new()
	chi.bravura = bravura
	chi.nave = nave
	chi.poi = poi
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


## microsecondi di lavoro di questo processo: quelli passati ad aspettare la macchina occupata non contano. Dove il sistema non lo dice (Mac), l'orologio
static func _lavoro_us() -> int:
	var f: FileAccess = FileAccess.open("/proc/thread-self/schedstat", FileAccess.READ)
	return f.get_line().get_slice(" ", 0).to_int() / 1000 if f != null else Time.get_ticks_usec()
