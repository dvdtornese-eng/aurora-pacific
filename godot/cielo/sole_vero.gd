class_name SoleVero
extends RefCounted
## Dove sta il sole per data, ora locale e luogo: formule astronomiche di J. Meeus («Astronomical Algorithms»), nella
## forma usata dal calcolatore solare NOAA, riscritte qui. Funzioni pure, errore di pochi centesimi di grado fra il 1900
## e il 2100. L'altezza è geometrica: senza la rifrazione, che a 15° vale 0,06° e all'orizzonte mezzo grado.
##
## `fuso_ore` è l'ora dell'orologio meno l'ora di Greenwich: Midway nel 1942 teneva -12, le Salomone +11.

const JD_J2000: float = 2451545.0


## x = altezza sull'orizzonte (gradi), y = azimut (gradi da nord verso est, 0..360)
static func posizione(anno: int, mese: int, giorno: int, ora_locale: float, fuso_ore: float, lat: float, lon: float) -> Vector2:
	var t: float = (giorno_giuliano(anno, mese, giorno, ora_locale - fuso_ore) - JD_J2000) / 36525.0     # secoli
	var lungo_medio: float = fposmod(280.46646 + t * (36000.76983 + 0.0003032 * t), 360.0)
	var anomalia: float = deg_to_rad(357.52911 + t * (35999.05029 - 0.0001537 * t))
	var eccentricita: float = 0.016708634 - t * (0.000042037 + 0.0000001267 * t)
	var centro: float = (1.914602 - t * (0.004817 + 0.000014 * t)) * sin(anomalia) \
			+ (0.019993 - 0.000101 * t) * sin(2.0 * anomalia) + 0.000289 * sin(3.0 * anomalia)
	var nodo: float = deg_to_rad(125.04 - 1934.136 * t)
	var apparente: float = deg_to_rad(lungo_medio + centro - 0.00569 - 0.00478 * sin(nodo))
	var obliquita: float = deg_to_rad(23.0 + (26.0 + (21.448 - t * (46.815 + t * (0.00059 - t * 0.001813))) / 60.0) / 60.0
			+ 0.00256 * cos(nodo))
	var declinazione: float = asin(sin(obliquita) * sin(apparente))

	# equazione del tempo (minuti): di quanto il sole vero è avanti su quello medio
	var y: float = pow(tan(obliquita * 0.5), 2.0)
	var l: float = deg_to_rad(lungo_medio)
	var scarto: float = 4.0 * rad_to_deg(y * sin(2.0 * l) - 2.0 * eccentricita * sin(anomalia)
			+ 4.0 * eccentricita * y * sin(anomalia) * cos(2.0 * l) - 0.5 * y * y * sin(4.0 * l)
			- 1.25 * eccentricita * eccentricita * sin(2.0 * anomalia))

	var ora_solare: float = fposmod((ora_locale - fuso_ore) * 60.0 + scarto + 4.0 * lon, 1440.0)    # minuti
	var angolo: float = deg_to_rad(ora_solare / 4.0 - 180.0)                                       # 0 a mezzogiorno
	var f: float = deg_to_rad(lat)
	var altezza: float = asin(clampf(sin(f) * sin(declinazione) + cos(f) * cos(declinazione) * cos(angolo), -1.0, 1.0))
	var azimut: float = atan2(sin(angolo), cos(angolo) * sin(f) - tan(declinazione) * cos(f)) + PI
	return Vector2(rad_to_deg(altezza), fposmod(rad_to_deg(azimut), 360.0))


## giorno giuliano del calendario gregoriano; `ora_ut` può uscire da 0..24 (cambia giorno da sé)
static func giorno_giuliano(anno: int, mese: int, giorno: int, ora_ut: float) -> float:
	var a: int = anno if mese > 2 else anno - 1
	var m: int = mese if mese > 2 else mese + 12
	var b: int = 2 - a / 100 + a / 400
	return floorf(365.25 * (a + 4716)) + floorf(30.6001 * (m + 1)) + giorno + b - 1524.5 + ora_ut / 24.0


## versore VERSO il sole nel mondo del gioco: +x est, +y alto, -z nord (come Mondo.direzione_sole)
static func direzione(altezza_gradi: float, azimut_gradi: float) -> Vector3:
	var h: float = deg_to_rad(altezza_gradi)
	var a: float = deg_to_rad(azimut_gradi)
	return Vector3(cos(h) * sin(a), sin(h), -cos(h) * cos(a))


## L'ora da dare a Mondo.imposta perché il sole stia alto quanto stava davvero quel giorno in quel luogo. Mondo ha una
## sola tavola del sole (un giorno d'estate ai tropici): il 4 giugno 1942 a Midway le 6:16 dell'orologio sono le 6,75 della tavola.
## L'azimut della tavola a Midway in giugno sbaglia di meno di 2 gradi, d'inverno anche di 40: quello vero (posizione().y) si dà a
## Mondo.imposta come quarto valore.
static func ora_di_tavola(anno: int, mese: int, giorno: int, ora_locale: float, fuso_ore: float, lat: float, lon: float,
		massimo: float = 90.0) -> float:
	var sole: Vector2 = posizione(anno, mese, giorno, ora_locale, fuso_ore, lat, lon)
	return ora_ad_altezza(minf(sole.x, massimo), sole.y < 180.0)


## l'ora della tavola di Mondo in cui il sole sta a `gradi`, di mattina o di pomeriggio
static func ora_ad_altezza(gradi: float, mattina: bool) -> float:
	var prima: float = altezza_di_tavola(6.0 if mattina else 18.0)
	if gradi < prima:      # sotto la tavola il cielo scende di 11,3 gradi all'ora, come aria_sole_vero()
		var ore: float = (prima - gradi) / 11.3
		return 6.0 - ore if mattina else 18.0 + ore
	var bassa: float = 6.0 if mattina else 18.0
	var alta: float = 12.0
	for i: int in 24:
		var mezzo: float = (bassa + alta) * 0.5
		if altezza_di_tavola(mezzo) < gradi:
			bassa = mezzo
		else:
			alta = mezzo
	return (bassa + alta) * 0.5


## altezza del sole (gradi) nella tavola di Mondo, fra le 6 e le 18
static func altezza_di_tavola(ora: float) -> float:
	var f: float = (clampf(ora, 6.0, 18.0) - 6.0) * 2.0
	var i: int = mini(Mondo.TAVOLA_SOLE.size() - 2, int(f))
	return rad_to_deg(asin(Mondo.TAVOLA_SOLE[i].lerp(Mondo.TAVOLA_SOLE[i + 1], f - float(i)).normalized().y))
