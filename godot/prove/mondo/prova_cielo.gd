extends Prova
## Cielo e luce senza scheda grafica: il sole vero, le ombre nel renderer Mobile, la foschia che non deve lavare i colori,
## i gemelli fra shader e processore, il cambio di tempo senza scatti, le tende di pioggia.
## Le stesse cose si guardano con strumenti/mondo/scatta.sh (inquadrature midway-mattino, mattino-nave, temporale…).

## data, ora dell'orologio, fuso, lat, lon -> altezza e azimut. Riferimento calcolato con formule DIVERSE da quelle di
## SoleVero (ascensione retta e tempo siderale dell'«Astronomical Almanac»). I fusi di Leyte sono [DA VERIFICARE].
const SOLI: Array[Array] = [
	["Midway 4 giugno 1942, 6:10", 1942, 6, 4, 6.0 + 10.0 / 60.0, -12.0, 28.21, -177.37, 15.063, 72.307],
	["Midway 4 giugno 1942, 6:30", 1942, 6, 4, 6.5, -12.0, 28.21, -177.37, 19.283, 74.278],
	["Guadalcanal 7 agosto 1942, 9:00", 1942, 8, 7, 9.0, 11.0, -9.43, 159.95, 32.765, 63.05],
	["Leyte 25 ottobre 1944, 7:00", 1944, 10, 25, 7.0, 9.0, 11.0, 125.5, 6.785, 103.631],
	["Pearl Harbor 7 dicembre 1941, 7:55", 1941, 12, 7, 7.0 + 55.0 / 60.0, -10.5, 21.36, -157.95, 17.154, 123.586],
	["solstizio di giugno a Midway, 12:00", 1942, 6, 22, 12.0, -12.0, 28.21, -177.37, 84.847, 202.854],
	["solstizio di dicembre all'equatore, 12:00", 1944, 12, 21, 12.0, 9.0, 0.0, 135.0, 66.551, 181.15],
	["equinozio all'equatore, 6:12", 1943, 3, 21, 6.2, 9.0, 0.0, 135.0, 1.087, 90.243],
]
const INCLUSO := "res://comune/aria.gdshaderinc"


func _cielo(profilo: String) -> Cielo:
	var cielo := (load("res://cielo/cielo.tscn") as PackedScene).instantiate() as Cielo
	radice.add_child(cielo)
	cielo.imposta_profilo(load("res://profili/%s.tres" % profilo) as ProfiloGrafico)
	return cielo


func _ripristina() -> void:
	Mondo.tempo = 0.0
	Mondo.imposta(11.0, 0.0)


func prova_il_sole_vero_per_data_e_luogo() -> void:
	for c: Array in SOLI:
		var s: Vector2 = SoleVero.posizione(c[1], c[2], c[3], c[4], c[5], c[6], c[7])
		vicino(s.x, c[8], 0.1, "%s: altezza del sole" % c[0])
		# vicino allo zenit l'azimut cambia in fretta: lì conta meno
		vicino(s.y, c[9], 0.6 if s.x > 80.0 else 0.1, "%s: azimut del sole" % c[0])
	var mezzodi: Vector2 = SoleVero.posizione(1942, 6, 22, 11.8, -12.0, 28.21, -177.37)
	vicino(mezzodi.x, 90.0 - (28.21 - 23.44), 0.1, "al solstizio il sole di mezzogiorno sta a 90 - (latitudine - 23,44)")
	var d: Vector3 = SoleVero.direzione(15.0, 73.0)
	verifica(absf(d.length() - 1.0) < 1e-5 and d.x > 0.9 and d.z < 0.0 and absf(d.y - sin(deg_to_rad(15.0))) < 1e-5,
			"un sole a est-nord-est sta verso +x, un poco verso -z, alto quanto deve")


func prova_l_ora_della_tavola_da_l_altezza_vera() -> void:
	for c: Array in SOLI:
		var ora: float = SoleVero.ora_di_tavola(c[1], c[2], c[3], c[4], c[5], c[6], c[7])
		var alto: float = SoleVero.altezza_di_tavola(ora) if ora >= 6.0 and ora <= 18.0 else 8.5 - (6.0 - ora if ora < 12.0 else ora - 18.0) * 11.3
		vicino(alto, minf(c[8], 85.4), 0.25, "%s: con l'ora %.2f il sole di Mondo sta alto come quello vero" % [c[0], ora])
	nota("Midway, 6:16 dell'orologio = %.2f della tavola" % SoleVero.ora_di_tavola(1942, 6, 4, 6.27, -12.0, 28.21, -177.37))


