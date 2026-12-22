# Certificato non valido rifiutato, rimandi non seguiti. Uso: -- <porta_rimando> <porta_tls> <registro> <cartella>
extends "res://prove/comune.gd"


func _init() -> void:
	_prova()


func _prova() -> void:
	await process_frame
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var d: Servizi = dispositivo("https://localhost:" + a[1], a[3].path_join("tls"))
	var r: Dictionary = await d._chiama("/api/sessione.php")
	verifica("certificato non valido → nessuna risposta accettata", r["codice"] == 0 and r["esito"] == HTTPRequest.RESULT_TLS_HANDSHAKE_ERROR, "esito %d codice %d" % [r["esito"], r["codice"]])
	await d.avvia_sincro()
	verifica("  … e lo stato è «errore», non «account» né «ospite»", d.stato == "errore", d.stato)
	var e: Servizi = dispositivo("http://127.0.0.1:" + a[0], a[3].path_join("rimando"))
	await e.avvia_sincro()
	verifica("rimando 302 → stato «errore»", e.stato == "errore", e.stato)
	var registro: String = FileAccess.get_file_as_string(a[2])
	verifica("  … e non seguito: l'altro indirizzo non ha ricevuto nulla", registro.contains("rimando") and not registro.contains("altrove") and not registro.contains("tls"), registro)
	chiudi()
