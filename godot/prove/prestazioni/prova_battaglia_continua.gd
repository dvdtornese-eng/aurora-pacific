extends Prova
## La prova lunga del collaudo (calore e memoria del telefono) deve restare in battaglia. 22/12, sul Mac: la battaglia finiva
## al terzo minuto e gli altri sette misuravano il menu.


func prova_finita_una_battaglia_ne_comincia_un_altra() -> void:
	var g: Principale = (load("res://avvio/principale.tscn") as PackedScene).instantiate() as Principale
	radice.add_child(g)
	g.scegli(&"op3-m1")
	var lunga: RefCounted = (load("res://prove/prestazioni/battaglia_continua.gd") as GDScript).new() as RefCounted
	lunga.call(&"comincia", g)
	for n: int in 2:
		for i: int in 600:
			await fotogrammi(1)
			if lunga.get(&"in_gioco"):
				break
		verifica(lunga.get(&"in_gioco") and lunga.get(&"partite") == n + 1 and g.scena == &"volo", "si è nella battaglia numero %d" % (n + 1))
		verifica(Sessione.sorgente is ComandiGiocatore, "l'HUD vede i comandi veri")
		var mosso: bool = false
		for i: int in 120:
			Sessione.un_passo()
			mosso = mosso or Sessione.comandi.rollio != 0.0 or Sessione.comandi.beccheggio != 0.0
		verifica(mosso, "l'aereo lo guida il pilota finto")
		Sessione.partita.finita = true
		Sessione.un_passo()
		verifica(not lunga.get(&"in_gioco"), "mentre ricarica i fotogrammi non contano")
	lunga = null
	g.vai(&"volo")
	await g.scena_cambiata
	Sessione.chiudi()
	Mondo.metti_origine(Vector3.ZERO)
