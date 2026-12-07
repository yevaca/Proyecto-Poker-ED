# La última Sara Valentina

Entrega 3 de Estructuras de Datos (UNAL): juego de mentiras y revólver para hasta 5 jugadores en un mismo dispositivo (humanos y bots), en 3D, con presentación no violenta.

**Estado:** juego jugable de punta a punta: menú cinematográfico del escenario, partida de 2 a 6 jugadores (humanos y bots) en la escena 3D, revólver con redoble, pantalla de celebración del ganador y Salón de la Fama. Pendiente: sonido, texto del menú de ayuda («?»), documentación final.

**Cómo ejecutarlo:** abrir esta carpeta con Godot 4.7 («Editar»), esperar a que termine la importación y pulsar F5. Menú: Modo libre, Modo clasificatorio, Salón de la Fama y Salir; «Cómo se juega» va de primero (el texto se agregará después). En la partida, el botón de las tres líneas (arriba a la derecha) despliega «Cómo se juega», «Música» y «Salir». El sonido (redoble, disparo, música de fondo) se sintetiza por código; la música se puede quitar desde el menú.

## Estructuras de datos
| Estructura | Dónde |
|---|---|
| Pila | `Logica/mazo_liar.gd` |
| Cola FIFO | `Logica/revolver.gd` (6 cámaras) |
| Cola circular | turnos en `Logica/partida_liar.gd` |
| Cola de prioridad | Dijkstra en `Grafos/grafo_dirigido.gd` |
| Grafos | `GrafoSospecha` (memoria de los bots), `GrafoEstados` (fases), `GrafoSala` (cámara) |
| Árboles de decisión | `Bots/arboles_liar.gd` (Fácil 7, Intermedio 13, Difícil 25 nodos) |
| Diccionarios | `Estilos/gestor_estilos.gd` |
| AVL | `SalonFama/` |

Los grafos son pequeños (4–5 nodos): se justifican por el modelo, no por rendimiento.

## Pruebas
```
godot --headless --path . --import
godot --headless --path . --script res://tests/test_logica.gd
godot --headless --path . --script res://tests/demos/demo_duelos.gd
```
