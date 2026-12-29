# Diseño 3D

Todos los modelos son propios. Los vehículos se modelan en **Blender 5.3** con un script de Python y la vegetación se construye por código dentro de Godot.

![Modelos en estudio](modelos/modelos.gif)

[Ver el video completo](modelos/modelos.mp4)

## Vehículos
| Deportivo | Deportivo de pista | Fórmula |
|---|---|---|
| ![Deportivo](modelos/calle.jpg) | ![Deportivo de pista](modelos/pista.jpg) | ![Fórmula](modelos/formula.jpg) |

| Camioneta | Todoterreno | Motocross |
|---|---|---|
| ![Camioneta](modelos/camion.jpg) | ![Todoterreno](modelos/todoterreno.jpg) | ![Motocross](modelos/moto.jpg) |

| Moto de pista | Avión de combate | Helicóptero |
|---|---|---|
| ![Moto de pista](modelos/moto_pista.jpg) | ![Avión de combate](modelos/jet.jpg) | ![Helicóptero](modelos/heli.jpg) |

## Vegetación
| Pino | Palmera |
|---|---|
| ![Pino](modelos/pino.jpg) | ![Palmera](modelos/palmera.jpg) |

## Cómo se hacen
1. `herramientas/blender/vehiculos.py` describe cada vehículo con medidas en coordenadas del juego y exporta a `modelos/*.glb`.
2. Los materiales del archivo solo llevan nombre (`pintura`, `vidrio`, `goma`, `metal`, `luz`, `freno`); `scripts/modelos.gd` les pone color, barniz, brillo y relieve.
3. `scripts/vegetacion.gd` genera pinos y palmeras, que se repiten por el paisaje con MultiMesh.
4. `herramientas/escaparate.gd` produce estas imágenes y el video.

Volver a generar los vehículos:

```
blender --background --python herramientas/blender/vehiculos.py
```
