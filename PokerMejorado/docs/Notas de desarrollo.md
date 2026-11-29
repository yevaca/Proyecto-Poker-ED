# Notas de desarrollo (UNAL-In)

Detalles de interfaz, personajes y mejoras hechas tras probar el juego. No hacen falta para jugar; sirven para entender cómo está hecha la interfaz.

## Fondo del escenario

El escenario (lo que hay detrás de la mesa verde) se dibuja por código en `UI/fondo_escenario.gd`, sin imágenes. Hay 4 temas: salón de casino, noche azul, madera y alfombra, y neón retro. En el **modo libre** la tecla **F** cambia de tema (se recuerda en `Config.tema_fondo`); el **clasificatorio** usa siempre el salón de casino.

## Personajes y distribución de la pantalla

- Cada jugador recibe uno de los 9 personajes fijos (ver «Aspecto de los personajes»), sin repetir en la mesa. El aspecto **no depende del estilo ni de la dificultad** del bot, para que no delate sus jugadas.
- La interfaz es un HUD superpuesto que no tapa la mesa ni a los jugadores: mis cartas abajo a la izquierda, las cartas de la mesa abajo a la derecha, y los mensajes y botones de acción abajo en el centro. Al terminar la mano, el resultado ocupa el hueco de los botones.

## Pantalla de juego: columna de jugadores y cámara

- **Columna izquierda:** una fila por jugador (cartas, nombre, fichas, D/SB/BB y apuesta en rojo). Las cartas van boca abajo hasta el final de la mano; las propias se ven si eres el único humano, o cuando te toca y pulsas «Ver mis cartas». Los retirados se atenúan y los eliminados desaparecen. La fila se compacta sola de 2 a 9 jugadores.
- **Escenario con cámara:** el jugador en turno se ve grande y al centro, con sus vecinos (en el orden fijo de la mesa) a los lados, más pequeños y atenuados. Al cambiar el turno la cámara se desliza sin saltos (`mesa.gd`: `_lugar`, `_apuntar_camara`). Los demás jugadores siguen en la columna.
- **HUD:** acciones abajo a la izquierda, cartas de la mesa abajo a la derecha, bote arriba a la derecha.
- Pruebas: `tests/test_camara.gd` (82) y `tests/test_layout_mesa.gd` (500).

## Aspecto de los personajes

Hay **9 personajes fijos y sencillos** (`AvatarUI.PERSONAJES`): un chico, una chica de pelo largo, un hombre con afro corto, una señora, un abuelo con bigote, un hombre moreno calvo, una chica con afro, una chica con trenzas y un hombre elegante. A cada jugador le toca uno distinto (como máximo juegan 9), al azar o el que elija, y sin relación con el estilo del bot. Cada personaje tiene además un **color de traje fijo** (1 azul, 2 rojo, 3 verde, 4 morado, 5 café, 6 naranja, 7 turquesa, 8 rosa, 9 gris carbón) que no cambia entre partidas ni según el jugador. Se dibujan por código con cuerpo estrecho, chaqueta con solapas, camisa, cuello, orejas, nariz, ojos con iris, cejas y labios.


## Mejoras tras probar el juego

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
