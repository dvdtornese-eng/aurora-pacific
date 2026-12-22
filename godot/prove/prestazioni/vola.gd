extends RefCounted
## Quanto passa da «Vola» al primo fotogramma del volo, e se mentre si legge il briefing il volto va a scatti perché il volo si carica in
## disparte. Due volte di fila: la prima da menu, la seconda tornando al menu. Le righe «COLLAUDO VOLA» stanno nel diario. (vola.json)

const BRIEFING: float = 8.0          ## secondi di lettura
const MISSIONE: StringName = &"op3-m1"


func pesa(_misura: Callable, _assesta: int) -> Array[Dictionary]:
	var giro: SceneTree = Engine.get_main_loop() as SceneTree
	var p: Principale = giro.current_scene as Principale
	var esito: Array[Dictionary] = []
	for volta: String in ["prima volta", "seconda volta"]:
		p.scegli(MISSIONE)
		await p.vai(&"briefing")
		var tempi: PackedFloat64Array = []
		var inizio: int = Time.get_ticks_usec()
		var prima: int = inizio
		while Time.get_ticks_usec() - inizio < int(BRIEFING * 1e6):
			await giro.process_frame
			var ora: int = Time.get_ticks_usec()
			tempi.append((ora - prima) / 1000.0)
			prima = ora
		var peggiore: float = tempi[tempi.size() - 1]
		var lunghi: int = 0
		for t: float in tempi:
			peggiore = maxf(peggiore, t)
			lunghi += 1 if t > 50.0 else 0
		tempi.sort()
		var via: int = Time.get_ticks_usec()
		await p.vai(&"volo")          # finisce quando il sipario comincia ad alzarsi
		var secondi: float = (Time.get_ticks_usec() - via) / 1e6
		print("COLLAUDO VOLA %s: da «Vola» al volo %.2f s; nel briefing fotogramma mediano %.1f ms, peggiore %.1f ms, oltre 50 ms %d su %d" % [
			volta, secondi, tempi[tempi.size() / 2], peggiore, lunghi, tempi.size()])
		esito.append({"parte": "da «Vola» al volo, " + volta, "gpu_ms": snappedf(secondi * 1000.0, 1.0), "ms": peggiore, "chiamate": 0, "risparmio_ms": 0.0})
		await p.vai(&"menu")
	return esito
