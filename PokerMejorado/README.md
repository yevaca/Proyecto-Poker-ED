# UNAL-In (Poker mejorado)

Juego de póker Texas Hold'em hecho en Godot 4 con GDScript, como proyecto del curso de Estructuras de Datos (Universidad Nacional de Colombia). Pueden jugar de 2 a 9 personas en un mismo computador.

## Autores

- David Santiago Montiel Rodríguez
- David Santiago Toro Arias
- Jean Carlo Triana Guzmán

Docente: Jonatan Gómez Perdomo

## Cómo abrir el juego

Necesitas Godot 4.7, que es gratis y no se instala: se descarga en <https://godotengine.org/download> y se abre directamente.

1. Descarga el proyecto. Con Git: `git clone https://github.com/yevaca/Proyecto-Poker-ED.git`. O en GitHub, botón **Code → Download ZIP**, y descomprime la carpeta.
2. Abre Godot, haz clic en **Importar**, luego en **Examinar**, y elige el archivo `project.godot` de la carpeta del proyecto.
3. Haz clic en **Importar y editar**. La primera vez tarda un poco.
4. Pulsa **F5**. Se abre la pantalla de inicio del juego.

## Manual de usuario

### Menú principal

Al abrir el juego aparece el menú de **UNAL-In** con el título a la izquierda y las opciones debajo, sobre una escena 3D de una mesa de póker que se mueve despacio:

| Opción | Qué hace |
|---|---|
| Modo libre | Partida personalizada: eliges cuántos humanos y bots juegan, sus nombres, personajes, dificultad y estilo. No cuenta para el ranking. |
| Modo clasificatorio | 1 humano con usuario y contraseña contra 4 bots difíciles. Cuenta para el Salón de la Fama. |
| Salón de la Fama | El ranking con los 10 mejores jugadores y tu puesto. |
| Estilos de juego | Crear, editar, duplicar y eliminar estilos de juego para los bots. |
| Salir | Cierra el juego. |

Si el fondo 3D diera problemas en tu equipo, define la variable de entorno `UNALIN_SIN_3D=1` para usar un fondo liso.

### Modo libre: configurar la partida

Antes de empezar se configura la partida:

- **Jugadores humanos y bots:** de 2 a 9 en total.
- **Nombre de cada jugador:** deben tener nombre, máximo 12 caracteres, y no pueden repetirse.
- **Fichas iniciales:** de 100 a 10000, de 100 en 100.
- **Dificultad y estilo de cada bot:** Fácil, Intermedio o Difícil, y un estilo de juego (agresivo, conservador, faroleador o uno creado por ti). Los valores de los estilos predefinidos no se muestran: forman parte de la sorpresa.
- **Personaje:** a cada jugador se le asigna uno al azar; con el botón **Personaje ▾** se abre una ventana con los 9 personajes para elegir otro. Si el elegido ya lo tiene otro jugador, los dos **intercambian** sus personajes, así que nunca se repiten.

Luego se pulsa **JUGAR**.

### Modo clasificatorio

1. Escribe tu **usuario** y **contraseña** y pulsa **Iniciar sesión**, o crea el usuario si es la primera vez (usuario de 3 a 16 caracteres, contraseña de al menos 4).
2. Se te asigna un personaje al azar y también a los 4 bots; con **Personaje ▾** puedes cambiar el de cualquiera.
3. Juegas hasta que alguien se queda con todas las fichas. Al terminar aparece una pantalla con tu resultado y tu puesto en el Salón de la Fama. Ganar suma una victoria y una partida; perder o abandonar a la mitad suma solo una partida.

### Salón de la Fama

Muestra el ranking de los 10 mejores, ordenados por victorias (a igualdad, gana quien jugó menos partidas, y luego por nombre), y tu puesto aunque no estés entre los 10. El ranking es local: se guarda en tu computador.

### Estilos de juego