func prova_il_sole_di_mondo_sta_dove_stava_davvero() -> void:
	for c: Array in SOLI:
		var ora: float = SoleVero.ora_di_tavola(c[1], c[2], c[3], c[4], c[5], c[6], c[7])
		var vero: Vector2 = SoleVero.posizione(c[1], c[2], c[3], c[4], c[5], c[6], c[7])
		Mondo.imposta(ora, 0.0, 0.0, vero.y)
		if Mondo.buio() > 0.0:
			continue
		var scarto: float = rad_to_deg(Cielo.sole_vero().angle_to(SoleVero.direzione(minf(vero.x, 85.4), vero.y)))
		verifica(scarto < 0.6, "%s: il sole disegnato sta a %.2f gradi da quello vero" % [c[0], scarto])
		verifica(Cielo.sole_vero().distance_to(Mondo.direzione_sole()) < 0.02 or ora < 6.0 or ora > 18.0, "%s: luce e cielo d'accordo" % c[0])
	# sotto l'orizzonte il chiarore resta dalla parte del sole, senza salti quando sorge
	Mondo.imposta(5.99, 0.0, 0.0, 118.0)
	var prima: Vector3 = Cielo.sole_vero()
	Mondo.imposta(6.01, 0.0, 0.0, 118.0)
	verifica(prima.distance_to(Cielo.sole_vero()) < 0.02, "il sole sorge senza saltare di lato")
	Mondo.imposta(11.0, 0.0)
	verifica(is_nan(Mondo.azimut), "senza data e luogo torna la tavola")
	_ripristina()


func prova_le_ombre_non_oscurano_il_mobile() -> void:
	# con SOFT_LOW o più il renderer Mobile metteva tutto in ombra (modelli quasi neri)
	uguale(Cielo.filtro_ombre(false), RenderingServer.SHADOW_QUALITY_HARD, "nel Mobile una lettura sola e niente retino")
	verifica(Cielo.soglia_bagliore(false) < 2.0, "nel Mobile la soglia del bagliore sta sotto il massimo dell'immagine (2,0)")


func prova_nel_browser_il_sole_non_fa_ombre() -> void:
	# il renderer del browser somma il sole con le ombre ai colori già pronti per lo schermo: aerei e navi uscivano slavati
	verifica(not Cielo.sole_con_ombre("gl_compatibility"), "nel browser il sole si disegna insieme al resto, senza secondo giro")
	for livello: String in ["web_fluida", "web", "web_ultra"]:
		var p := load("res://profili/%s.tres" % livello) as ProfiloGrafico
		uguale(Cielo.sole_con_ombre("gl_compatibility", p), livello == "web_ultra", "%s: ombre vere nel browser solo in Ultra" % livello)
	for metodo: String in ["forward_plus", "mobile"]:
		verifica(Cielo.sole_con_ombre(metodo), "%s: il sole fa ombra" % metodo)
	verifica(FileAccess.get_file_as_string("res://cielo/cielo.gd").contains("_sole.shadow_enabled = sole_con_ombre("),
			"il profilo applica la scelta alla luce del sole")


func prova_shader_e_processore_usano_gli_stessi_numeri() -> void:
	var testo: String = FileAccess.get_file_as_string(INCLUSO)
	verifica(testo.contains("const float ARIA_DENSITA = %s;" % "4.5e-5") and is_equal_approx(Cielo.ARIA_DENSITA, 4.5e-5),
			"densità dell'aria uguale in aria.gdshaderinc e cielo.gd")
	verifica(testo.contains("const float ARIA_LIMPIDA = %.1f;" % Cielo.ARIA_LIMPIDA), "aria limpida vicina uguale nei due")
	verifica(testo.contains("const float ARIA_DALL_ALTO = %.2f;" % Cielo.ARIA_DALL_ALTO), "aria vista dall'alto uguale nei due")
	for c: Vector3 in [Cielo.GRIGIO_ALTO, Cielo.GRIGIO_ALTO_TEMPESTA, Cielo.GRIGIO_BASSO, Cielo.GRIGIO_BASSO_TEMPESTA,
			Cielo.LUNA_TINTA]:
		var scritto: String = "vec3(%.3f, %.3f, %.3f)" % [c.x, c.y, c.z]
		verifica(testo.contains(scritto), "il colore %s c'è anche nello shader" % scritto)
	verifica(testo.contains("vec3(%.4f, %.4f, %.4f)" % [Cielo.NOTTE_FONDO.x, Cielo.NOTTE_FONDO.y, Cielo.NOTTE_FONDO.z]),
			"il fondo di notte uguale nei due")


## quanta parte del colore di un oggetto resta a `metri`, guardando da 300 m
func _resta(metri: float, livello: float) -> float:
	return exp(-metri * Cielo.densita_foschia(300.0, 1.0 + 0.45 * livello, smoothstep(1.0, 3.0, livello)))


func prova_la_foschia_non_lava_i_colori() -> void:
	verifica(_resta(1000.0, 0.0) > 0.96, "sereno, a 1 km i colori sono quasi intatti (%.2f)" % _resta(1000.0, 0.0))
	verifica(_resta(3000.0, 0.0) > 0.90, "sereno, a 3 km resta almeno il 90%% (%.2f)" % _resta(3000.0, 0.0))
	verifica(_resta(6000.0, 0.0) > 0.80, "sereno, a 6 km resta almeno l'80%% (%.2f)" % _resta(6000.0, 0.0))
	verifica(_resta(12000.0, 0.0) > 0.65, "sereno, a 12 km resta almeno il 65%% (%.2f)" % _resta(12000.0, 0.0))
	verifica(_resta(12000.0, 0.0) < 0.85, "ma la distanza si legge ancora (%.2f)" % _resta(12000.0, 0.0))
	verifica(_resta(6000.0, 3.0) < _resta(6000.0, 0.0) - 0.2, "col temporale l'aria è molto più spessa")
	# da 5000 m, con un poco di foschia, la terra a 20 km deve restare leggibile (Luzon sbiadiva nel bianco)
	var dall_alto: float = exp(-20000.0 * Cielo.densita_foschia(5000.0, 1.67, 0.0))
	verifica(dall_alto > 0.80, "dall'alto a 20 km resta più dell'80%% (%.2f)" % dall_alto)
	nota("sereno: resta %.0f%% a 1 km, %.0f%% a 3, %.0f%% a 6, %.0f%% a 12" % [_resta(1000.0, 0.0) * 100.0,
			_resta(3000.0, 0.0) * 100.0, _resta(6000.0, 0.0) * 100.0, _resta(12000.0, 0.0) * 100.0])


