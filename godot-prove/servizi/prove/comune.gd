# Piccolo aiuto per le prove: conta i controlli e aspetta uno stato.
extends SceneTree

const Carriera = preload("res://carriera.gd")
const Servizi = preload("res://servizi.gd")

var fatti: int = 0
var errati: int = 0


func verifica(nome: String, condizione: bool, dettaglio: String = "") -> void:
	fatti += 1
	if condizione:
		print("  ok  " + nome)
	else:
		errati += 1
		print("  KO  " + nome + ("   [" + dettaglio + "]" if dettaglio != "" else ""))


func secondi(s: float) -> void:
	await create_timer(s).timeout


func aspetta(s: Servizi, stato: String, massimo: float = 8.0) -> bool:
	var fine: int = Time.get_ticks_msec() + int(massimo * 1000.0)
	while s.stato != stato and Time.get_ticks_msec() < fine:
		await secondi(0.05)
	return s.stato == stato


func dispositivo(base: String, cartella: String) -> Servizi:
	var s: Servizi = Servizi.new()
	s.attesa_s = 0.1
	s.riprova_s = 0.5
	s.scadenza_s = 4.0
	root.add_child(s)
	s.configura(base, cartella)
	return s


func chiudi() -> void:
	print("%d controlli, %d falliti" % [fatti, errati])
	quit(1 if errati > 0 or fatti == 0 else 0)
