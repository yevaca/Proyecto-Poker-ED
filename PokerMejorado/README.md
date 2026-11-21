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

Al abrir el juego aparece el menú de **UNAL-In** con el título grande pegado a la izquierda y las opciones debajo: **Modo libre**, **Modo clasificatorio**, **Salón de la Fama**, **Estilos de juego** y **Salir**. De fondo hay una escena cinematográfica en 3D de una mesa de póker filmada en cámara lenta desde varios ángulos (riel bajo, órbita, cartas, cenital y fichas), con fundidos a negro entre planos (`UI/fondo_menu3d.gd`). El mismo fondo, algo oscurecido, se ve detrás de Modo libre, Salón de la Fama y Estilos de juego. Las fichas y cartas se colocan sin solaparse (cada ficha apoyada exacta sobre la anterior y dentro del fieltro). Si el 3D diera problemas en tu equipo, define la variable de entorno `UNALIN_SIN_3D=1` para usar un fondo liso.

### Pantalla de inicio

Antes de empezar se configura la partida:

- **Jugadores humanos y bots:** de 2 a 9 en total.
- **Nombre de cada jugador:** deben tener nombre, máximo 12 caracteres, y no pueden repetirse.
- **Fichas iniciales:** de 100 a 10000, de 100 en 100.
- **Personaje:** a cada jugador (humano o bot) se le asigna uno al azar; con el botón **Personaje ▾** a la derecha de cada jugador se abre una ventana con los 9 personajes para elegir otro. Si se elige uno que ya tiene otro jugador, los dos **intercambian** sus personajes (la casilla dice quién lo tiene), así que nunca se repiten. En el modo clasificatorio se elige en una pantalla previa a jugar.

Luego se pulsa **JUGAR**.

### La mesa

En la columna de jugadores, las letras junto a la apuesta significan: **D** = dealer (quien reparte; el «botón»), **SB** = ciega pequeña y **BB** = ciega grande (las dos apuestas obligatorias con las que empieza cada mano). Hay una leyenda arriba a la izquierda.

- Arriba aparece la **fase** de la mano (preflop, flop, turn o river) y el botón **Volver al menú**.
- En el centro está el **bote** y las cartas comunes de la mesa.
- A los lados están las **tarjetas de los jugadores**, con sus fichas y lo que han apostado en la ronda. El jugador al que le toca está resaltado en amarillo, y el dealer está marcado con (D). Los jugadores retirados o eliminados aparecen atenuados.

### Cómo se juega un turno

El juego se hace en un solo computador, así que las cartas de cada jugador están ocultas hasta que le toca.

1. Quien tenga el turno pulsa **Ver mis cartas**, y los demás no deben mirar.
2. Elige una acción (al empezar cada mano se reparten las cartas con una animación y hasta que termina nadie puede actuar; los bots también esperan un momento antes de jugar para poder seguir las jugadas):

| Botón | Qué hace |
|---|---|
| Retirarse | Abandona la mano. |
| Pasar (check) o Igualar | Pasa si nadie ha subido, o iguala la apuesta (el botón muestra cuánto cuesta). |
| Subir | Sube la apuesta al monto del selector de al lado. Solo se sube de a decenas (10, 20, 30…) y nunca más de lo que se tiene; para apostar todo está ALL-IN. |
| ALL-IN | Apuesta todas sus fichas. |

3. El turno pasa al siguiente jugador, que debe pulsar **Ver mis cartas**.

Si se intenta una jugada no permitida, aparece el aviso "Jugada no válida" y se puede elegir otra.

### Fin de la mano y de la partida

Cuando termina una mano aparece un cuadro con el resultado: quién ganó, cuánto y con qué combinación. Se pulsa **Siguiente mano** para continuar.

Quien se queda sin fichas queda eliminado. La partida termina cuando solo queda un jugador, y aparece el campeón. Ahí se pulsa **Volver al menú** para empezar otra.

### Reglas básicas

Se juega con las reglas de Texas Hold'em: cada jugador recibe dos cartas privadas, hay cinco cartas comunes y gana la mejor combinación de cinco cartas. Las ciegas son de 10 y 20 fichas. Si un jugador hace all-in con menos fichas que los demás, solo puede ganar hasta lo que aportó, y el resto se juega en un bote aparte entre los demás.

## Estructuras de datos usadas

El proyecto usa tres estructuras lineales, cada una en la parte del juego donde resuelve un problema real:

| Estructura | Para qué se usa | Archivo |
|---|---|---|
| Cola circular | El orden de los turnos: cuando juega el último jugador, vuelve a empezar el primero | `Comportamiento/cola_circular.gd` |
| Pila | El mazo de cartas: solo se puede tomar la carta de arriba | `Logica/baraja.gd` |
| Cola con prioridad | Decidir quién gana en el showdown y repartir los botes laterales, ordenando por fuerza de mano o por lo aportado | `Comportamiento/cola_prioridad.gd` |

La explicación detallada de por qué y cómo se usó cada una está en el documento de la entrega.

## Segunda entrega: bots, modos de juego y Salón de la Fama

La segunda entrega agrega bots y tres estructuras **no lineales**, sin reemplazar las lineales de la primera entrega.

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

**Modos de juego**
- **Clasificatorio:** 1 humano (con usuario y contraseña) contra 4 bots difíciles con estilo sorteado entre los 3 predefinidos. Cuenta para el Salón de la Fama (victoria, derrota o abandono). Termina cuando el humano se queda sin fichas o gana.
- **Libre:** uno o varios humanos (cada uno con su nombre) y hasta 8 bots, máximo 9 jugadores en total, con dificultad y estilo por bot. No cuenta para el ranking.

**Estilos:** el botón «Estilos de los bots» del menú permite crear, editar, duplicar y eliminar estilos con sliders y una vista previa en vivo de las probabilidades. Los predefinidos no se editan: se duplican.

**Nota sobre las contraseñas:** se guardan con hash y sal, nunca en texto. Los datos viven en la carpeta `user://` de cada computador, así que el ranking es local y el archivo es editable: la protección evita suplantar a otro jugador dentro del juego, no manipular el archivo a mano.

**Demos para la defensa** (se ejecutan con `godot --headless --path . --script res://tests/demos/<archivo>`):
- `demo_histograma_bots.gd`: la misma situación sorteada 1000 veces por dificultad, con histograma de acciones.
- `demo_bst_vs_avl.gd`: 20 jugadores insertados en orden creciente; altura 20 en un árbol binario simple contra 5 en el AVL.
- `demo_equilibrio_estilos.gd`: partidas bot contra bot con los 3 estilos (resultado aproximado: agresivo 33 %, conservador 29 %, faroleador 38 %).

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

## Uso de inteligencia artificial

El uso de inteligencia artificial en este proyecto fue de aproximadamente el 80 %. Se usó Claude (Anthropic) para escribir buena parte del código en GDScript, en particular la lógica del juego (turnos, reparto de cartas, evaluación de manos, showdown y botes laterales), para crear las pruebas automáticas, para resolver dudas sobre Git y GitHub y para ayudar con la redacción de la documentación.

El equipo no escribió a mano la implementación completa ni aprendió a fondo la sintaxis de GDScript. Lo que sí hizo fue decidir qué construir, dar instrucciones precisas, revisar lo que se generaba y cuestionarlo. Por ejemplo, se discutió qué estructuras de datos tenían sentido para el juego y cuáles serían forzadas, cómo manejar a los jugadores retirados y eliminados sin sacarlos de la cola, y si cada estructura era realmente necesaria. También se hicieron preguntas hasta entender cómo funciona la lógica del programa.

## Videos Entregas