func prova_il_mattino_dorato_davanti_e_azzurro_dietro() -> void:
	var cielo: Cielo = _cielo("mobile")
	Mondo.imposta(6.75, 0.0)          # con la tabella di Mondo è il sole di Midway alle 6:10-6:20
	var sole: Vector3 = Mondo.direzione_sole()
	var verso := Vector2(sole.x, sole.z).normalized()
	var davanti: Vector3 = cielo.colore_aria(verso)
	var dietro: Vector3 = cielo.colore_aria(-verso)
	verifica(davanti.x > davanti.z, "verso il sole la foschia è dorata %s" % davanti)
	verifica(dietro.z > dietro.x * 1.6, "alle spalle è azzurra %s" % dietro)
	verifica(davanti.x < 1.1 and davanti.y < 0.9, "e non abbaglia: resta sotto il bianco %s" % davanti)
	Mondo.imposta(11.0, 0.0)
	var mezzodi: Vector3 = cielo.colore_aria(Vector2(0.0, 1.0))
	verifica(mezzodi.z > mezzodi.x * 1.8 and mezzodi.x < 0.5, "a mezzogiorno l'aria è azzurra, non lattiginosa %s" % mezzodi)
	_ripristina()


func prova_il_tempo_cambia_senza_scatti() -> void:
	Mondo.imposta(11.0, 0.0)
	var cielo: Cielo = _cielo("mobile")
	var rifatte: int = cielo.radianze_rifatte()
	var pesi: PackedFloat32Array = cielo.toni_in_uso()
	for i: int in 30:                 # mezzo minuto di missione: il tempo si guasta appena
		Mondo.imposta(11.0 + i / 3600.0, i * 0.0004)
	verifica(cielo.radianze_rifatte() == rifatte, "piccoli cambi non rifanno la radianza")
	verifica(cielo.toni_in_uso() == pesi and not cielo.toni_in_corso(), "né il cubo colore")
	Mondo.imposta(11.0, 1.55)          # temporale in arrivo: poco per volta
	verifica(cielo.radianze_rifatte() == rifatte + 1, "un cambio che si vede rifà la radianza, una volta")
	cielo.imposta_camera(null)
	Mondo.imposta(11.0, 0.0)
	Mondo.imposta(11.0, 1.85)
	verifica(cielo.toni_in_corso(), "un cambio medio del cubo colore si prepara a pezzi")
	var prima: PackedFloat32Array = cielo.toni_in_uso()
	await fotogrammi(1)
	verifica(cielo.toni_in_uso() == prima, "finché non è intero resta quello di prima")
	await fotogrammi(12)
	verifica(not cielo.toni_in_corso() and cielo.toni_in_uso() != prima, "dopo pochi fotogrammi il cubo nuovo è in uso")
	Mondo.imposta(21.0, 0.0)           # salto netto (un'altra missione, un'altra inquadratura): subito
	verifica(not cielo.toni_in_corso() and cielo.toni_in_uso()[3] > 0.9, "di notte il cubo è subito quello della notte")
	_ripristina()


func prova_il_cubo_a_pezzi_è_uguale_a_quello_intero() -> void:
	var intero := DatiCielo.new()
	var pezzi := DatiCielo.new()
	var p := PackedFloat32Array([0.55, 0.30, 0.0, 0.0, 0.15])
	intero.mescola_toni(p, 0, DatiCielo.TONI)
	for z: int in range(0, DatiCielo.TONI, 2):
		pezzi.mescola_toni(p, z, 2)
	var a: Array[Image] = intero.fette_toni()
	var b: Array[Image] = pezzi.fette_toni()
	var uguali: bool = a.size() == DatiCielo.TONI and b.size() == DatiCielo.TONI
	for z: int in mini(a.size(), b.size()):
		uguali = uguali and a[z].get_data() == b[z].get_data()
	verifica(uguali, "preparato a pezzi o tutto insieme, il cubo colore è lo stesso")


func prova_le_tende_di_pioggia_si_vedono_in_ogni_direzione() -> void:
	var peggio: int = 100
	for k: int in 40:
		var camera := Vector2(Fulmini.caso(k, 201), Fulmini.caso(k, 202)) * Pioggia.GIRO
		for direzione: int in 4:
			var viste: int = 0
			for i: int in Pioggia.TENDE:
				var p: Vector2 = Pioggia.posto_tenda(i) - camera
				p = Vector2(fposmod(p.x + Pioggia.GIRO * 0.5, Pioggia.GIRO), fposmod(p.y + Pioggia.GIRO * 0.5, Pioggia.GIRO)) \
						- Vector2.ONE * Pioggia.GIRO * 0.5
				var angolo: float = absf(angle_difference(p.angle(), direzione * PI * 0.5))
				if p.length() > 900.0 and p.length() < 5200.0 and angolo < deg_to_rad(46.0):
					viste += 1
			peggio = mini(peggio, viste)
	verifica(peggio >= 1, "da ogni punto, in ogni direzione, col temporale c'è almeno una tenda in vista (%d)" % peggio)


