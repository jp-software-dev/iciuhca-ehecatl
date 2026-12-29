# Inteligencia artificial del juego

Rivales, compañeros y enemigos deciden con reglas escritas en GDScript (IA clásica de videojuegos, sin modelos entrenados).

## Rivales en pista (`scripts/rival.gd`)
- Miran la pista por delante y frenan a tiempo para cada curva.
- Trazan por dentro de la curva y vuelven a su carril en la recta.
- Rebasan buscando el hueco cuando tienen a alguien delante.
- Usan nitro en las rectas y, a veces, toman el atajo.
- Cada uno tiene su habilidad; en algunas carreras uno sale fuerte y puede ganarte.

## Dificultad que se adapta (`scripts/competencia.gd`, `scripts/datos.gd`)
- Su velocidad y aceleración se miden contra tu vehículo con mejoras.
- Si se adelantan aflojan un poco y si se quedan atrás aprietan, para que la carrera sea cerrada.
- La probabilidad de un rival fuerte sube con la dificultad.

## Montaña y motos (`scripts/cross.gd`)
Los rivales avanzan sobre el relieve, sueltan ráfagas de nitro y ajustan el ritmo según tu posición.

## Combate aéreo (`scripts/aire.gd`)
- Los cazas enemigos te persiguen, pasan de largo y regresan.
- Reparten el fuego entre tú y tus compañeros, calculando dónde estarán.
- Las torres de la base adelantan el tiro hacia donde vas.
- Tus compañeros vuelan en formación y disparan al blanco que tienen delante.
