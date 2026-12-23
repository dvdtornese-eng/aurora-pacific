extends SceneTree
## Taglia l'esportazione web in pacchetti: <uscita>/index.pck (partenza) e <uscita>/pacchetti/<nome>.pck. In quale pacchetto va ogni
## file lo decide Taglio.di, la stessa regola che il gioco usa per chiederli.
##   godot --headless --path godot -s res://strumenti/pacchetti/dividi.gd -- ESPORTAZIONE USCITA
## L'esportazione è lo zip fatto da Godot (--export-pack Web nome.zip), già aperto in una cartella: risorse convertite per il browser.
## Leggere lo zip da qui costava due minuti: per ogni file Godot ne scorre l'elenco da capo.

const Regola := preload("res://comune/taglio.gd")   # per percorso: su una copia appena scaricata l'elenco delle classi non c'è ancora

var _da: String = ""


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	if a.size() < 2 or not DirAccess.dir_exists_absolute(a[0]):
		printerr("uso: … -- ESPORTAZIONE USCITA")
		quit(1)
		return
	_da = a[0]
	quit(_dividi(a[1]))


func _dividi(uscita: String) -> int:
	DirAccess.make_dir_recursive_absolute(uscita.path_join("pacchetti"))
	for f: String in DirAccess.get_files_at(uscita.path_join("pacchetti")):   # solo ciò che ha fatto questo strumento la volta prima
		if f.ends_with(".pck"):
			DirAccess.remove_absolute(uscita.path_join("pacchetti").path_join(f))
	var dove: Dictionary[StringName, PackedStringArray] = {}
	var messi: Dictionary[String, StringName] = {}
	var file: PackedStringArray = _elenco(_da)
	# prima i rimandi: X.import e X.remap dicono dove sta X convertito, che va nel pacchetto di X
	for f: String in file:
		if f.ends_with(".import") or f.ends_with(".remap"):
			var suo: StringName = Regola.di(f.get_basename())
			messi[f] = suo
			for via: String in _rimandi(f):
				messi[via] = suo
	for f: String in file:
		var n: StringName = messi[f] if messi.has(f) else Regola.di(f)
		if not dove.has(n):
			dove[n] = PackedStringArray()
		dove[n].append(f)
	var nomi: Array[StringName] = dove.keys()
	nomi.sort()
	for n: StringName in nomi:
		if n == Regola.MAI:
			continue
		var via: String = uscita.path_join("index.pck") if n == Regola.PARTENZA else uscita.path_join("pacchetti/%s.pck" % n)
		var p: PCKPacker = PCKPacker.new()
		if p.pck_start(via) != OK:
			printerr("non riesco a scrivere " + via)
			return 1
		var peso: int = 0
		for f: String in dove[n]:
			var sua: String = _da.path_join(f)
			var esito: int
			if f == "icona.png":
				var dati: PackedByteArray = _piccola(FileAccess.get_file_as_bytes(sua))
				peso += dati.size()
				esito = p.add_file_from_buffer("res://" + f, dati)
			else:
				peso += FileAccess.get_size(sua)
				esito = p.add_file("res://" + f, sua)
			if esito != OK:
				printerr("non entra nel pacchetto: " + f)
				return 1
		if p.flush() != OK:
			printerr("pacchetto non finito: " + via)
			return 1
		print("PACCHETTO %s · %d file · %.1f MB" % ["partenza" if n == Regola.PARTENZA else String(n), dove[n].size(), peso / 1048576.0])
	return 0


## l'icona della finestra: nel browser diventa quella della scheda, 1024 punti e un megabyte e mezzo non servono a nessuno
func _piccola(dati: PackedByteArray) -> PackedByteArray:
	var i: Image = Image.new()
	if i.load_png_from_buffer(dati) != OK:
		return dati
	i.resize(128, 128, Image.INTERPOLATE_LANCZOS)
	return i.save_png_to_buffer()


func _rimandi(f: String) -> PackedStringArray:
	var r: PackedStringArray = []
	for riga: String in FileAccess.get_file_as_string(_da.path_join(f)).split("\n"):
		if riga.begins_with("path") and riga.contains("\"res://"):
			r.append(riga.get_slice("\"res://", 1).trim_suffix("\""))
	return r


func _elenco(cartella: String, dentro: String = "") -> PackedStringArray:
	var d: DirAccess = DirAccess.open(cartella.path_join(dentro))
	d.include_hidden = true   # .godot: lì stanno le risorse convertite
	var r: PackedStringArray = []
	for f: String in d.get_files():
		r.append(dentro.path_join(f))
	for c: String in d.get_directories():
		r.append_array(_elenco(cartella, dentro.path_join(c)))
	return r