## la memoria video che il cielo dichiara: ombre del sole (16 bit), radianza (8 strati di ruvidità, lato 2,5 volte) e
## tabella dell'atmosfera, in MB. Il resto (bagliore e passaggi a schermo) dipende dalla grandezza della finestra
func _memoria(avanti: bool) -> float:
	var ombre: float = pow(Cielo.lato_ombre(avanti), 2.0) * 2.0
	var lato: float = float(32 << Cielo.radianza(avanti)) * 2.5
	var radianza: float = lato * lato * 8.0 * 4.0 * 4.0 / 3.0
	var tabella: float = DatiCielo.LUT.x * DatiCielo.LUT.y * DatiCielo.LUT.z * 8.0
	return (ombre + radianza + tabella) / 1048576.0


## il cielo sul telefono pesava 39 MB, 32 di ombre a 4096 (dove Godot non si sentiva un telefono) e 4 di radianza
func prova_la_memoria_del_cielo_sta_sotto_il_tetto() -> void:
	for nome: String in ["mobile", "low", "medium", "high", "ultra"]:
		var p := load("res://profili/%s.tres" % nome) as ProfiloGrafico
		var avanti: bool = p.renderer == &"forward_plus"
		var tetto: float = 52.0 if avanti else 11.0
		verifica(_memoria(avanti) < tetto, "%s: cielo %.1f MB (tetto %.1f)" % [nome, _memoria(avanti), tetto])
	nota("cielo: %.1f MB sul telefono, %.1f col computer (senza i passaggi a schermo)" % [_memoria(false), _memoria(true)])
	var cielo: Cielo = _cielo("mobile")
	var avanti_qui: bool = RenderingServer.get_current_rendering_method() == "forward_plus"
	for n: Node in cielo.get_children():
		if n is WorldEnvironment:
			uguale((n as WorldEnvironment).environment.sky.radiance_size, Cielo.radianza(avanti_qui), "la radianza in uso è quella dichiarata")


func _luma(c: Vector3) -> float:
	return c.dot(Vector3(0.2126, 0.7152, 0.0722))


## il difetto: sopra il mare, dalla parte opposta al sole, una fascia grigio-beige più scura del cielo sopra
func prova_l_orizzonte_opposto_al_sole_è_aria_pulita() -> void:
	var dati := DatiCielo.new()
	var peggio: float = 0.0
	for gradi_sole: float in [8.5, 10.0, 15.0, 22.0, 30.0, 45.0, 60.0, 70.0]:
		var sole: float = sin(deg_to_rad(gradi_sole))
		for azimut: float in [90.0, 120.0, 150.0, 180.0]:
			var sopra: float = 0.0
			for alto: float in [30.0, 20.0, 15.0, 11.0, 8.0, 6.0, 4.0, 3.0, 2.0, 1.0, 0.5, 0.15]:
				var l: float = _luma(dati.colore_cielo(sole, cos(deg_to_rad(azimut)), sin(deg_to_rad(alto))))
				peggio = maxf(peggio, sopra - l)
				sopra = maxf(sopra, l)
	verifica(peggio < 0.004, "scendendo verso l'orizzonte il cielo non si scurisce (al più %.4f in meno)" % peggio)
## colore della tabella con il sole a `gradi_sole`, guardando ad `azimut` gradi dal sole e `alto` gradi sull'orizzonte
func _colore(dati: DatiCielo, gradi_sole: float, azimut: float, alto: float) -> Vector3:
	return dati.colore_cielo(sin(deg_to_rad(gradi_sole)), cos(deg_to_rad(azimut)), sin(deg_to_rad(alto)))


## il difetto: a sole alto 14-16 gradi, dalla parte opposta, una fascia rosa-grigia alta un quarto di schermo. La cintura
## di Venere c'è solo con il sole sotto i 3-4 gradi; a ogni altra ora, di fianco e alle spalle, niente rosa e niente verdi
func prova_il_rosa_c_è_solo_al_crepuscolo() -> void:
	var dati := DatiCielo.new()
	var rosa: float = 0.0
	var verde: float = 0.0
	var dove: String = ""
	for gradi_sole: float in [6.0, 10.0, 14.0, 15.0, 16.0, 30.0, 60.0]:
		for azimut: float in [90.0, 135.0, 180.0]:
			for alto: float in [0.5, 2.0, 4.0, 6.0, 9.0, 12.0]:
				var c: Vector3 = _colore(dati, gradi_sole, azimut, alto)
				if c.x / c.z > rosa:
					rosa = c.x / c.z
					dove = "sole %d, azimut %d, alto %.1f" % [gradi_sole, azimut, alto]
				verde = maxf(verde, c.y / ((c.x + c.z) * 0.5))
	verifica(rosa < 1.02, "dal sole a 6 gradi in su il rosso non passa mai il blu (%.2f, %s)" % [rosa, dove])
	verifica(verde < 1.10, "e l'orizzonte non vira al verde (%.2f)" % verde)
	for gradi_sole: float in [10.0, 14.0, 15.0, 16.0, 30.0]:
		for azimut: float in [135.0, 180.0]:
			var basso: Vector3 = _colore(dati, gradi_sole, azimut, 0.5)
			var alto: Vector3 = _colore(dati, gradi_sole, azimut, 12.0)
			verifica(basso.x / basso.z > 0.65 and basso.x / basso.z < 0.92,
					"sole %d, azimut %d: l'orizzonte opposto è un azzurro lattiginoso appena caldo %s" % [gradi_sole, azimut, basso])
			verifica(alto.x / alto.z < 0.45 and _luma(alto) < _luma(basso), "e sopra torna l'azzurro, più scuro %s" % alto)


