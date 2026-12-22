extends SceneTree
## Taglia l'esportazione web in pacchetti: <uscita>/index.pck (partenza) e <uscita>/pacchetti/<nome>.pck. In quale pacchetto va ogni
## file lo decide Taglio.di, la stessa regola che il gioco usa per chiederli.
##   godot --headless --path godot -s res://strumenti/pacchetti/dividi.gd -- ESPORTAZIONE.zip USCITA
## L'esportazione è uno zip fatto da Godot (--export-pack Web nome.zip): risorse già convertite per il browser.

const Regola := preload("res://comune/taglio.gd")   # per percorso: su una copia appena scaricata l'elenco delle classi non c'è ancora

var _zip: ZIPReader = ZIPReader.new()


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	if a.size() < 2 or _zip.open(a[0]) != OK:
		printerr("uso: … -- ESPORTAZIONE.zip USCITA")
		quit(1)
		return
	quit(_dividi(a[1]))


func _dividi(uscita: String) -> int:
	DirAccess.make_dir_recursive_absolute(uscita.path_join("pacchetti"))
	for f: String in DirAccess.get_files_at(uscita.path_join("pacchetti")):   # solo ciò che ha fatto questo strumento la volta prima
		if f.ends_with(".pck"):
			DirAccess.remove_absolute(uscita.path_join("pacchetti").path_join(f))
	var dove: Dictionary[StringName, PackedStringArray] = {}
	var messi: Dictionary[String, StringName] = {}
	var file: PackedStringArray = _zip.get_files()
	# prima i rimandi: X.import e X.remap dicono dove sta X convertito, che va nel pacchetto di X
	for f: String in file:
		if f.ends_with(".import") or f.ends_with(".remap"):
			var suo: StringName = Regola.di(f.get_basename())
			messi[f] = suo
			for via: String in _rimandi(f):
				messi[via] = suo
	for f: String in file:
		if f.ends_with("/"):
			continue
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
			var dati: PackedByteArray = _zip.read_file(f)
			if f == "icona.png":
				dati = _piccola(dati)
			peso += dati.size()
			if p.add_file_from_buffer("res://" + f, dati) != OK:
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
	for riga: String in _zip.read_file(f).get_string_from_utf8().split("\n"):
		if riga.begins_with("path") and riga.contains("\"res://"):
			r.append(riga.get_slice("\"res://", 1).trim_suffix("\""))
	return r
