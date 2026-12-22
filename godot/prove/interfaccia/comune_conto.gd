extends RefCounted
## Aiuti delle prove di carriera e conto: cartelle usa e getta, attesa di una condizione, un volo di esempio.


static func cartella(nome: String) -> String:
	var via: String = "user://prove_conto/%s-%d" % [nome, randi()]
	svuota(via)
	DirAccess.make_dir_recursive_absolute(via)
	return via


static func svuota(via: String) -> void:
	if not DirAccess.dir_exists_absolute(via):
		return
	for f: String in DirAccess.get_files_at(via):
		DirAccess.remove_absolute(via.path_join(f))
	DirAccess.remove_absolute(via)


static func scrivi_file(file: String, testo: String) -> void:
	var f: FileAccess = FileAccess.open(file, FileAccess.WRITE)
	f.store_string(testo)
	f.close()


## vero appena la condizione lo è, falso dopo `secondi`
static func aspetta(condizione: Callable, secondi: float = 6.0) -> bool:
	var fine: int = Time.get_ticks_msec() + int(secondi * 1000.0)
	while not condizione.call() and Time.get_ticks_msec() < fine:
		await (Engine.get_main_loop() as SceneTree).process_frame
	return condizione.call()


static func pausa(secondi: float) -> void:
	await (Engine.get_main_loop() as SceneTree).create_timer(secondi, true, false, true).timeout


## una missione riuscita, con qualche abbattimento
static func volo(chiave: String, altro: Dictionary = {}) -> Dictionary:
	var e: Dictionary = {"missione": chiave, "vinta": true, "stelle": [1, 1, 0], "secondi": 300.0, "abbattuti": 2, "aereo": "f4f"}
	e.merge(altro, true)
	return e


## la carriera di `s` dopo un volo, scritta come fa Archivio
static func vola(s: ServizioConto, chiave: String, altro: Dictionary = {}) -> Dictionary:
	var c: Dictionary = s.leggi_carriera()
	var rapporto: Dictionary = RegoleCarriera.fine_missione(c, volo(chiave, altro))
	s.scrivi_carriera(c)
	return rapporto