func prova_la_cintura_di_venere_con_l_ombra_sotto() -> void:
	var dati := DatiCielo.new()
	for gradi_sole: float in [1.0, -2.0]:
		var ombra: Vector3 = _colore(dati, gradi_sole, 180.0, 0.5)
		var cintura: Vector3 = _colore(dati, gradi_sole, 180.0, 7.0)
		var sopra: Vector3 = _colore(dati, gradi_sole, 180.0, 35.0)
		verifica(cintura.x > cintura.z * 1.1 and cintura.x > cintura.y * 1.1, "sole %d: la cintura è rosa %s" % [gradi_sole, cintura])
		verifica(ombra.z > ombra.x * 1.15 and _luma(ombra) < _luma(cintura), "sotto c'è l'ombra della Terra, grigio-azzurra %s" % ombra)
		verifica(sopra.z > sopra.x * 1.3, "sopra il cielo è azzurro %s" % sopra)
	var mezzodi: Vector3 = _colore(dati, 70.0, 180.0, 1.0)
	verifica(mezzodi.z > mezzodi.x * 1.5, "a mezzogiorno nessun rosa %s" % mezzodi)


## le fasce verticali: sfumature del cielo a 8 bit. Il dithering fermo di mezzo livello le scioglie
func prova_il_cielo_non_fa_fasce() -> void:
	var cielo: Cielo = _cielo("mobile")
	verifica(cielo.get_viewport().use_debanding, "sul telefono l'immagine finita ha il dithering fermo")
	cielo.get_viewport().use_debanding = false
	cielo.imposta_profilo(load("res://profili/high.tres") as ProfiloGrafico)
	verifica(cielo.get_viewport().use_debanding, "e anche col computer")


func prova_il_mare_lontano_ha_il_colore_del_cielo_sull_orizzonte() -> void:
	var testo: String = FileAccess.get_file_as_string(INCLUSO)
	verifica(testo.contains("max(dir.y, 0.015 * (1.0 - a))"), "dove l'aria copre tutto si guarda il cielo sull'orizzonte")
	verifica(testo.contains("return aria_coperta(punto, camera, 0.0);"), "aria_verso è la stessa aria, senza minimo")
	var mare: String = FileAccess.get_file_as_string("res://oceano/mare.gdshader")
	verifica(mare.count("aria_coperta(") == 2 and not mare.contains("aria.a = max("),
			"il mare forza la copertura dentro l'aria, così cambia anche il colore e non solo quanto copre")


