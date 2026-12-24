# Asedio: turno de noche

Diseño del modo de juego alternativo: guion, reglas y arquitectura. **Todavía no hay nada programado**; este documento
es lo que se va a construir y en qué orden. Es un modo aparte y opcional: no cambia el banco, el coche, la cetrería ni
el taller.

![Boceto: el taller de noche, con la puerta tapiada y los animales fuera](img/asedio-concepto.jpg)

*Boceto hecho con Godot, no una captura del juego. El taller son modelos CC0 de Poly Haven y los animales son los del
simulador.*

**En una frase:** primera persona, encerrado de noche en el taller, con rapaces, velocirraptores, casuarios, tigres y
osos zombis intentando entrar. **No hay zombis humanos.** Lo que aguanta cada barricada lo decide la física de garras
que ya tiene el programa.

Los números marcados **(juego)** son reglas inventadas para que sea divertido y se ajustarán jugando. Los marcados
**(física)** salen de `core/lab/physics.gd`.

---

## 1. Guion

### Premisa

Trabajas en el turno de noche del taller. Durante meses se han reforjado aquí las garras rotas de los animales del
centro de recuperación: primero con acero, luego con tungsteno. Esta noche han vuelto todos a la vez, con los ojos
encendidos, y no vienen a revisión. Fuera no hay cobertura. Dentro tienes máquinas, chapa, clavos y una radio.

Tono de serie B: oscuro pero con humor seco. Sin sangre ni vísceras: el animal abatido se deshace en virutas y ceniza.
Quien habla por la radio es **Central**, solo con texto y siempre una frase corta.

### Actos

| Acto | Rondas | Garras | Quién viene | Qué cambia |
|---|---|---|---|---|
| 1 · Turno de noche | 1-4 | Queratina | Halcón, águila, velocirraptor | Aprendes a disparar, tapiar y comprar. La madera se astilla; la chapa ni se marca |
| 2 · El lote de acero | 5-9 | Acero | Se suman casuario y tigre | La chapa de aluminio deja de ser segura. Se abre la nave de máquinas |
| 3 · Tungsteno | 10-14 | Tungsteno | Se suman oso y buitre | Hasta el inox se raja. Se va la luz y hay que salir al patio a por el generador |
| 4 · La puerta grande | 15 | Tungsteno | **El Oso del turno de noche** | Jefe: embiste el portón. Las balas apenas le hacen nada |
| Sin fin | 16+ | Mezcla | Todos | Puntuación, récords y diamante de forma cosmética |

**El jefe** se vence con el taller: hay que atraerlo bajo la grúa puente y soltarle encima el bloque de matriz, tres
veces. Entre golpe y golpe cambia de hueco y llegan rapaces.

### La misión secreta

Para arreglar la sirena que ahuyenta a los animales hacen falta tres piezas, y se fabrican en las máquinas del
simulador, en versión corta de menos de un minuto: **el eje en el torno**, **la brida en la fresadora** y **los
agujeros en el taladro**. Cuanto mejor queda el acabado (Ra), más dura la sirena. Es lo que hace este modo
distinto de otro juego de zombis.

### Frases de Central (muestra)

- Ronda 1: «Central a taller. Oye, ¿tú has dejado abierta la jaula del halcón?»
- Primera tabla rota: «Eso era pino. El pino no cuenta como puerta.»
- Ronda 5: «Reconozco esas garras. Las soldaste tú. Buen cordón, por cierto.»
- Ronda 10: «Tungsteno. Aparta del inox. Repito: aparta del inox.»
- Jefe: «Ese pesa más que la grúa… no, espera. La grúa pesa más.»

---

## 2. La física manda en las barricadas

Una pasada de garra a fuerza máxima, por especie y material de la garra **(física)**. Profundidad del surco en µm:

| Animal | Pino, cualquier garra | Aluminio, queratina | Aluminio, acero o tungsteno | Inox, acero | Inox, tungsteno |
|---|---|---|---|---|---|
| Halcón | 2162 | 0 | 259 | 2 | 45 |
| Buitre | 1998 | 0 | 134 | 2 | 33 |
| Águila | 5718 | 0 | 910 | 11 | 352 |
| Oso | 5211 | 0 | 657 | 9 | 150 |
| Tigre | 8698 | 0 | 1486 | 25 | 650 |
| Velocirraptor | 11350 | 0 | 1500 (la atraviesa) | 39 | 918 |
| Casuario | 14056 | 0 | la atraviesa | 64 | 1220 |