Cada bot juega con un estilo que cambia con qué probabilidad se retira, iguala o sube. Con **Estilos de juego** puedes crear los tuyos (hasta 10): se ajustan cuatro controles (agresividad, cautela, farol y azar) y una vista previa muestra en vivo las probabilidades que tendría un bot. Los estilos predefinidos no se editan, pero se pueden duplicar. Los tuyos se guardan en tu computador.

### La mesa

- Arriba aparece la **fase** de la mano (preflop, flop, turn o river), el número de mano y las ciegas actuales, y el botón **Volver al menú**.
- En la columna de jugadores hay una fila por jugador con sus cartas, nombre, fichas y lo que ha apostado en la ronda (en rojo). Los retirados aparecen atenuados.
- Junto a la apuesta aparecen letras: **D** = dealer (quien reparte, «el botón»), **SB** = ciega pequeña y **BB** = ciega grande (las dos apuestas obligatorias con las que empieza cada mano). Hay una leyenda arriba a la izquierda.
- El jugador en turno se ve grande en el centro del escenario, con sus vecinos a los lados. En el centro está el bote, y las cartas comunes están abajo a la derecha.
- En el modo libre, la tecla **F** cambia el tema del fondo del escenario.

### Cómo se juega un turno

Al empezar cada mano se reparten las cartas con una animación, y hasta que termina nadie puede actuar. Los bots esperan un momento antes de jugar para poder seguir sus jugadas.

Cuando juega un solo humano, ve sus cartas siempre. Si hay varios humanos en el mismo computador, las cartas están ocultas y el que tenga el turno pulsa **Ver mis cartas** (los demás no deben mirar). Luego elige una acción:

| Botón | Qué hace |
|---|---|
| Retirarse | Abandona la mano. |
| Pasar (check) o Igualar | Pasa si nadie ha subido, o iguala la apuesta (el botón muestra cuánto cuesta). |
| Subir | Sube la apuesta al monto del selector de al lado. Solo se sube de a decenas (10, 20, 30…) y nunca más de lo que se tiene; para apostar todo está ALL-IN. |
| ALL-IN | Apuesta todas sus fichas. |

Si se intenta una jugada no permitida, aparece el aviso "Jugada no válida" y se puede elegir otra.

### Fin de la mano y de la partida

Cuando termina una mano se muestran las cartas de todos los jugadores de esa mano y un cuadro con el resultado: quién ganó, cuánto y con qué combinación. Se pulsa **Siguiente mano** para continuar. Quien se queda sin fichas queda eliminado, y la partida termina cuando solo queda un jugador, que es el campeón.

### Reglas básicas

Se juega con las reglas de Texas Hold'em: cada jugador recibe dos cartas privadas, hay cinco cartas comunes y gana la mejor combinación de cinco cartas. Las **ciegas empiezan en 1/50 de las fichas iniciales** (con 1000 fichas: 10 y 20) y **suben cada 3 manos**, así que una partida dura unas 20 a 25 manos. Si un jugador hace all-in con menos fichas que los demás, solo puede ganar hasta lo que aportó, y el resto se juega en un bote aparte entre los demás.

## Estructuras de datos usadas

El proyecto usa estructuras lineales (primera entrega) y no lineales (segunda entrega), cada una en la parte del juego donde resuelve un problema real.

### Estructuras lineales (primera entrega)

| Estructura | Para qué se usa | Archivo |
|---|---|---|
| Cola circular | El orden de los turnos: cuando juega el último jugador, vuelve a empezar el primero. También guarda las últimas acciones de cada jugador, para que los bots recuerden cuánto suben los humanos | `Comportamiento/cola_circular.gd` |
| Pila | El mazo de cartas: solo se puede tomar la carta de arriba | `Logica/baraja.gd` |
| Cola con prioridad | Decidir quién gana en el showdown y repartir los botes laterales, ordenando por fuerza de mano o por lo aportado | `Comportamiento/cola_prioridad.gd` |

### Estructuras no lineales (segunda entrega)

La segunda entrega agrega bots y estructuras **no lineales** (árboles y diccionarios), sin reemplazar las lineales de la primera entrega.

