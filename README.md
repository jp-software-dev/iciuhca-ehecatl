# Iciuhca Ehécatl · Viento Veloz

Videojuego arcade de carreras con estilo low poly, pensado primero para móvil. *Iciuhca Ehécatl* significa "viento veloz" en náhuatl.

> En desarrollo. Probado en PC; la prueba en Android está pendiente.

## Qué tiene
- **Carrera:** 5 rivales y copas de 10 niveles que no se acaban. Cada nivel sortea paisaje y clase de vehículo: todos corren con deportivos o con camionetas.
- **Pistas:** se generan por código en tres estilos (mixta, veloz y técnica); cada carrera estrena una.
- **Contrarreloj:** prueba cualquier vehículo desde la tienda.
- **10 paisajes:** Ciudad, Nieve, Desierto, Costa, Bosque, Montaña, Selva, Cañón, Volcán y Autódromo, con día, atardecer o noche al azar.
- **Tienda y garaje:** 60 vehículos (10 por clase), mejoras, pinturas y estelas de nitro.
- **Aire:** escuadrón de cinco jets o helicópteros contra cazas, artillería y una base; metralleta y misiles.
- **Motos:** montaña (motocross) o carreras en asfalto, cada una con sus niveles.
- **Montaña 4x4 y motocross:** niveles con paisaje al azar, relieve, saltos y piruetas; se sube quedando entre los dos primeros.
- **Dos jugadores:** pantalla dividida en PC (WASD contra flechas); cada quien elige su vehículo de tierra.
- **Pausa en todos los modos:** continuar, reiniciar, configuración y menú principal.
- **Premios:** tu nombre en las listas, trofeos por carrera y monedas.
- **En pista:** derrape, nitro y atajos.

## Tecnologías
| Uso | Tecnología |
|---|---|
| Motor | Godot 4.8 (versión estándar) |
| Lenguaje | GDScript |
| Música | Propia, compuesta por código (`herramientas/musica/componer.py`) |
| Renderizador | Forward+ en computadora, Compatibilidad en celular y web |
| Física | Jolt Physics |
| Gráficos y sonido | Generados por código |

## Cómo jugar
1. Instala [Godot 4.8](https://godotengine.org/download).
2. Importa `project.godot` y presiona **F5**.

| Acción | PC | Móvil |
|---|---|---|
| Acelerar y frenar | W / S o flechas | GAS / FRENO |
| Girar | A / D o flechas | < / > |
| Freno de mano | Espacio | DRIFT |
| Nitro | Shift o N | NITRO |
| Reaparecer | R | R |
| Pausa | Esc | II |
| Aire: disparar y cambiar arma | Espacio y Q | FUEGO y ARMA |

## Estructura
```
escenas/   menú, pista, tienda y arena de pruebas
scripts/   código del juego
PLAN.md    lo que sigue
CREDITOS.md  origen de los recursos
```

## Flujo de trabajo
- `main`: versiones estables.
- `development`: integración de cambios.
- `feat/*`, `fix/*`, `docs/*`: una rama por cambio, con pull request hacia `development`.
- Commits con la convención de Angular.

## Medir el rendimiento
En las versiones de desarrollo, F3 (o tres dedos en el celular) abre un panel con FPS, milisegundos por cuadro, dibujos y memoria. Cada mejora visual se puede apagar, y "Medir todo" guarda en `user://benchmark.csv` cuánto cuesta cada una. Para medir el modo del celular en PC:

```
godot --path . --rendering-method gl_compatibility
```