## «qui il tempo è diverso» (Mondo.tempo_qui): dentro un rovescio cambiano aria, luce e pioggia di chi guarda, e nient'altro
func prova_il_rovescio_cambia_solo_cio_che_si_vede_da_qui() -> void:
	var cielo: Cielo = _cielo("high")
	var camera := Camera3D.new()
	radice.add_child(camera)
	cielo.imposta_camera(camera)
	Mondo.imposta(11.0, 0.4, 0.15)
	var ambiente: Environment = cielo._ambiente
	var pioggia: Pioggia = cielo._pioggia
	cielo._process(0.016)
	var luce: float = ambiente.tonemap_exposure
	var nebbia: float = ambiente.fog_density
	var toni: PackedFloat32Array = cielo.toni_in_uso()
	verifica(not pioggia._strato.visible, "col bel tempo non piove")
	var cambi: Array[int] = [0]
	var conta: Callable = func() -> void: cambi[0] += 1
	Mondo.cambiato.connect(conta)
	var prima: int = cielo.radianze_rifatte()
	var salto: float = 0.0
	var era: float = luce
	for i: int in 100:
		Mondo.tempo_qui((i + 1) / 100.0, 2.0, 20.0)
		cielo._process(0.016)
		salto = maxf(salto, absf(ambiente.tonemap_exposure - era))
		era = ambiente.tonemap_exposure
	vicino(Mondo.livello_qui(), 2.0, 0.0001, "nel cuore il livello è quello del rovescio")
	vicino(Mondo.copertura_qui(), 1.0, 0.0001, "e il cielo è tutto coperto")
	verifica(pioggia._strato.visible and not pioggia._tende.visible, "piove vicino, senza le tende lontane")
	verifica(ambiente.tonemap_exposure < luce * 0.75, "c'è meno luce (%.2f contro %.2f)" % [ambiente.tonemap_exposure, luce])
	verifica(ambiente.fog_density > nebbia * 8.0, "e l'aria è fitta")
	verifica(salto < luce * 0.05, "la luce cala senza scatti (%.3f)" % salto)
	verifica(cielo.radianze_rifatte() - prima < 25, "sole e riflessi si rifanno a gradini (%d volte su 100)" % (cielo.radianze_rifatte() - prima))
	# sopra le nuvole non piove, nemmeno se sotto c'è un temporale
	var in_basso: Vector3 = pioggia.camera.position
	pioggia.camera.position.y += Pioggia.FINE_PIOGGIA.y
	cielo._process(0.016)
	verifica(not pioggia._strato.visible, "sopra le nuvole niente righe di pioggia")
	pioggia.camera.position = in_basso
	cielo._process(0.016)
	verifica(pioggia._strato.visible, "tornati sotto, piove di nuovo")
	uguale(ambiente.volumetric_fog_sky_affect, 0.0, "la nebbia a volume non scurisce il cielo: faceva una riga all'orizzonte (Ultra)")
	cielo.in_cabina = true
	cielo._process(0.016)
	verifica(not pioggia._strato.visible, "dalla cabina l'acqua sta sul vetro: niente righe davanti al cruscotto")
	cielo.in_cabina = false
	uguale([Mondo.livello, Mondo.foschia, cambi[0]], [0.4, 0.15, 0], "il tempo vero non è cambiato e nessuno è stato avvisato")
	Mondo.tempo_qui(0.0)
	cielo._process(0.016)
	while cielo.toni_in_corso():
		cielo._process(0.016)
	vicino(ambiente.tonemap_exposure, luce, 0.0001, "usciti, la luce è quella di prima")
	vicino(ambiente.fog_density, nebbia, 1e-9, "l'aria anche")
	verifica(Cielo._distanza(cielo.toni_in_uso(), toni) < 0.02 and not pioggia._strato.visible, "e colori e pioggia pure")
	Mondo.cambiato.disconnect(conta)
	_ripristina()


## Nel browser (renderer Compatibility) ALBEDO, EMISSION e il cielo si scrivono in sRGB: senza al_motore() il giorno usciva blu
## cobalto col mare nero (visto il 22/12). E chi è trasparente lì si fonde con blend_mix, se no gli orli escono chiari
func prova_i_colori_sono_gli_stessi_nel_browser() -> void:
	var visti: int = 0
	for cartella: String in ["cielo", "nuvole/sagome", "oceano", "isole"]:
		for file: String in DirAccess.get_files_at("res://" + cartella):
			if not file.ends_with(".gdshader"):
				continue
			var testo: String = FileAccess.get_file_as_string("res://%s/%s" % [cartella, file])
			if testo.contains("shader_type canvas_item"):
				continue
			visti += 1
			var ramo: String = ""
			for riga: String in testo.split("\n"):
				if riga.begins_with("#ifdef NEL_BROWSER"):
					ramo = "browser"
				elif riga.begins_with("#else") and ramo == "browser":
					ramo = "computer"
				elif riga.begins_with("#endif"):
					ramo = ""
				var r: String = riga.strip_edges()
				var scrive: bool = r.begins_with("ALBEDO") or r.begins_with("EMISSION") or (r.begins_with("COLOR") and testo.contains("shader_type sky"))
				if scrive and ramo != "computer":
					verifica(r.contains("= al_motore("), "%s/%s passa il colore da al_motore(): %s" % [cartella, file, r])
				if r.contains("source_color"):
					var nome: String = r.get_slice(" : ", 0).get_slice(" ", 2)
					verifica(testo.contains("da_foto(%s)" % nome) or testo.contains("da_foto(texture(%s," % nome)
							or testo.contains(" = texture(%s, " % nome) and testo.contains(".rgb = da_foto("), "%s/%s legge %s con da_foto()" % [cartella, file, nome])
			if testo.contains("blend_premul_alpha"):
				verifica(testo.contains("#if CURRENT_RENDERER == RENDERER_COMPATIBILITY\nrender_mode unshaded, blend_mix"), file + " nel browser si fonde con blend_mix")
			# col sole che fa ombra quel renderer somma male luce e riempimento: vedi luce_tutta in comune/aria.gdshaderinc
			if testo.contains("void light()"):
				verifica(testo.contains("SPECULAR_LIGHT += luce_tutta(") and testo.contains("fog_disabled"), file + " nel browser mette tutto nella luce del sole")
			verifica(not testo.contains("(quote,") or testo.count("(quote,") == testo.count("quota_di(quote,"), file + " legge le quote con quota_di()")
	verifica(visti >= 9, "shader del mondo controllati: %d" % visti)


