extends Node
## Gioca le stesse battaglie sul computer e nel browser. Stampa righe «NUCLEO …»: l'impronta di posizioni, velocità e salute di tutti
## gli aerei a ogni passo (se è uguale, la battaglia è uguale fino all'ultimo bit) e quanto costa un passo.
##   --missioni=op3-m1:3,op1-m1:5   missione:seme      --secondi=240      --costo=12,27,40,80   aerei (vuoto: niente)
## Non sta nel gioco: prova-nucleo-browser.mjs la copia in un progetto piccolo che contiene solo il nucleo e i suoi dati.

const BRAVURA: float = 0.5


func _ready() -> void:
	var o: Dictionary[String, String] = {"missioni": "op3-m1:3", "secondi": "240", "costo": "40"}
	for a: String in OS.get_cmdline_user_args():
		o[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1)
	await get_tree().process_frame
	print("NUCLEO inizio %s %s" % [OS.get_name(), Engine.get_version_info()["string"]])
	for m: String in o["missioni"].split(",", false):
		_gioca(StringName(m.get_slice(":", 0)), m.get_slice(":", 1).to_int(), o["secondi"].to_float())
		await get_tree().process_frame
	var costo: Prova = (load("res://prove/nucleo/prova_costo.gd") as GDScript).new()
	for q: String in o["costo"].split(",", false):
		costo.call(&"_misura", q.to_int(), 600, 0)
		print("NUCLEO costo ", costo.note[-2])
		await get_tree().process_frame
	print("NUCLEO fine")
	if not OS.has_feature("web"):
		get_tree().quit()


func _gioca(id: StringName, seme: int, secondi: float) -> void:
	var dati: Dictionary = Campagna.missione(id)
	dati["difficolta"] = "medio"
	var b: Battaglia = Battaglia.new()
	b.prepara(dati, seme)
	var chi: PilotaFinto = PilotaMissione.per(id, seme)
	chi.bravura = BRAVURA
	var fermo: float = float(dati.get("apertura_s", 0))
	var h: int = 2166136261
	var usati: int = 0
	var peggio: int = 0
	while b.passo_n < int(secondi * 60.0) and not b.finita:
		b.eventi.clear()
		var c: ComandiVolo = chi.decidi(b) if b.secondi() >= fermo else ComandiVolo.new()
		var da: int = Time.get_ticks_usec()
		b.passo(c)
		var us: int = Time.get_ticks_usec() - da
		usati += us
		peggio = maxi(peggio, us)
		b.passo_n += 1
		var n: PackedFloat64Array = PackedFloat64Array([b.eventi.size()])
		for a: Aereo in b.aerei:
			n.append_array(PackedFloat64Array([a.pos.x, a.pos.y, a.pos.z, a.vel.x, a.vel.y, a.vel.z, a.salute]))
		h = Numeri.impronta(n, h)
		if b.passo_n % 1800 == 0:
			print("NUCLEO impronta %s:%d %d s %08x" % [id, seme, b.passo_n / 60, h])
	print("NUCLEO impronta %s:%d fine %08x esito «%s» a %.1f s" % [id, seme, h, b.esito, b.secondi()])
	print("NUCLEO costo %s:%d %.2f ms per passo, il peggiore %.1f" % [id, seme, usati * 0.001 / maxi(b.passo_n, 1), peggio * 0.001])
