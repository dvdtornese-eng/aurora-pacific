extends Prova
## Davide, 25/12: «ancora troppa vibrazione»: sotto la contraerea lo schermo dà una scossetta ogni tanto, non trema di continuo


func prova_sotto_tiro_scosse_rade() -> void:
	var copione: GDScript = load("res://regia/regia.gd")
	var regia: Node = copione.new()
	var passo: float = 1.0 / 60.0
	var scosse: int = 0
	var fermo: int = 0
	for i: int in 600:      # dieci secondi con una chiamata a ogni fotogramma, come con decine di canne puntate
		regia.set(&"_tempo", float(i) * passo)
		var era: float = regia.get(&"_colpo")
		regia.call(&"colpo_secco", 0.8)
		var ora: float = regia.get(&"_colpo")
		if ora > era:
			scosse += 1
		if ora <= 0.0:
			fermo += 1
		regia.set(&"_colpo", maxf(0.0, ora - passo / float(copione.get_script_constant_map()["COLPO_DURA"])))
	regia.free()
	verifica(scosse >= 6 and scosse <= 9, "una scossa ogni secondo e qualcosa (%d in 10 s)" % scosse)
	verifica(fermo >= 400, "per la maggior parte del tempo lo schermo è fermo (%d fotogrammi su 600)" % fermo)
	verifica(float(copione.get_script_constant_map()["COLPO_SCHERMO"]) * 390.0 <= 1.8, "e la scossa è piccola")


## iPhone e iPad nei due versi, computer: la scossa vale gli stessi punti in piedi e coricato
func prova_scossa_uguale_nei_due_versi() -> void:
	var quanta: float = float((load("res://regia/regia.gd") as GDScript).get_script_constant_map()["COLPO_SCHERMO"])
	for schermo: Vector2 in [Vector2(390, 844), Vector2(844, 390), Vector2(820, 1180), Vector2(1180, 820), Vector2(1920, 1080)]:
		var punti: float = quanta * schermo.y * Regia.lato_corto(schermo)
		vicino(punti, quanta * minf(schermo.x, schermo.y), 0.001, "%s: %.1f punti" % [schermo, punti])
