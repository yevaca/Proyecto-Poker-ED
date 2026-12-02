# Layers Bar (nombre provisional)

Entrega 3 de Estructuras de Datos (UNAL): juego de mentiras y revólver para hasta 5 jugadores en un mismo dispositivo (humanos y bots), en 3D, con presentación no violenta.

**Estado:** lógica, grafos y bots terminados y probados. Pendiente: escena 3D, personajes, revólver central con redoble, menús, Salón de la Fama en pantalla y documentación final.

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