De aquí salen solas las reglas:

- **Queratina** solo abre madera. **Acero** abre además el aluminio. **Tungsteno** abre además el inox.
- **El diamante no es un cuarto nivel.** Contra madera, aluminio e inox da los mismos números que el tungsteno; solo
  gana contra cosas durísimas como el zafiro. Por eso las garras tienen tres niveles y no cuatro.
- El oso no es el que mejor corta: tiene la garra roma. Su papel es **empujar**, no rajar.
- El vidrio lo rompen el tigre, el oso, el casuario y el velocirraptor; a las rapaces las frena.

La física da la profundidad de una pasada. Que cada zarpazo caiga en un sitio nuevo y reste ese espesor a la barricada
es la regla del juego **(juego)**: en el simulador, cinco pasadas por el mismo surco no profundizan cinco veces más,
sino unas dos.

Golpes para abrir un hueco **(juego, a partir de la física)**: tabla de pino de 45 mm, 4 golpes del casuario, 6 del
tigre y 21 del halcón. Inox de 2 mm con garra de tungsteno, 2 del casuario, 4 del tigre y 45 del halcón. Con garra de
acero, el tigre necesita 81. Los surcos se dibujan en la tabla según se va rompiendo.

---

## 3. Cómo se juega

```text
ronda → entran por los huecos → disparas, tapias, rematas → puntos
   ↑                                                          ↓
respiro de 20 s ← compras armas, abres zonas, mejoras en las máquinas
```

### Animales

| Animal | Papel | Cómo entra | Cómo se le para |
|---|---|---|---|
| Halcón | Pica en vertical y muy rápido | Tragaluz | Hacer ruido o disparar cuando frena |
| Águila | Agarra y te arranca el arma un momento | Ventana alta | Escopeta en el aire |
| Buitre | No ataca: levanta a un caído si lo dejas | Tragaluz | Prioridad de disparo |
| Velocirraptor | Caza en pareja: uno distrae, otro flanquea | Cualquier hueco bajo | Vigilar la espalda |
| Casuario | Carga recta y patada que revienta tablas | Puerta | Esquivar y disparar por detrás |
| Tigre | Acecha en lo oscuro y salta | Ventana | Luz: no salta si lo alumbras |
| Oso | Lento; empuja la barricada entera | Portón | Clavadora o la grúa |

Todos anuncian el ataque con un gesto y un sonido antes de hacer daño, y como mucho atacan dos a la vez **(juego)**.

### Números de partida (juego)

