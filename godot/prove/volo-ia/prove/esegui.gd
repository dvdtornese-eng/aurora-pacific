extends SceneTree
## Esegue le prove: godot --headless --path . --script prove/esegui.gd -- [parte del nome del file]
## Prima volta (o dopo una classe nuova): godot --headless --path . --import


func _init() -> void:
	var filtro: String = ""
	var argomenti: PackedStringArray = OS.get_cmdline_user_args()
	if argomenti.size() > 0:
		filtro = argomenti[0]
	var falliti: int = 0
	var totale: int = 0
	var file: PackedStringArray = DirAccess.get_files_at("res://prove")
	file.sort()
	for nome: String in file:
		if not (nome.begins_with("prova_") and nome.ends_with(".gd")) or (filtro != "" and not nome.contains(filtro)):
			continue
		var copione: GDScript = load("res://prove/" + nome) as GDScript
		if copione == null or not copione.can_instantiate():
			print("ERRORE ", nome, ": non si compila")
			falliti += 1
			continue
		for m: Dictionary in copione.get_script_method_list():
			var metodo: String = m["name"]
			if not metodo.begins_with("prova_"):
				continue
			var p: Prova = copione.new() as Prova
			var t0: int = Time.get_ticks_msec()
			p.call(metodo)
			var ms: int = Time.get_ticks_msec() - t0
			totale += 1
			if p.controlli == 0:
				p.errori.append("nessun controllo eseguito")
			print("%s %s · %s (%d controlli, %d ms)" % ["ok    " if p.errori.is_empty() else "ERRORE", nome, metodo, p.controlli, ms])
			for n: String in p.note:
				print("         ", n)
			for e: String in p.errori.slice(0, 12):
				print("       ✗ ", e)
			if not p.errori.is_empty():
				falliti += 1
	print("%d prove, %d fallite" % [totale, falliti])
	quit(1 if falliti > 0 or totale == 0 else 0)