- [Entrega 1](https://drive.google.com/file/d/1YZa4EkOf6QH51I6vR6EutTD8O2deg6do/view?usp=sharing)
- Pendiente
- Pendiente

### Fondo del escenario

El escenario (lo que hay detrás de la mesa verde) se dibuja por código en `UI/fondo_escenario.gd`, sin imágenes. Hay 4 temas: salón de casino, noche azul, madera y alfombra, y neón retro. En el **modo libre** la tecla **F** cambia de tema (se recuerda en `Config.tema_fondo`); el **clasificatorio** usa siempre el salón de casino.

### Personajes y distribución de la pantalla

- Cada jugador recibe uno de los 9 personajes fijos (ver «Aspecto de los personajes»), sin repetir en la mesa. El aspecto **no depende del estilo ni de la dificultad** del bot, para que no delate sus jugadas.
- La interfaz es un HUD superpuesto que no tapa la mesa ni a los jugadores: mis cartas abajo a la izquierda, las cartas de la mesa abajo a la derecha, y los mensajes y botones de acción abajo en el centro. Al terminar la mano, el resultado ocupa el hueco de los botones.

### Pantalla de juego: columna de jugadores y cámara

- **Columna izquierda:** una fila por jugador (cartas, nombre, fichas, D/SB/BB y apuesta en rojo). Las cartas van boca abajo hasta el final de la mano; las propias se ven si eres el único humano, o cuando te toca y pulsas «Ver mis cartas». Los retirados se atenúan y los eliminados desaparecen. La fila se compacta sola de 2 a 9 jugadores.
- **Escenario con cámara:** el jugador en turno se ve grande y al centro, con sus vecinos (en el orden fijo de la mesa) a los lados, más pequeños y atenuados. Al cambiar el turno la cámara se desliza sin saltos (`mesa.gd`: `_lugar`, `_apuntar_camara`). Los demás jugadores siguen en la columna.
- **HUD:** acciones abajo a la izquierda, cartas de la mesa abajo a la derecha, bote arriba a la derecha.
- Pruebas: `tests/test_camara.gd` (82) y `tests/test_layout_mesa.gd` (500).

### Aspecto de los personajes

Hay **9 personajes fijos y sencillos** (`AvatarUI.PERSONAJES`): un chico, una chica de pelo largo, un hombre con afro corto, una señora, un abuelo con bigote, un hombre moreno calvo, una chica con afro, una chica con trenzas y un hombre elegante. A cada jugador le toca uno distinto (como máximo juegan 9), al azar o el que elija, y sin relación con el estilo del bot. Cada personaje tiene además un **color de traje fijo** (1 azul, 2 rojo, 3 verde, 4 morado, 5 café, 6 naranja, 7 turquesa, 8 rosa, 9 gris carbón) que no cambia entre partidas ni según el jugador. Se dibujan por código con cuerpo estrecho, chaqueta con solapas, camisa, cuello, orejas, nariz, ojos con iris, cejas y labios.


### Mejoras tras probar el juego

- **Selector numérico fijo** (`UI/contador.gd`): reemplaza al SpinBox, cuyas flechas aparecían al pasar el mouse y cambiaban el ancho de la interfaz. Ahora tiene botones − y + de tamaño fijo, se puede escribir el número, y siempre queda dentro del rango y en múltiplos del paso.
- **Apuestas en decenas** (`Partida.PASO_APUESTA = 10`): `accion_subir` rechaza montos que no sean decena (salvo el all-in) y los bots redondean sus subidas (`DecisionBot.monto_subida`). El selector de la mesa nunca supera las fichas del jugador.
- **Turno del humano:** corregido el caso en que el humano abría la mano y no aparecían sus opciones (el panel del resultado anterior seguía visible durante la primera actualización).
- **Ritmo de juego:** al empezar cada mano hay un reparto animado (`mesa.retardo_reparto`) y los bots esperan 1,8 s antes de actuar (`retardo_bot`).
- **Estilos predefinidos:** sus valores no se muestran ni se pueden duplicar; solo los estilos propios son visibles y editables.
- **Formulario de inicio de tamaño fijo:** los contadores quedan arriba y las listas de jugadores y bots van en una zona con scroll de alto fijo, así que al agregar o quitar jugadores nada se mueve.
- **Showdown:** al terminar la mano se siguen mostrando todos los jugadores de esa mano (también los que se quedan sin fichas, como «Sin fichas») con sus cartas boca arriba, hasta pulsar «Siguiente mano».
- **Personajes por jugador:** `UI/selector_personaje.gd` (botón que abre una ventana con los 9 personajes) y `Config.personajes` (nombre → índice en `AvatarUI.PERSONAJES`).
- Pruebas: `tests/test_mejoras.gd`.
- **Ciegas progresivas (según las fichas iniciales):** la ciega grande inicial es 1/50 de las fichas iniciales (1000 → 10/20; 10 000 → 100/200) y sube de nivel cada 3 manos (`Partida.MANOS_POR_NIVEL`) multiplicándose por los factores de `Partida.FACTORES_CIEGAS` (para 1000 fichas: 10/20, 20/40, 40/80, 60/120, 100/200, 160/320, 250/500, 400/800…). Con 10 000 fichas todo es 10 veces mayor. Así la partida se acaba hacia las 20–25 manos (con 4 bots, en promedio ≈ 25). La mesa muestra «Mano N · Ciegas A/B» arriba y avisa cuando suben. Se desactiva con `ciegas_progresivas = false` (así funciona la primera entrega).
- **Menú principal cinematográfico y nombre UNAL-In:** fondo 3D construido por código (`UI/fondo_menu3d.gd`), título a la izquierda y opciones debajo (`UI/menu_modos.gd`, `EstiloUI.boton_menu`). Fichas y cartas sin solaparse (colocación por ocupación, apilado exacto). Pruebas: `tests/test_menu.gd`.
- **Tipografía:** Montserrat (interfaz, fuente por defecto del proyecto) y Playfair Display Black (títulos), ambas con licencia libre SIL OFL (carpeta `fuentes/`, helper `UI/fuentes.gd`).
- **Sin nombres de personajes:** solo importa la apariencia; la ventana de elección muestra únicamente los dibujos.