| Estructura | Para qué se usa | Archivo |
|---|---|---|
| Árbol de decisión (uno por dificultad: 11, 27 y 45 nodos) | El bot baja de la raíz a una hoja respondiendo preguntas (fuerza de la mano, pot odds, posición, rivales...). La hoja da pesos para retirarse, igualar o subir | `Bots/nodo_decision.gd`, `Bots/arboles_decision.gd` |
| Diccionario de estilos | Estilos de juego por nombre (`agresivo`, `conservador`, `faroleador` y los creados por el jugador, máx. 10). Son multiplicadores que funcionan con cualquier árbol. Se guardan en JSON | `Estilos/gestor_estilos.gd` |
| Diccionario de perfiles | Usuarios con contraseña (hash con sal), partidas y victorias; permite hallar los datos viejos en O(1) antes de actualizar el ranking | `SalonFama/perfiles.gd` |
| Árbol AVL | El ranking del Salón de la Fama: se rebalancea con las 4 rotaciones, da el top 10 y el puesto de un jugador en O(log n) | `SalonFama/arbol_avl.gd` |

**Dificultad de los bots:** cada nivel tiene su propio árbol y se nota al jugar (se puede medir con `tests/demos/demo_duelos.gd` y `tests/demos/demo_dificultad.gd`):
- **Fácil** (11 nodos): bot tímido. Solo mira la fuerza de la mano, se retira con manos flojas, casi no sube y comete errores al azar con frecuencia.
- **Intermedio** (27 nodos): usa pot odds (cuánto cuesta igualar frente al bote), el tamaño de la apuesta y la etapa; iguala cuando le conviene y sube con manos buenas, con algunos errores.
- **Difícil** (45 nodos): hace las cuentas. Estima su probabilidad de ganar **simulando** (reparte cartas al azar a los rivales 100 veces y cuenta cuántas gana, `ContextoBot.simular_equidad`) y la compara con lo que cuesta igualar. Sube por valor, hace semi-faroles con proyectos, farolea en posición, reacciona a los humanos que suben mucho y, con 10 ciegas o menos, juega "todo o nada" (sube con todo o se retira).

Resultado en duelos 1 contra 1 (ciegas progresivas como en el juego; el Intermedio es la referencia): el **Fácil gana ~30 %** de las partidas y el **Difícil ~62-65 %** (el Intermedio, ~50 % por definición). No llega a 70 % porque con ciegas que suben cada 3 manos las partidas son cortas y la suerte pesa mucho. Antes de estos cambios los bots se retiraban ~75 % de las veces ante una apuesta.

**Cómo decide un bot:** el árbol da pesos base, el estilo los multiplica, la dificultad los concentra (exponente) y les agrega ruido, cada acción permitida conserva al menos 2 % y se sortea con un generador aleatorio. Así el bot no es determinista y nunca está 100 % seguro de una jugada.

**Nota sobre las contraseñas:** se guardan con hash y sal, nunca en texto. Los datos viven en la carpeta `user://` de cada computador, así que el ranking es local y el archivo es editable: la protección evita suplantar a otro jugador dentro del juego, no manipular el archivo a mano.

**Demos para la defensa** (se ejecutan con `godot --headless --path . --script res://tests/demos/<archivo>`):
- `demo_histograma_bots.gd`: la misma situación sorteada 1000 veces por dificultad, con histograma de acciones.
- `demo_duelos.gd` y `demo_dificultad.gd`: duelos y mesas entre los tres niveles de bots (ver la tabla de dificultad).
- `demo_bst_vs_avl.gd`: 20 jugadores insertados en orden creciente; altura 20 en un árbol binario simple contra 5 en el AVL.
- `demo_equilibrio_estilos.gd`: partidas bot contra bot con los 3 estilos (resultado aproximado: agresivo 29 %, conservador 43 %, faroleador 28 %).


La explicación detallada de por qué y cómo se usó cada estructura, con su complejidad algorítmica, está en el documento de la entrega: [`docs/Entrega 2, proyecto Estructuras de datos.pdf`](docs/Entrega%202%2C%20proyecto%20Estructuras%20de%20datos.pdf).

