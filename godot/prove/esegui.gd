extends Node
## Tutte le prove, con un comando solo:  strumenti/prova.sh [parte del percorso]
## --salta=PARTE,PARTE: queste no. Serve a chi ha già provato lo stesso file con gli stessi dati e lo stesso motore: una partita con lo stesso seme non cambia
## --solo=PARTE: dei file scelti con --filtro, solo le prove con questa parte nel nome (per chi ne corregge una)
## --coda=CARTELLA: più processi si dividono le prove, ognuno prende la prossima ancora libera (strumenti/prova.sh ne lancia quattro)
## --parte=1/4 una prova ogni quattro a partire dalla prima, per chi le lancia su computer diversi
## 1) compila ogni script e ogni shader del progetto (Godot, da solo, non lo fa: con un errore di sintassi esce «senza errori»)
## 2) esegue i metodi `prova_*` dei file prove/**/prova_*.gd
## L'ultima riga è il verdetto: PROVE: PASS … oppure PROVE: FAIL …

const SALTA: Array[String] = ["res://addons", "res://.godot", "res://uscite"]

var _ascolto: AscoltoErrori = AscoltoErrori.new()
var _falliti: int = 0
var _totale: int = 0
var _controlli: int = 0
var _parte: int = 0
var _parti: int = 1
var _viste: int = 0
var _coda: String = ""
var _solo: String = ""


func _ready() -> void:
	Impostazioni.salva_su_disco = false
	OS.add_logger(_ascolto)
	ModoAtollo.giorno = "2026-06-04"       # la battaglia aperta cambia con le feste: le prove no, se non lo chiedono
	var filtro: String = ""
	var salta: PackedStringArray = []
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--salta="):
			salta = a.trim_prefix("--salta=").split(",", false)
		if a.begins_with("--filtro="):
			filtro = a.get_slice("=", 1)
		if a.begins_with("--parte="):
			_parte = a.get_slice("=", 1).get_slice("/", 0).to_int() - 1
			_parti = a.get_slice("/", 1).to_int()
		if a.begins_with("--solo="):
			_solo = a.trim_prefix("--solo=")
		if a.begins_with("--coda="):
			_coda = a.trim_prefix("--coda=")
	var tutti: PackedStringArray = _file("res://")
	_compila(tutti)
	for i: int in 3:                       # il fotogramma lunghissimo della compilazione non deve far scadere i timer della prima prova
		await get_tree().process_frame
	for via: String in tutti:
		if via.begins_with("res://prove/") and via.get_file().begins_with("prova_") and via.ends_with(".gd") and (filtro == "" or via.contains(filtro)):
			if Array(salta).any(func(s: String) -> bool: return via.contains(s)):
				_viste += 1
				print("  saltata ", via.trim_prefix("res://prove/"))
				continue
			await _esegui(via)
	OS.remove_logger(_ascolto)
	if _viste == 0:
		_falliti += 1
		print("  FAIL  nessuna prova trovata per «%s»" % filtro)
	print("PROVE: %s · %d prove, %d controlli, %d fallite" % ["FAIL" if _falliti > 0 else "PASS", _totale, _controlli, _falliti])
	get_tree().quit(1 if _falliti > 0 else 0)


func _file(cartella: String) -> PackedStringArray:
	var t: PackedStringArray = PackedStringArray()
	if cartella.trim_suffix("/") in SALTA or FileAccess.file_exists(cartella.path_join(".gdignore")) or (cartella != "res://" and FileAccess.file_exists(cartella.path_join("project.godot"))):
		return t
	for f: String in DirAccess.get_files_at(cartella):
		t.append(cartella.path_join(f))
	for d: String in DirAccess.get_directories_at(cartella):
		t.append_array(_file(cartella.path_join(d)))
	t.sort()
	return t


func _compila(tutti: PackedStringArray) -> void:
	var script: int = 0
	var shader: int = 0
	var rotti: int = 0
	for via: String in tutti:
		_ascolto.trovati.clear()
		var bene: bool = true
		if via.ends_with(".gd") and via != (get_script() as Script).resource_path:
			script += 1
			var s: Script = load(via) as Script
			bene = s != null and (s.can_instantiate() or s.is_abstract())
		elif via.ends_with(".gdshader"):
			shader += 1
			var sh: Shader = ResourceLoader.load(via, "", ResourceLoader.CACHE_MODE_IGNORE) as Shader
			if sh != null:
				sh.get_rid()   # caricarlo non basta: si compila solo quando qualcuno lo chiede
			bene = sh != null
		else:
			continue
		if not bene or not _ascolto.trovati.is_empty():
			rotti += 1
			print("  FAIL  %s non si compila: %s" % [via, " · ".join(_ascolto.trovati.slice(0, 2))])
	_totale += 1
	_controlli += script + shader
	_falliti += 1 if rotti > 0 else 0
	if rotti == 0:
		print("  ok    si compilano %d script e %d shader" % [script, shader])


## creare una cartella riesce a uno solo: chi ci riesce ha preso la prova
func _tocca_a_me(numero: int) -> bool:
	return _coda == "" or DirAccess.make_dir_absolute(_coda.path_join(str(numero))) == OK


func _esegui(via: String) -> void:
	var copione: GDScript = load(via) as GDScript
	if copione == null or not copione.can_instantiate():
		_falliti += 1
		print("  FAIL  %s non si carica" % via)
		return
	for m: Dictionary in copione.get_script_method_list():
		var metodo: String = m["name"]
		if not metodo.begins_with("prova_") or not (_solo == "" or metodo.contains(_solo)):
			continue
		_viste += 1
		if (_viste - 1) % _parti != _parte or not _tocca_a_me(_viste):
			continue
		var p: Prova = copione.new() as Prova
		p.radice = Node.new()
		add_child(p.radice)
		_ascolto.trovati.clear()
		var t0: int = Time.get_ticks_msec()
		@warning_ignore("redundant_await")
		await p.call(metodo)
		var ms: int = Time.get_ticks_msec() - t0
		Sessione.chiudi()
		p.radice.queue_free()
		Mondo.metti_origine(Vector3.ZERO)      # chi vola la sposta: la prova dopo troverebbe il mare a chilometri dalla camera
		# una prova di cinquanta secondi lascia un fotogramma di cinquanta secondi: i timer della prova dopo scadrebbero tutti insieme
		for i: int in 10:
			await get_tree().process_frame
			if i > 0 and get_process_delta_time() < 0.25:
				break
		for e: String in _ascolto.trovati:
			p.errori.append("errore di Godot: " + e)
		if p.controlli == 0:
			p.errori.append("nessun controllo eseguito")
		_totale += 1
		_controlli += p.controlli
		_falliti += 0 if p.errori.is_empty() else 1
		print("  %s %s · %s (%d controlli, %d ms)" % ["ok   " if p.errori.is_empty() else "FAIL ", via.trim_prefix("res://prove/"), metodo, p.controlli, ms])
		for n: String in p.note:
			print("          ", n)
		for e: String in p.errori.slice(0, 12):
			print("        ✗ ", e)
