---
title: "UNAL-In · Manual de usuario"
author: "David Santiago Montiel Rodríguez, David Santiago Toro Arias, Jean Carlo Triana Guzmán"
---

# Cómo se juega

## Menú principal

Al abrir el juego aparece el menú de **UNAL-In** con el título a la izquierda y las opciones debajo, sobre una escena 3D de una mesa de póker que se mueve despacio:

| Opción | Qué hace |
|---|---|
| Modo libre | Partida personalizada: eliges cuántos humanos y bots juegan, sus nombres, personajes, dificultad y estilo. No cuenta para el ranking. |
| Modo clasificatorio | 1 humano con usuario y contraseña contra 4 bots difíciles. Cuenta para el Salón de la Fama. |
| Salón de la Fama | El ranking con los 10 mejores jugadores y tu puesto. |
| Estilos de juego | Crear, editar, duplicar y eliminar estilos de juego para los bots. |
| Salir | Cierra el juego. |

Si el fondo 3D diera problemas en tu equipo, define la variable de entorno `UNALIN_SIN_3D=1` para usar un fondo liso.

## Modo libre: configurar la partida

Antes de empezar se configura la partida:

- **Jugadores humanos y bots:** de 2 a 9 en total.
- **Nombre de cada jugador:** deben tener nombre, máximo 12 caracteres, y no pueden repetirse.
- **Fichas iniciales:** de 100 a 10000, de 100 en 100.
- **Dificultad y estilo de cada bot:** Fácil, Intermedio o Difícil, y un estilo de juego (agresivo, conservador, faroleador o uno creado por ti). Los valores de los estilos predefinidos no se muestran: forman parte de la sorpresa.
- **Personaje:** a cada jugador se le asigna uno al azar; con el botón **Personaje ▾** se abre una ventana con los 9 personajes para elegir otro. Si el elegido ya lo tiene otro jugador, los dos **intercambian** sus personajes, así que nunca se repiten.

Luego se pulsa **JUGAR**.

## Modo clasificatorio

1. Escribe tu **usuario** y **contraseña** y pulsa **Iniciar sesión**, o crea el usuario si es la primera vez (usuario de 3 a 16 caracteres, contraseña de al menos 4).
2. Se te asigna un personaje al azar y también a los 4 bots; con **Personaje ▾** puedes cambiar el de cualquiera.
3. Juegas hasta que alguien se queda con todas las fichas. Al terminar aparece una pantalla con tu resultado y tu puesto en el Salón de la Fama. Ganar suma una victoria y una partida; perder o abandonar a la mitad suma solo una partida.

## Salón de la Fama

Muestra el ranking de los 10 mejores, ordenados por victorias (a igualdad, gana quien jugó menos partidas, y luego por nombre), y tu puesto aunque no estés entre los 10. El ranking es local: se guarda en tu computador.

## Estilos de juego

Cada bot juega con un estilo que cambia con qué probabilidad se retira, iguala o sube. Con **Estilos de juego** puedes crear los tuyos (hasta 10): se ajustan cuatro controles (agresividad, cautela, farol y azar) y una vista previa muestra en vivo las probabilidades que tendría un bot. Los estilos predefinidos no se editan, pero se pueden duplicar. Los tuyos se guardan en tu computador.

## La mesa

- Arriba aparece la **fase** de la mano (preflop, flop, turn o river), el número de mano y las ciegas actuales, y el botón **Volver al menú**.
- En la columna de jugadores hay una fila por jugador con sus cartas, nombre, fichas y lo que ha apostado en la ronda (en rojo). Los retirados aparecen atenuados.
- Junto a la apuesta aparecen letras: **D** = dealer (quien reparte, «el botón»), **SB** = ciega pequeña y **BB** = ciega grande (las dos apuestas obligatorias con las que empieza cada mano). Hay una leyenda arriba a la izquierda.
- El jugador en turno se ve grande en el centro del escenario, con sus vecinos a los lados. En el centro está el bote, y las cartas comunes están abajo a la derecha.
- En el modo libre, la tecla **F** cambia el tema del fondo del escenario.

## Cómo se juega un turno

Al empezar cada mano se reparten las cartas con una animación, y hasta que termina nadie puede actuar. Los bots esperan un momento antes de jugar para poder seguir sus jugadas.

Cuando juega un solo humano, ve sus cartas siempre. Si hay varios humanos en el mismo computador, las cartas están ocultas y el que tenga el turno pulsa **Ver mis cartas** (los demás no deben mirar). Luego elige una acción:

| Botón | Qué hace |
|---|---|
| Retirarse | Abandona la mano. |
| Pasar (check) o Igualar | Pasa si nadie ha subido, o iguala la apuesta (el botón muestra cuánto cuesta). |
| Subir | Sube la apuesta al monto del selector de al lado. Solo se sube de a decenas (10, 20, 30…) y nunca más de lo que se tiene; para apostar todo está ALL-IN. |
| ALL-IN | Apuesta todas sus fichas. |

Si se intenta una jugada no permitida, aparece el aviso "Jugada no válida" y se puede elegir otra.

## Fin de la mano y de la partida

Cuando termina una mano se muestran las cartas de todos los jugadores de esa mano y un cuadro con el resultado: quién ganó, cuánto y con qué combinación. Se pulsa **Siguiente mano** para continuar. Quien se queda sin fichas queda eliminado, y la partida termina cuando solo queda un jugador, que es el campeón.

## Reglas básicas

Se juega con las reglas de Texas Hold'em: cada jugador recibe dos cartas privadas, hay cinco cartas comunes y gana la mejor combinación de cinco cartas. Las **ciegas empiezan en 1/50 de las fichas iniciales** (con 1000 fichas: 10 y 20) y **suben cada 3 manos**, así que una partida dura unas 20 a 25 manos. Si un jugador hace all-in con menos fichas que los demás, solo puede ganar hasta lo que aportó, y el resto se juega en un bote aparte entre los demás.