- Animales por ronda: 4 + 2 × ronda. A la vez: 8 en PC y 5 en el móvil. Los Zombies clásicos usan
  [6, 8, 13, 18, 24…](https://jackhanke.github.io/posts/zombies); aquí son menos porque cada animal pesa mucho más.
- Puntos: 10 por impacto, 50 por abatido, +25 en punto débil, +50 a mano y 5 por tabla puesta.
- Con unos 90 puntos por animal salen unos 4500 acumulados en la ronda 5 y 13 500 en la 10. Los precios se fijan con eso.
- Aguantas 4 golpes y te recuperas a los 5 s sin recibir otro.

### Armas

| Arma | De dónde sale | Precio |
|---|---|---|
| Maza y pistola | Desde el principio | — |
| Rifle de cerrojo | Pared, nave principal | 750 |
| Escopeta | Pared, almacén | 1200 |
| Clavadora | Banco; también repara a distancia | 1500 |
| Radial | Nave de máquinas; corta de cerca y gasta disco | 1800 |

**Mejorar en las máquinas** (4000): afilar (más daño), tornear el cañón (menos dispersión) o recubrir de TiN (más
cadencia). Usa las máquinas 3D que ya existen, no un cajón mágico.

### Ventajas

Se compran en taquillas, máximo cuatro: **Guantes de soldador** (aguantas 2 golpes más), **Manos de tornero** (recargas
más rápido), **Botas de seguridad** (corres más), **Café de máquina** (tapias el doble de rápido) y **Mascarilla de
cetrería** (el primer animal que te agarra te suelta).

### Mapa

```text
            patio: generador, coche tapado, valla
        ┌───────── portón (grúa encima) ─────────┐
ventana │            NAVE PRINCIPAL              │ ventana
        ├───── 750 ─────┬──────── 1000 ──────────┤
        │   ALMACÉN     │    NAVE DE MÁQUINAS    │
        │   escopeta    │ torno, fresa, taladro  │
        └── tragaluz ───┴──────── puerta ────────┘
```

Es un circuito cerrado: siempre hay una segunda salida. El portón con la grúa es la imagen que se recuerda.

---

## 4. Qué se aprovecha de otros

Antes de reutilizar nada se abre su archivo de licencia. Este proyecto es MIT y público: solo entra lo compatible.

| Fuente | Licencia comprobada | Decisión |
|---|---|---|
| [Poly Haven](https://polyhaven.com/license): 522 modelos y 877 texturas | CC0 | **Sí, la base del mundo.** Grúa puente, persianas, generador, focos, botellas de soldar, bancos, valla, rifle, pistola, hachas, maza, cielos nocturnos |
| [Simple FPS Weapon System](https://github.com/Jeh3no/godot-simple-fps-weapon-system-asset), Godot 4.4-4.7 | MIT (el código) | **Sí, solo el código** de armas, retroceso y cámara, adaptado. Sus modelos son de terceros y no se copian |
| [Starter Kit FPS](https://github.com/KenneyNL/starter-kit-fps) de Kenney, Godot 4.6 | MIT y recursos CC0 | De referencia. Su estilo de dibujo no pega con el nuestro |
| [Claude of Duty](https://github.com/mshumer/claude-of-duty), hecho con Claude Code | MIT | **Sí, las ideas**: es Three.js, no Godot. Un responsable por sistema, medir el tacto, precargar los shaders |
| [godogen](https://github.com/htdt/godogen), Claude Code con Godot | MIT | Solo consejos sobre fallos típicos de Godot; no se copia código |
| [Abandoned Spaceship](https://github.com/perfoon/abandoned-spaceship-godot-demo), nave abandonada en Godot | **CC BY-NC** en los recursos | **No.** La biblioteca de Godot la anuncia como MIT, pero su archivo de licencia prohíbe el uso comercial de los recursos |

Todo lo que entre se apunta en `THIRD-PARTY-NOTICES.md`, con autor, enlace y licencia, aunque sea CC0 y no obligue.

**Mundo entero o por piezas.** No he encontrado un mundo de Godot ya hecho que sea un taller, realista y con licencia
válida. Montarlo con piezas CC0 da un sitio propio y sin problemas de licencia.

### Lo que enseñan esos proyectos

- El [vídeo de los Zombies hechos por varias IA](https://www.youtube.com/watch?v=UHvXD_qveyE) parte de un motor con
  armas, zombis y sonidos **ya hechos**: las IA solo construyeron el mapa. Conclusión: primero las bases, luego el
  decorado. *(Solo he podido leer el título, la descripción y la miniatura, no ver el vídeo.)*
- En Claude of Duty, trabajar los sistemas de uno en uno mejoró más el resultado que lanzar muchos agentes a la vez.
- Sus puntos flojos fueron las manos, los personajes rígidos y los fotogramas. Aquí serán los mismos.

---

## 5. Arquitectura

La misma división que el resto del programa: las reglas en `core`, sin nodos y con pruebas; lo que se ve en `app`.

```text
godot/core/lab/siege/          reglas puras, deterministas
  siege_state.gd               partida: ronda, puntos, zonas, ventajas; recibe acciones y emite eventos
  siege_waves.gd               qué animales, cuántos y con qué garra (azar con semilla)
  siege_barricade.gd           capas de cada hueco; llama a physics.gd y guarda la tabla de resultados
  siege_weapons.gd             datos de armas y mejoras
  siege_species.gd             vida, velocidad, papel y punto débil de cada especie
  siege_script.gd              frases de Central, actos y misión secreta

godot/app/lab/siege/           lo que se ve y se oye
  siege_page.gd                entrada, pausa, resultados
  world/                       el mapa (.tscn), luces, huecos, navegación
  player/                      movimiento, cámara, retroceso, mandos táctiles
  weapons/                     arma en primera persona, disparo, impactos
  enemies/                     cerebro, desplazamiento y ataque; usa animal3d.gd
  fx/  audio/  hud/

godot/assets/siege/            modelos CC0 ya reducidos, con su lista de procedencia
```

### Reglas

1. **`core` decide, `app` enseña.** La app dice «el tigre 7 ha golpeado el hueco 2»; `core` responde «tabla rota».
   Así una partida entera se simula sin gráficos, en una prueba.
2. **Un vocabulario de eventos** y nada más entre sistemas: `ronda_empieza`, `disparo`, `impacto`, `abatido`,
   `capa_rota`, `dano_jugador`, `compra`, `frase`.
3. **La física no se calcula en cada zarpazo.** Hay 7 especies, 3 garras y 4 materiales: 84 casos que se calculan al
   cargar.
4. **Las garras no se tocan.** El aspecto zombi es un tinte en el cuerpo y luz en los ojos; las garras y sus materiales
   son los de siempre.
5. **Nada se crea a mitad de ronda.** Animales, casquillos y virutas se preparan al cargar y se reutilizan.
6. **Colisiones con formas simples** (cajas y cápsulas), nunca con la malla del modelo.
7. **Luces contadas.** Un número fijo a la vista y pocas con sombra.

### Presupuesto

Medido ahora con nuestros animales, sin tarjeta gráfica:

| | Calidad móvil | Calidad alta |
|---|---|---|
| Triángulos por animal | 9 000-17 300 | 23 700-47 400 |
| Piezas visibles por animal | 39-70 | 39-70 |
| Primera construcción | 62-152 ms | 116-196 ms |
| Copia siguiente | 3-7 ms | 6-10 ms |
| Mover la pose | 0,05-0,12 ms | 0,04-0,07 ms |

Mover ocho animales no es problema para el procesador. El riesgo son las **piezas**: ocho animales son unas 500 piezas
que dibujar, y más con sombras. Objetivos, por comprobar en un equipo real: 60 fps en PC con 8 animales y 30 en el móvil
con 5, y sin tirones al aparecer un animal nuevo.

Los 24 modelos, el cielo y las 5 texturas del boceto ocupan 105 MB sin reducir, y el programa entero lleva hoy 17 MB de
recursos. Límite para este modo: **60 MB**, con texturas más pequeñas para el móvil.

---

## 6. Orden de construcción

Cada fase se puede jugar y se cierra solo cuando cumple su condición.

| Fase | Contenido | Se da por buena cuando |
|---|---|---|
| **0 · Tacto** | Nave vacía, andar, pistola y rifle, un velocirraptor que corre y ataca | Eric dice que apuntar y disparar gusta, y se miden los fps en su PC |
| **1 · Primera partida** | Nave principal con 3 huecos, tablas y chapa, 5 rondas, velocirraptor, águila y tigre, puntos y compras | Se juega de principio a fin y un jugador simulado gana y pierde como se espera |
| **2 · El taller** | Almacén y nave de máquinas, las 7 especies, mejoras y ventajas, 10 rondas | Hay al menos dos formas buenas de gastar los puntos en cada ronda |
| **3 · El final** | Patio, apagón, jefe con la grúa, misión secreta, modo sin fin | Se puede terminar |
| **4 · Móvil y pulido** | Mandos táctiles, calidad reducida, sonido completo, opción de reducir temblor | 30 fps en el móvil de Eric |

### Pruebas

- Partidas completas simuladas con semilla fija: dificultad, economía y que nunca se quede bloqueada.
- Barricadas: la tabla del apartado 2, comprobada contra `physics.gd`.
- Medidas de tacto repetibles: velocidad, tiempo de arranque, retroceso y recuperación.
- Capturas fijas de cada zona para comparar versiones.

---

## 7. Riesgos

1. **Los animales no saben correr.** Tienen posturas, no ciclos de paso, carrera, salto o caída. Es el trabajo más
   grande y el que más se nota; por eso la fase 0 empieza por uno solo.
2. **Los animales desentonan.** En el boceto, el decorado es más realista que ellos. Hay cuerpos más detallados en la
   cetrería, pero son rígidos y el casuario no tiene. Habrá que mejorar piel y pelaje sin tocar las garras.
3. **El tacto no se comprueba con pruebas.** Hace falta que Eric juegue cada fase.
4. **Crecer demasiado.** Si la fase 1 no divierte, se arregla antes de añadir nada.

No llegará al acabado de un Call of Duty. Aspira a ser corto, raro y con una idea propia: las garras y las barricadas
son de verdad. Y no usa nombres, logos ni recursos de otros juegos.
