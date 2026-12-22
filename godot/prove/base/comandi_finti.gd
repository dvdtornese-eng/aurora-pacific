class_name ComandiFinti
extends SorgenteComandi
## Comandi inventati ma sempre uguali, per le prove della base.


func leggi(c: ComandiVolo, passo: int) -> void:
	c.beccheggio = 0.3333 if passo % 7 < 3 else -0.2
	c.rollio = 0.1234
	c.manetta = 0.777
	c.flap = 0.31
	c.fuoco = passo % 10 == 0
	c.sgancio = passo == 5
	c.freni_picchiata = passo % 11 < 5
	c.ordine = 3 if passo == 8 else 0
