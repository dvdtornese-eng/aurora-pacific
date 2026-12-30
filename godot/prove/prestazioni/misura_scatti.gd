extends Node
## Quanto costa ogni fotogramma della Battaglia aperta, giocata dal pilota finto a 30 al secondo (due passi e il lavoro
## di un quadro), senza disegno. Lo lancia strumenti/collaudi/prestazioni/scatti.sh su due versioni per confrontarle.
##   -- [--telefono=1] [--ridotte=1] [--fino=120] [--seme=1]
const Foto := preload("res://prove/modelli/foto.gd")


func _ready() -> void:
	var o: Dictionary[String, String] = {}
	for a: String in OS.get_cmdline_user_args():
		o[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1)
	var telefono: bool = o.get("telefono", "0") == "1"
	Risoluzione.viva = false
	Pacchetti.sul_telefono = telefono
	Impostazioni.salva_su_disco = false
	Impostazioni.scrivi("grafica/profilo", "web")
	if o.get("ridotte", "0") == "1":
		Ritmo.fatica = true              # le grandi formazioni ridotte anche da computer, per provarlo
	var seme: int = int(o.get("seme", "1"))
	var dati: Dictionary = Modi.missione(&"atollo", {"aereo": "f6f", "carico": "pulito", "seme": seme, "difficolta": "medio",
		"scenario": "midway", "giorno": "2026-12-29", "computer": not telefono})
	var scena: ScenaVolo = (load("res://avvio/scena_volo.tscn") as PackedScene).instantiate() as ScenaVolo
	scena.missione = dati
	add_child(scena)
	var b: Battaglia = Battaglia.new()
	var chi: Foto.MandaPilota = Foto.MandaPilota.new()
	chi.battaglia = b
	chi.pilota = PilotaMissione.per(&"atollo")
	Sessione.inizia(b, dati, seme, chi)
	var fino: float = float(o.get("fino", "120"))
	var quadri: PackedInt32Array = []
	var passi: PackedInt32Array = []
	var lavori: Array[Callable] = []
	var giro: int = 0
	while b.secondi() < fino and not b.finita:
		if giro % 30 == 0:
			await get_tree().process_frame
			lavori.clear()
			for n: Node in scena.find_children("*", "Node", true, false):
				if n.has_method(&"_process") and n.is_processing():
					lavori.append(n._process.bind(1.0 / 30.0))
			for n: Node in scena.pezzi.values():
				if n.has_method(&"fotogramma"):
					lavori.append(Callable(n, &"fotogramma").bind(1.0 / 30.0))
		giro += 1
		var t: int = Time.get_ticks_usec()
		Sessione.un_passo()
		Sessione.un_passo()
		var s: int = Time.get_ticks_usec() - t
		for l: Callable in lavori:
			if l.is_valid():
				l.call()
		quadri.append(Time.get_ticks_usec() - t)
		passi.append(s / 2)
	_riga("quadro", quadri)
	_riga("passo", passi)
	get_tree().quit()


func _riga(nome: String, v: PackedInt32Array) -> void:
	var o: PackedInt32Array = v.duplicate()
	o.sort()
	var s: int = 0
	for x: int in o:
		s += x
	print("SCATTI %s %.2f %.2f %.2f %.0f %d" % [nome, s / 1000.0 / o.size(), o[o.size() * 95 / 100] / 1000.0, o[o.size() * 99 / 100] / 1000.0, o[-1] / 1000.0, o.size()])
