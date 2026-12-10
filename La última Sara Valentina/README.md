# La última Sara Valentina

Entrega 3 de Estructuras de Datos (UNAL): juego de mentiras y revólver para hasta 6 jugadores en un mismo dispositivo (humanos y bots), en 3D, con presentación no violenta.

**Estado:** juego jugable de punta a punta: menú cinematográfico del escenario, partida de 2 a 6 jugadores (humanos y bots) en la escena 3D, revólver con redoble, pantalla de celebración del ganador y Salón de la Fama. La documentación de la entrega está en `docs/Entrega 3 proyecto Estructuras de datos.pdf` (fuente LaTeX en `docs/fuente/entrega3.tex`).

**Cómo ejecutarlo:** abrir esta carpeta con Godot 4.7 («Editar»), esperar a que termine la importación y pulsar F5. Menú: Modo libre, Modo clasificatorio, Salón de la Fama y Salir. En el menú principal y en la partida, el botón de las tres líneas (arriba a la derecha) despliega «Cómo se juega» (las reglas), «Música» y el volumen; en la partida además trae «Salir». Debajo de ese botón, un signo con forma de carta indica cuántas cartas se juegan en la partida; al pulsarlo muestra cuántas hay de cada tipo. El sonido (redoble, disparo, música de fondo) se sintetiza por código; la música se puede quitar desde el menú y un único control de volumen general baja música y efectos a la vez. La ronda sube solo cuando alguien es eliminado: entonces el mazo se reajusta a los jugadores que quedan y el cartel de arriba y el contador lo reflejan. A la izquierda se ve cuántas cartas ha puesto cada jugador en la ronda. Con varios humanos hay un botón para esconder y volver a sacar la mano. La cámara es siempre en primera persona: ojos de un humano vivo o, si solo quedan bots, de un bot. El modo clasificatorio es de 4 jugadores (tú y 3 bots difíciles).

**Reglas del mazo:** Reyes, Reinas y Ases, sin comodines; la mesa pide uno de los tres tipos. El tamaño del mazo y las cartas por mano dependen de los jugadores (`PartidaLiar.CONFIG_MAZO`): 2 jugadores → 12 cartas (4 c/u), 3 → 15 (4 c/u), 4 → 21 (5 c/u), 5 → 27 (5 c/u), 6 → 30 (5 c/u).

**Personajes:** Metacho, Nerd, Gomela, Alterna, Otaku y Hippie. Los bots usan el nombre de su personaje.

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
godot --headless --path . --script res://tests/test_giro_y_encuadre.gd
godot --headless --path . --script res://tests/test_detalles_visuales.gd
godot --headless --path . --script res://tests/test_coherencia_partida.gd
godot --headless --path . --script res://tests/demos/demo_duelos.gd
```