## La gradazione sta nei materiali e solo nel browser (altrove c'è già la LUT: due volte no). Cielo, mare, nuvole e tutto ciò che
## il sole illumina passano dalla stessa funzione, se no all'orizzonte resterebbe un bordo
func prova_la_gradazione_e_una_sola_e_solo_nel_browser() -> void:
	var aria: String = FileAccess.get_file_as_string("res://comune/aria.gdshaderinc")
	var corpo: String = aria.get_slice("vec3 gradazione(vec3 c) {", 1).get_slice("\n}", 0)
	verifica(corpo.strip_edges().begins_with("#ifdef NEL_BROWSER") and corpo.strip_edges().ends_with("return c;") and not corpo.contains("texture"),
			"gradazione() fuori dal browser lascia il colore com'è e non legge texture")
	verifica(aria.contains("return sole ? gradazione("), "ciò che il sole illumina (luce_tutta) è gradato")
	for file: String in ["cielo/cielo.gdshader", "oceano/mare.gdshader", "nuvole/sagome/sagoma.gdshader", "nuvole/sagome/velo.gdshader"]:
		verifica(FileAccess.get_file_as_string("res://" + file).contains("gradazione("), file + " passa da gradazione()")


## i due byte nei canali R e G devono dare la stessa quota della mappa a 16 bit
func prova_le_quote_nel_browser_sono_esatte() -> void:
	var valori: Array[int] = [0, 1, 255, 256, 4660, 40000, 65279, 65535]
	var byte := PackedByteArray()
	byte.resize(16)
	for i: int in valori.size():
		byte.encode_u16(i * 2, valori[i])
	var img: Image = GrigliaQuote.in_due_canali(Image.create_from_data(4, 2, false, Image.FORMAT_R16, byte))
	for i: int in valori.size():
		var c: Color = img.get_pixel(i % 4, i / 4)
		verifica(int(round(c.r * 255.0) + round(c.g * 255.0) * 256.0) == valori[i], "quota %d in due canali" % valori[i])


## poche stelle brillanti e tante appena visibili, col centro a punta: tutte forti e piatte sembravano neve
func prova_le_stelle_non_sono_fiocchi() -> void:
	var testo: String = FileAccess.get_file_as_string("res://cielo/cielo.gdshader")
	var riga: String = testo.get_slice("punto *= punto * (", 1).get_slice(") * (grandezza / raggio)", 0)
	uguale(riga, "0.07 + 0.30 * m2 + 1.9 * m2 * m2 * m2 * m2", "le grandezze delle stelle sono quelle guardate in foto")
	var forti: int = 0
	for i: int in 1000:
		var m2: float = pow((i + 0.5) / 1000.0, 2.0)
		if 0.07 + 0.30 * m2 + 1.9 * m2 * m2 * m2 * m2 > 0.8:
			forti += 1
	verifica(forti < 200, "brillano meno di una stella su cinque (%d su mille)" % forti)


## Godot (GLES3, 4.8) rifà la radianza del cielo, 6 facce e 30 passate di filtro, a ogni fotogramma in cui cambiano colore,
## forza o densità della foschia dell'ambiente, anche se sul cielo non pesa: in volo erano tutti i fotogrammi, sul telefono
func prova_la_foschia_non_rifa_il_cielo_a_ogni_fotogramma() -> void:
	var cielo: Cielo = _cielo("mobile")
	var camera := Camera3D.new()
	radice.add_child(camera)
	cielo.imposta_camera(camera)
	Mondo.imposta(6.832, 0.2, 0.15, 72.93)       # il mattino di op3-m1: col sole basso il colore gira molto con la prua
	var ambiente: Environment = cielo._ambiente
	uguale(ambiente.fog_sky_affect, 0.0, "la foschia dell'ambiente sul cielo non pesa: rifarlo per lei è lavoro buttato")
	var senza_commenti: String = RegEx.create_from_string("//[^\n]*").sub(FileAccess.get_file_as_string("res://cielo/cielo.gdshader"), "", true)
	verifica(RegEx.create_from_string("\\b(TIME|POSITION|LIGHT[0-3]_\\w+)\\b").search(senza_commenti) == null,
			"il cielo non usa TIME, POSITION o le luci: Godot lo rifarebbe da solo")
	# [nome, fotogrammi a 30 al secondo, virata in gradi al secondo, salita in m/s, al più tante riscritture]
	for tratto: Array in [["dritto e livellato", 300, 0.0, 0.0, 1], ["salita a 10 m/s", 300, 0.0, 10.0, 6], ["virata a 30 gradi al secondo", 360, 30.0, 0.0, 180]]:
		var rotta: float = 0.0
		var quota: float = 900.0
		var riscritte: int = 0
		var vere: int = 0
		var fuori: int = 0
		var vera_prima := Vector4.ZERO
		for k: int in int(tratto[1]) + 1:
			rotta += deg_to_rad(float(tratto[2]) / 30.0)
			quota += float(tratto[3]) / 30.0
			Mondo.tempo += 1.0 / 30.0
			# in volo niente è mai fermo del tutto: mezzo metro di quota e un decimo di grado di prua
			var alto: float = quota + sin(k * 0.2) * 0.5
			var prua: float = rotta + sin(k * 0.13) * 0.002
			var qui := Vector3(k * 4.0, alto, 0.0)
			camera.look_at_from_position(qui, qui + Vector3(sin(prua), 0.0, -cos(prua)) * 100.0, Vector3.UP)
			var prima: Array = [ambiente.fog_light_color, ambiente.fog_light_energy, ambiente.fog_density]
			cielo._process(1.0 / 30.0)
			var c: Vector3 = cielo.colore_aria(cielo._verso_foschia)
			var d: float = Cielo.densita_foschia(alto, Mondo.nebbia_qui(), Mondo.tempesta_qui())
			var vera := Vector4(c.x, c.y, c.z, d)
			if k > 0:           # il primo fotogramma porta la camera al suo posto
				riscritte += 1 if [ambiente.fog_light_color, ambiente.fog_light_energy, ambiente.fog_density] != prima else 0
				vere += 1 if vera != vera_prima else 0
				fuori += 1 if Cielo.foschia_cambiata(cielo._foschia_scritta, c, d) else 0
			vera_prima = vera
		nota("%s: cielo rifatto in %d fotogrammi su %d (prima %d)" % [tratto[0], riscritte, tratto[1], vere])
		verifica(riscritte <= tratto[4], "%s: la foschia si riscrive al più %d volte (%d)" % [tratto[0], tratto[4], riscritte])
		uguale(fuori, 0, "%s: ciò che è scritto non si distingue mai dal vero" % tratto[0])
	# un fulmine si vede: deve arrivare subito all'ambiente (e, con lui, ai riflessi presi dal cielo)
	Mondo.imposta(11.0, 3.0)
	var t: float = 0.0
	while Fulmini.stato(t, Mondo.tempesta()).x < 0.5 and t < 400.0:
		t += 1.0 / 30.0
	Mondo.tempo = t - 0.5
	cielo._process(1.0 / 30.0)
	var forza: float = _luma_foschia(ambiente)
	Mondo.tempo = t
	cielo._process(1.0 / 30.0)
	verifica(_luma_foschia(ambiente) > forza * 1.1, "il lampo schiarisce subito la foschia (%.3f contro %.3f)" % [_luma_foschia(ambiente), forza])
	_ripristina()


