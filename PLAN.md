# Plan del juego (ideas aprobadas el 2026-12-28)

Se publicará más adelante. Lo terrestre y lo aéreo son modos separados.

## Hecho
- Carrera con rivales, copas y niveles sin fin, contrarreloj, 10 paisajes y horarios al azar.
- Seis clases con 10 vehículos cada una; nitro y atajos (sin rampas en las pistas).
- Pistas generadas por código, más largas según el nivel; nombre del jugador y trofeos.
- Tienda y garaje: vehículos, mejoras, pinturas y estelas de nitro.
- Modo aéreo: jets y helicópteros, carrera hasta la base y combate.
- Motocross con saltos y piruetas; montaña 4x4 con relieve.
- Pantalla dividida para dos jugadores (solo PC).

## Estado: versión 1.0 de escritorio terminada

- Versión web publicada y documentación de diseño 3D e inteligencia artificial.

## Pendiente para publicar en celular
1. Instalar plantillas de exportación y SDK de Android, y generar el APK.
2. Probar en un teléfono real: controles táctiles, rendimiento (panel con tres dedos) y sonido.
3. iPhone: por decidir.

## Ideas para después
- Materiales de la Fase 2: oclusión ambiental y más detalle en carrocerías.
- Puentes y túneles, modo de eliminación y paisajes nuevos.

## Diseño visual
Hecho: cielo con nubes, cuatro horas y clima, texturas, asfalto mojado, mar con olas,
montañas con relieve, vehículos redondeados con barniz, partículas y estelas.
Solo en computadora (Forward+): reflejos en el piso mojado, sombras de contacto y luz
volumétrica. En celular y web (Compatibility) se ve sin esos tres efectos.
En todos: desenfoque de movimiento, cuartos detrás de las ventanas, huellas en la nieve
y en la terracería, palmeras con hojas. Las cáusticas son brillos pintados en el agua.
Los vehículos se modelan en Blender: cambiar `herramientas/blender/vehiculos.py` y volver a correrlo.
