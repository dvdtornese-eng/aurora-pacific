extends "res://prove/mondo/foto.gd"
## Il cielo che si vede dal portone dell'hangar: le nuvole, il sole e il mare sono quelli del gioco, fotografati qui una volta (sul
## telefono le nuvole vere costerebbero troppo per un menu). Fa le viste quadrate, `unisci.py` le stende in una striscia.
##   SCENA=res://strumenti/interfaccia/alba/cuoci.tscn strumenti/mondo/scatta.sh --res 1024x1024 --profilo=ultra --foto=CARTELLA
## Opzioni: --giri=-2,-1,0,1,2 (quali viste, a passi di PASSO gradi dal centro)  --ora=6.2  --livello=0.4  --quota=14

const PASSO: float = 48.0        ## gradi fra una vista e l'altra
const CAMPO: float = 62.0        ## gradi, uguali in larghezza e altezza
const SU: float = 18.0           ## gradi: il centro delle viste sta sopra l'orizzonte
const DOVE: Vector3 = Vector3(-15500.0, 0.0, 9500.0)     ## al largo di Midway: solo mare fino all'orizzonte


func _giro() -> void:
	var ora: float = float(_opzioni.get("ora", "6.2"))
	var livello: float = float(_opzioni.get("livello", "0.4"))
	Mondo.imposta(ora, livello, 0.1)
	var sole: Vector3 = Mondo.direzione_sole()
	var centro: float = rad_to_deg(atan2(sole.x, -sole.z)) + float(_opzioni.get("lato", "0"))
	print("SOLE azimut %.1f alto %.1f, centro della striscia %.1f" % [rad_to_deg(atan2(sole.x, -sole.z)), rad_to_deg(asin(sole.y)), centro])
	var da: Vector3 = DOVE + Vector3(0.0, float(_opzioni.get("quota", "14")), 0.0)
	for g: String in _opzioni.get("giri", "-2,-1,0,1,2").split(","):
		var a: float = deg_to_rad(centro + int(g) * PASSO)
		var e: float = deg_to_rad(SU)
		var verso: Vector3 = Vector3(sin(a) * cos(e), sin(e), -cos(a) * cos(e))
		var arrivo: Vector3 = da + verso * 1000.0
		var q: Dictionary = {"da": [da.x, da.y, da.z], "guarda": [arrivo.x, arrivo.y, arrivo.z], "fov": CAMPO, "ora": ora, "livello": livello, "foschia": 0.1, "tempo": float(_opzioni.get("tempo", "100"))}
		var prima: int = Time.get_ticks_msec()
		await _inquadra(q, da)
		(await _immagine()).save_png(_opzioni["foto"].path_join("vista%s.png" % g))
		print("VISTA %s in %.0f s" % [g, (Time.get_ticks_msec() - prima) * 0.001])