## Estructura del proyecto

```
Logica/            Clases base: carta, baraja (pila), mano, jugador, bote, cartas de la mesa
Comportamiento/    Reglas del juego: cola circular, cola con prioridad, evaluador de manos, partida
UI/                Interfaz: menú de modos, partida libre, mesa, estilos, Salón de la Fama y resultados
Bots/              Árboles de decisión, análisis de mano, estilos aplicados y sorteo de acciones
Estilos/           Catálogo de estilos de juego (diccionario + JSON)
SalonFama/         Perfiles (diccionario), árbol AVL y ranking
tests/             Pruebas automáticas y demos (tests/demos)
```

## Pruebas

La lógica del juego tiene pruebas automáticas que se ejecutan sin abrir el editor. Desde la carpeta del proyecto:

```
godot --headless --path . --script res://tests/test_comportamiento.gd
```

Para la segunda entrega hay más suites (`test_bots`, `test_estilos`, `test_salon_fama`, `test_ui_estilos`, `test_ui_modos`, `test_avatar`, `test_layout_mesa`, `test_fondo`, `test_camara`, `test_mejoras`, `test_menu`), que se ejecutan igual cambiando el nombre del archivo.

Si todo está bien, al final aparece `fallos: 0`. Si `godot` no funciona como comando, usa la ruta completa al ejecutable.

## Documentación

| Documento | Dónde está |
|---|---|
| Documentación en el código | Comentarios `##` en cada archivo y función de `Bots/`, `Comportamiento/`, `Estilos/`, `Logica/`, `SalonFama/` y `UI/` |
| Manual de usuario | Sección «Manual de usuario» de este README y [`docs/Manual de usuario.pdf`](docs/Manual%20de%20usuario.pdf) |
| Documento explicativo (estructuras de datos) | [`docs/Entrega 2, proyecto Estructuras de datos.pdf`](docs/Entrega%202%2C%20proyecto%20Estructuras%20de%20datos.pdf) (el de la primera entrega sigue en `docs/`) |
| Código fuente de los documentos (LaTeX y Markdown) | `docs/fuente/` |
| Notas de desarrollo de la interfaz | [`docs/Notas de desarrollo.md`](docs/Notas%20de%20desarrollo.md) |

## Uso de inteligencia artificial

El uso de inteligencia artificial en este proyecto fue de aproximadamente el 80 %. Se usó Claude (Anthropic) para escribir buena parte del código en GDScript, en particular la lógica del juego (turnos, reparto de cartas, evaluación de manos, showdown y botes laterales), para crear las pruebas automáticas, para resolver dudas sobre Git y GitHub y para ayudar con la redacción de la documentación.

El equipo no escribió a mano la implementación completa ni aprendió a fondo la sintaxis de GDScript. Lo que sí hizo fue decidir qué construir, dar instrucciones precisas, revisar lo que se generaba y cuestionarlo. Por ejemplo, se discutió qué estructuras de datos tenían sentido para el juego y cuáles serían forzadas, cómo manejar a los jugadores retirados y eliminados sin sacarlos de la cola, y si cada estructura era realmente necesaria. También se hicieron preguntas hasta entender cómo funciona la lógica del programa.

En la segunda entrega el uso fue similar: el equipo probó el juego, pidió cambios concretos (bots más difíciles, ranking, interfaz y menú) y revisó los resultados; la IA escribió la mayor parte del código y de las pruebas, y ayudó a medir la dificultad de los bots y a redactar la documentación.

## Videos Entregas

- [Entrega 1](https://drive.google.com/file/d/1YZa4EkOf6QH51I6vR6EutTD8O2deg6do/view?usp=sharing)
- Entrega 2 (video de máximo 5 minutos): **pendiente.** Reemplazar esta línea por `[Entrega 2](ENLACE_DEL_VIDEO)` cuando esté subido.
- Entrega 3: pendiente