func _luma_foschia(a: Environment) -> float:
	var c: Color = a.fog_light_color.srgb_to_linear()
	return _luma(Vector3(c.r, c.g, c.b)) * a.fog_light_energy


## coperto e pioggia coprono mezzo schermo: cielo e aria si calcolano ai vertici, a ogni punto costavano tre volte tanto
func prova_coperto_e_pioggia_non_calcolano_il_cielo_a_ogni_punto() -> void:
	for via: String in ["nuvole/sagome/velo.gdshader", "nuvole/sagome/sagoma.gdshader", "cielo/tende.gdshader"]:
		var testo: String = FileAccess.get_file_as_string("res://" + via)
		verifica(testo.contains("void fragment()"), via + " si legge")
		var punti: String = testo.get_slice("void fragment()", 1)
		for cara: String in ["aria_verso(", "aria_coperta(", "cielo_colore(", "luce_cielo("]:
			verifica(not punti.contains(cara), "%s non chiama %s in fragment()" % [via, cara])


## di notte nel browser, su iPhone, l'aereo si perdeva nel mare quasi nero: lì l'immagine si espone almeno 1,8 volte di più che altrove
func prova_la_notte_nel_browser_si_legge() -> void:
	var computer: float = Cielo.esposizione(0.0, 1.0, 0.0, false)
	var telefono: float = Cielo.esposizione(0.0, 1.0, 0.0, true)
	verifica(telefono >= computer * 1.8 and telefono <= computer * 2.3, "di notte più luce, ma resta notte (%.2f contro %.2f)" % [telefono, computer])
	uguale(Cielo.esposizione(0.0, 0.0, 0.0, true), Cielo.esposizione(0.0, 0.0, 0.0, false), "di giorno non cambia niente")
	uguale(Cielo.esposizione(1.0, 0.0, 0.0, true), Cielo.esposizione(1.0, 0.0, 0.0, false), "e al tramonto neppure")


## scena campione (30/12): a mezzogiorno l'orizzonte era un latte più chiaro delle nuvole, e il cielo nel browser a fasce
func prova_l_orizzonte_non_è_latte_e_il_cielo_non_fa_fasce() -> void:
	var testo: String = FileAccess.get_file_as_string(INCLUSO)
	for coppia: Array in [["ARIA_ORIZZONTE", Cielo.ORIZZONTE_TINTA], ["ARIA_VICINA", Cielo.ARIA_VICINA]]:
		var v: Vector3 = coppia[1]
		verifica(testo.contains("const vec3 %s = vec3(%.2f, %.2f, %.2f);" % [coppia[0], v.x, v.y, v.z]), "%s uguale in aria.gdshaderinc e cielo.gd" % coppia[0])
		verifica(v.x < v.y and v.y < v.z, "%s sposta verso l'azzurro, non verso il bianco" % coppia[0])
	var cielo: Cielo = _cielo("mobile")
	Mondo.imposta(12.0, 0.0)
	var raso: Vector3 = cielo.colore_verso(Vector2(0.0, 1.0), 0.0, 0.0)
	verifica(raso.z > raso.x * 1.5 and raso.x < 0.45, "a mezzogiorno l'orizzonte è azzurro %s" % raso)
	var shader: String = FileAccess.get_file_as_string("res://cielo/cielo.gdshader")
	var fermo: String = shader.get_slice("un tremolio fermo", 1).get_slice("#endif", 0)
	verifica(fermo.contains("FRAGCOORD") and not fermo.contains("tempo") and not fermo.contains("TIME"), "il cielo nel browser ha il tremolio contro le fasce, fermo")
	_ripristina()
