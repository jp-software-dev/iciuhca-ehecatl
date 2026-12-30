# Iciuhca Ehécatl · Viento Veloz

Videojuego arcade de carreras con estilo low poly, pensado primero para móvil. *Iciuhca Ehécatl* significa "viento veloz" en náhuatl.

> **Juego terminado (versión 1.0).** Publicado en web, Windows y Android. Hecho con inteligencia artificial y diseño 3D en Blender.

**[Jugar en el navegador](https://iciuhca-ehecatl.vercel.app)** (en el celular, en horizontal).

## Descargar

### Windows
1. Descarga [IciuhcaEhecatl-windows.zip](https://github.com/jp-software-dev/iciuhca-ehecatl/releases/latest/download/IciuhcaEhecatl-windows.zip).
2. Clic derecho sobre el archivo y elige **Extraer todo**.
3. Abre `IciuhcaEhecatl.exe` con doble clic.
4. Si Windows muestra un aviso azul, pulsa **Más información** y luego **Ejecutar de todas formas** (sale porque el programa no está firmado).

### Android
1. Desde el teléfono, descarga [IciuhcaEhecatl.apk](https://github.com/jp-software-dev/iciuhca-ehecatl/releases/latest/download/IciuhcaEhecatl.apk).
2. Toca el archivo descargado.
3. Si lo pide, activa **Permitir apps de esta fuente** y pulsa **Instalar**.

El APK lleva firma de prueba; para publicarlo en Google Play habría que firmarlo de otra forma.

### iPhone
El APK no se puede instalar en iPhone; usa la [versión web](https://iciuhca-ehecatl.vercel.app).

## Progreso
Toca una imagen para ver el video completo.

| 1. Primera versión | 2. Más modos |
|---|---|
| [![Primera versión](docs/progreso/1-primera-version.gif)](docs/progreso/1-primera-version.mp4) | [![Más modos](docs/progreso/2-mas-modos.gif)](docs/progreso/2-mas-modos.mp4) |
| Carreras, tienda y los primeros paisajes. | Jets, helicópteros, motocross, 4x4 y dos jugadores. |

| 3. Diseño y sonido | 4. Versión 1.0 |
|---|---|
| [![Diseño y sonido](docs/progreso/3-diseno-y-sonido.gif)](docs/progreso/3-diseno-y-sonido.mp4) | [![Versión 1.0](docs/progreso/4-version-1.gif)](docs/progreso/4-version-1.mp4) |
| Cielo, clima, modelos detallados y audio. | Menú nuevo, texturas, pinos, palmeras y montañas con relieve. |

## Inteligencia artificial y diseño 3D
[![Modelos 3D del juego](docs/modelos/modelos.gif)](docs/modelos/modelos.mp4)

- **[Diseño 3D](docs/MODELOS.md):** nueve tipos de vehículo modelados en Blender con Python, más pinos y palmeras generados por código.
- **[Inteligencia artificial](docs/INTELIGENCIA.md):** rivales que frenan, rebasan y toman atajos, dificultad que se adapta a tus mejoras y combate aéreo con enemigos y compañeros.

## Qué tiene
- **Carrera:** 5 rivales y copas de 10 niveles que no se acaban. Cada nivel sortea paisaje y clase de vehículo: todos corren con deportivos o con camionetas.
- **Pistas:** se generan por código en tres estilos (mixta, veloz y técnica); cada carrera estrena una.
- **Contrarreloj:** prueba cualquier vehículo desde la tienda.
- **10 paisajes:** Ciudad, Nieve, Desierto, Costa, Bosque, Montaña, Selva, Cañón, Volcán y Autódromo, con día, atardecer o noche al azar.
- **Tienda y garaje:** 60 vehículos (10 por clase), mejoras, pinturas y estelas de nitro.
- **Aire:** escuadrón de cinco jets o helicópteros contra cazas, artillería y una base; metralleta y misiles. A veces cae algún compañero.
- **Motos:** montaña (motocross) o carreras en asfalto, cada una con sus niveles.
- **Montaña 4x4 y motocross:** niveles con paisaje al azar, relieve, saltos y piruetas; se sube quedando entre los dos primeros.
- **Dos jugadores:** pantalla dividida en PC (WASD contra flechas); cada quien elige su vehículo de tierra.
- **Pausa en todos los modos:** continuar, reiniciar, configuración y menú principal.
- **Premios:** tu nombre en las listas, trofeos por carrera y monedas.
- **En pista:** derrape, nitro y atajos.
- **Imagen:** cielo con nubes, clima, agua con oleaje, relieve texturizado, pinos y palmeras, y vehículos modelados en Blender.
- **Sonido:** música y efectos propios, con ajustes de volumen.

## Tecnologías
| Uso | Tecnología |
|---|---|
| Motor | Godot 4.8 (versión estándar) |
| Lenguaje | GDScript |
| Sombreadores | Godot Shader Language (cielo, agua, terreno, fachadas) |
| Modelos 3D | Blender 5.3 con script de Python que exporta `.glb` |
| Música | Propia, compuesta con Python (`herramientas/musica/componer.py`) |
| Renderizador | Forward+ en computadora, Compatibilidad en celular y web |
| Física | Jolt Physics |
| Texturas y efectos de sonido | Generados por código |
| Guardado | `ConfigFile` local |
| Inteligencia artificial | Reglas propias en GDScript para rivales, enemigos y compañeros |
| Web | Exportación WebAssembly publicada en Vercel |

## Cómo jugar
Para abrir el proyecto desde el código:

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
escenas/      menú, pista, tienda, aire, montaña, dos jugadores y arena de pruebas
scripts/      código del juego
modelos/      vehículos en .glb
musica/       música del juego
docs/         diseño 3D, inteligencia artificial y videos
herramientas/ scripts de Blender y de música
PLAN.md       estado del juego
CREDITOS.md   origen de los recursos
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
