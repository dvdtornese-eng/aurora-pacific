extends RefCounted
## Chi occupa la scheda grafica? A scena ferma si spegne una parte per volta e si rimisura: la differenza è il suo peso.
## Lo chiama il collaudo nelle tappe con "pesi" (pesi.json). Le parti si guastano a vicenda i risultati se si spengono insieme.

var _assesta: int = 30


## `misura` restituisce {"gpu_ms", "ms", "chiamate"}. Il risultato: una voce per parte, con quanto si risparmia senza.
## `assesta`: fotogrammi buttati dopo ogni cambio, perché TAA e nuvole mescolano quelli di prima
func pesa(misura: Callable, assesta: int) -> Array[Dictionary]:
	_assesta = assesta
	var giro: SceneTree = Engine.get_main_loop() as SceneTree
	var volo: ScenaVolo = (giro.current_scene as Principale).attuale as ScenaVolo
	if volo == null:
		push_error("pesi: non si sta volando, la partita è finita prima della misura")
		return []
	giro.paused = true
	var intero: Dictionary = await _dopo(giro, misura)
	var esito: Array[Dictionary] = [{"parte": "tutto acceso", "gpu_ms": intero["gpu_ms"], "ms": intero["ms"], "chiamate": intero["chiamate"], "risparmio_ms": 0.0}]
	for v: Array in _parti(volo):
		var oggetto: Object = v[1]
		if oggetto == null:
			continue
		var campi: Dictionary = v[2] if v[2] is Dictionary else {v[2]: v[3]}
		var prima: Dictionary = {}
		for campo: StringName in campi:
			prima[campo] = oggetto.get(campo)
		if prima == campi:           # in questo profilo è già così
			continue
		for campo: StringName in campi:
			oggetto.set(campo, campi[campo])
		var m: Dictionary = await _dopo(giro, misura)
		for campo: StringName in campi:
			oggetto.set(campo, prima[campo])
		esito.append({"parte": v[0], "gpu_ms": m["gpu_ms"], "ms": m["ms"], "chiamate": m["chiamate"], "risparmio_ms": snappedf(intero["gpu_ms"] - m["gpu_ms"], 0.01)})
	# la stessa misura di partenza: se è cambiata, la scheda si è scaldata o rallentata e i pesi valgono poco
	var fine: Dictionary = await _dopo(giro, misura)
	esito.append({"parte": "tutto acceso, alla fine", "gpu_ms": fine["gpu_ms"], "ms": fine["ms"], "chiamate": fine["chiamate"], "risparmio_ms": snappedf(intero["gpu_ms"] - fine["gpu_ms"], 0.01)})
	giro.paused = false
	return esito


func _dopo(giro: SceneTree, misura: Callable) -> Dictionary:
	for i: int in _assesta:
		await giro.process_frame
	return await misura.call()


## [nome, oggetto, campo, valore da provare] oppure [nome, oggetto, {campo: valore, …}]
func _parti(volo: ScenaVolo) -> Array[Array]:
	var vista: Viewport = volo.get_viewport()
	var ambiente: Environment = (volo.pezzi[&"cielo"].find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment
	var sole: DirectionalLight3D = volo.pezzi[&"cielo"].find_children("*", "DirectionalLight3D", true, false)[0] as DirectionalLight3D
	var nubi: Object = volo.pezzi[&"nuvole"].get(&"_effetto")
	return [
		["senza nuvole (calcolo)", nubi, &"enabled", false],
		["senza nuvole (disegno)", volo.pezzi[&"nuvole"], &"visible", false],
		["nuvole a un quarto di risoluzione", nubi, &"scala", 0.25],
		["nuvole con metà passi", nubi, &"passi", int(nubi.get(&"passi")) / 2 if nubi != null else 0],
		["nuvole con 3 passi di luce", nubi, &"passi_luce", 3],
		["senza ombre del sole", sole, &"shadow_enabled", false],
		["senza SSAO", ambiente, &"ssao_enabled", false],
		["senza bagliore", ambiente, &"glow_enabled", false],
		["senza TAA", vista, &"use_taa", false],
		["senza mare", volo.pezzi.get(&"oceano"), &"visible", false],
		["senza isole", volo.pezzi.get(&"isole"), &"visible", false],
		["senza effetti", volo.pezzi.get(&"effetti"), &"visible", false],
		["senza aerei e navi", volo.palcoscenico, &"visible", false],
		["senza strumenti a schermo", volo.pezzi.get(&"interfaccia"), &"visible", false],
		["ingrandimento semplice (senza MetalFX o FSR2)", vista, &"scaling_3d_mode", Viewport.SCALING_3D_MODE_BILINEAR],
		["TAA e ingrandimento semplice", vista, {&"scaling_3d_mode": Viewport.SCALING_3D_MODE_BILINEAR, &"use_taa": true}],
		["TAA e FSR1", vista, {&"scaling_3d_mode": Viewport.SCALING_3D_MODE_FSR, &"use_taa": true}],
		["FSR2", vista, &"scaling_3d_mode", Viewport.SCALING_3D_MODE_FSR2],
		["3D a piena risoluzione", vista, &"scaling_3d_scale", 1.0],
		["3D a due terzi di risoluzione", vista, &"scaling_3d_scale", 0.67],
		["3D a metà risoluzione", vista, &"scaling_3d_scale", 0.5],
	]
