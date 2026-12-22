extends RefCounted
## I cinque formati, con i margini di sicurezza SIMULATI (alto, destra, basso, sinistra).
const ELENCO: Array = [
	{"nome": "iphone-in-piedi", "dim": Vector2(390, 844), "sicura": [47.0, 0.0, 34.0, 0.0], "tocco": true},
	{"nome": "iphone-di-lato", "dim": Vector2(844, 390), "sicura": [0.0, 47.0, 21.0, 47.0], "tocco": true},
	{"nome": "ipad-in-piedi", "dim": Vector2(820, 1180), "sicura": [24.0, 0.0, 20.0, 0.0], "tocco": true},
	{"nome": "ipad-di-lato", "dim": Vector2(1180, 820), "sicura": [24.0, 0.0, 20.0, 0.0], "tocco": true},
	{"nome": "desktop", "dim": Vector2(1440, 900), "sicura": [0.0, 0.0, 0.0, 0.0], "tocco": false},
]
const LINGUE: PackedStringArray = ["en", "it", "es", "fr", "de", "ja", "pt"]
