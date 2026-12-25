# Asedio

Modo de juego aparte: primera persona, encerrado de noche en el taller, con los animales del laboratorio intentando
entrar. No hay zombis humanos. Es la tercera sección del programa y no cambia el laboratorio, la cetrería ni el taller.

Lo que cada garra le hace a cada tablón lo decide la física del programa. La vida, el daño, los precios y el ritmo son
números del juego.

![La partida: los animales han roto las ventanas del vestíbulo](img/asedio-partida.jpg)

## Cómo se juega

- Empiezas con una **Colt .45**, un cuchillo, dos granadas y 500 puntos, detrás de tablones de **pino**.
- Los animales arrancan los tablones y se cuelan cuando hay hueco para su cuerpo: a una lechuza le bastan dos.
- **Puntos:** por cada acierto, por cada muerte (más a la cabeza) y por cada tablón que pones.
- **En las paredes** se compran armas, munición, mejoras y el material de los tablones. El **cajón de herramientas** da
  un arma al azar; el lanzadiscos solo sale de ahí.
- **Las puertas con escombros** abren salas nuevas, con más ventanas que vigilar y mejor material dentro.
- **La corriente** se da en las calderas. Sin ella no funcionan las trampas, el banco del armero ni la prensa.
- Al superar la ronda hay un respiro para reparar. Cada seis rondas viene una **bandada**: solo rapaces. Desde la
  ronda 8 y cada cuatro, sale un **alfa**: más grande, más duro y con mejores garras. Suelta premio.
- Hay ocho **hojas de cuaderno** por el suelo. Las que encuentras se quedan en el menú.
- Ningún golpe se lleva más de tres cuartos de la vida: siempre da tiempo a reaccionar.
- La partida acaba cuando caes. Se guardan las cinco mejores.

| | Teclado y ratón | Mando |
|---|---|---|
| Andar, mirar | W A S D, ratón | palancas |
| Disparar, apuntar | clic izquierdo, clic derecho | RT, LT |
| Usar; mantenido, reforzar | E | A |
| Recargar, cambiar de arma | R, Q o rueda | X, Y |
| Cuchillo, granada, chicle | V, G, F | B, LB, RB |
| Correr, pausa | Mayús, Esc | palanca a fondo, Start |

En pantalla táctil: la mitad izquierda anda, la derecha mira y los botones están dibujados.

## Los animales

Cada especie tiene sus ataques, con su animación, y un tipo de daño: **arañazo** (surcos que se llevan material),
**punción** (la punta entra y puede asomar al otro lado) o **golpe** (afloja los anclajes).

| Animal | Desde la ronda | Ataques |
|---|---|---|
| Lechuza | 1 | talones por delante; picotazo |
| Halcón | 1 | talones; picado (punción); picotazo |
| Búho | 2 | talones; agarre (punción); picotazo |
| Buitre | 3 | picotazo; talones; aletazo |
| Águila | 4 | talones; picado y agarre (punción); aletazo |
| Águila arpía | 6 | agarre y picado (punción); talones; aletazo |
| Velocirraptor | 7 | desgarro con la hoz; garra en hoz y salto (punción); mordisco; coletazo |
| Casuario | 9 | patada de arriba abajo; patada con la daga (punción); picotazo; cabezazo |
| Tigre | 11 | zarpazo; doble zarpazo; salto (punción); mordisco |
| Oso | 13 | zarpazo; doble zarpazo; embestida; mordisco |
| Velocirraptor de película | 17 | los del velocirraptor, con más alcance |

Además rugen antes de lanzarse, saltan por el hueco de la ventana, miran al soldado, se inclinan en los giros, cojean con
poca vida y caen de tres maneras distintas. Las garras son las del laboratorio, sin tocar.

La ronda 1 trae 5 animales, la 10 trae 22 y la 25, 60, que es el tope.

**Las garras mejoran:** queratina (ronda 1), titanio (5), acero (8), hematites (12), carburo de tungsteno (16),
moissanita (21) y diamante (26). Cada nivel entra poco a poco, mezclado con el anterior. Es el mismo material que se
elige en el laboratorio: cambian el aspecto, lo que raya y el daño. Los ojos encendidos avisan del nivel.

## Los tablones

Golpes de tigre que aguanta un tablón entero, según el material de la garra. Se calculan en `siege_barricade.gd` con
`core/lab/physics.gd`: dureza de garra y tablón, grosor, fuerza y velocidad del animal.

| Tablón | Precio | Queratina | Titanio | Acero | Hematites | Tungsteno | Moissanita | Diamante |
|---|--:|--:|--:|--:|--:|--:|--:|--:|
| Pino, 38 mm | – | 2 | 2 | 2 | 2 | 2 | 2 | 2 |
| Plástico ABS, 24 mm | 500 | 2 | 2 | 2 | 2 | 2 | 2 | 2 |
| Roble, 30 mm | 750 | 2 | 2 | 2 | 2 | 2 | 2 | 2 |
| Puerta de coche, 0,8 mm | 1000 | 14 | 2 | 2 | 2 | 2 | 2 | 2 |
| Cobre, 13 mm | 1300 | 14 | 2 | 2 | 2 | 2 | 2 | 2 |
| Aluminio, 12 mm | 1500 | 14 | 2 | 2 | 2 | 2 | 2 | 2 |
| Vidrio, 26 mm | 2200 | 6 | 6 | 6 | 3 | 3 | 3 | 3 |
| Inoxidable, 9 mm | 3000 | 14 | 14 | 4 | 2 | 2 | 2 | 2 |
| Cuarzo, 25 mm | 5000 | 14 | 14 | 14 | 12 | 3 | 3 | 3 |
| Zafiro, 18 mm | 8500 | 14 | 14 | 14 | 14 | 7 | 4 | 3 |
| Diamante, 8 mm | 15 000 | 14 | 14 | 14 | 14 | 14 | 14 | 6 |

- Con los animales pequeños la diferencia es mayor: la lechuza necesita 8 golpes para el pino, 20 para el ABS y 55 para
  el cobre.
- Un golpe hace dos cosas: **corta** (según durezas, fuerza y grosor) y **afloja** los anclajes (según el empujón y lo
  bien que agarra cada material). Cuenta la mayor. Por eso ninguna ventana es eterna: el oso, que empuja como ninguno,
  tira cualquiera en 6 golpes o menos.
- Las marcas que se ven son las calculadas: posición, número de garras, separación y profundidad. Si una garra
  atraviesa el tablón y estás pegado a él, también te alcanza.

### Cómo se estropea cada uno

| Familia | Arañazo superficial | Arañazo hondo | Perforación | Cómo cae |
|---|---|---|---|---|
| Madera | la fibra aplastada brilla | surco con astillas y rajas a lo largo de la veta | agujero ovalado con una raja a cada lado | se parte en dientes |
| Plástico | se blanquea por tensión | surco con el borde levantado | halo blanco ancho | se parte casi limpio |
| Metal | rayas finas y brillantes | surco con rebaba y vibraciones | pétalos doblados y hundimiento | se parte o se arranca entero |
| Puerta de coche | barniz blanquecino | color, imprimación gris y acero, por capas | rasgada de lado a lado | como el metal |
| Vidrio y piedra | raya con escamas | lascas a los lados | grietas en estrella; en el vidrio, también en anillo | estalla en esquirlas |

![Muestrario de los once materiales](img/asedio-desgaste.jpg)

Muestrario, de arriba abajo en el orden de la tabla: un zarpazo, una perforación y una fila de ellas, con el tablón casi
entero (izquierda) y a punto de ceder (derecha). Las profundidades del muestrario están puestas a mano para comparar; en
la partida las da el cálculo.

Cuando un tablón cede, sus trozos son **cuerpos rígidos del motor de físicas**: se recorta por donde más hondo lo habían
abierto, cada trozo pesa lo que su material (densidad × volumen), rebota y resbala como le toca y conserva sus zarpazos.
Antes de caer, el tablón se abolla o se raja, pierde los clavos de un lado y se queda colgando.

![Tablones de zafiro, rayados por moissanita](img/asedio-materiales.jpg)

## Lo que se mejora

Todo sube de nivel y cada compra encarece la siguiente (`siege_shop.gd`).

| Qué | Dónde | Niveles |
|---|---|---|
| Marco de una ventana | la propia ventana, con todos sus tablones | acero 1000, doble anclaje 2500, rejilla 6000, electrificado 14 000 |
| Arma | banco del armero, en la forja | titanio 5000 (daño ×2), tungsteno 12 000 (×3,6), zafiro 25 000 (×6), diamante 45 000 (×10) |
| Mejoras del soldado | ocho máquinas repartidas | tres niveles: el precio, ×2,5 y ×5 |
| Munición especial | prensa de la armería | incendiaria, helada, eléctrica o explosiva, al azar: 3000 y ×1,5 cada vez |
| Chicles | dos máquinas | doce, al azar: 500 y un 40 % más cada vez; uno en el bolsillo |

La munición de la pared también cuesta más cuanto mejor es el arma.

## El edificio

Cuatro alturas y trece salas, de dibujo propio:

- **Sótano:** calderas (con el cuadro eléctrico), forja y laboratorio, con los tanques.
- **Planta baja:** vestíbulo, armería, nave de máquinas (con el torno, la fresadora y el taladro del programa, y la grúa)
  y patio, bajo la lluvia.
- **Primera:** oficinas, sala de radio, galería y la escalera de incendios.
- **Arriba:** halconera y azotea, con el depósito de agua y la ciudad al fondo.

![El patio de carga, de noche](img/asedio-patio.jpg)

Hay tres trampas con corriente, en las puertas de la nave, la galería y la forja: discos de radial, descarga y vapor.

## Arquitectura

```
core/siege/    reglas, sin gráficos y con semilla: se prueban solas
  siege_data        tablas: garras, tablones, ataques, especies, armas, ventajas
  siege_waves       cuántos, cuáles y con qué garras en cada ronda
  siege_barricade   de la física a la marca y al daño del tablón
  siege_map, siege_nav   salas, ventanas, puertas, compras y caminos
  siege_enemy, siege_game   un animal; la partida entera (step + eventos)
  siege_shop, siege_extra   niveles, precios y chicles; corriente, trampas y cuaderno
app/siege/     lo que se ve y se oye: lee las reglas, no decide nada
  siege_play        une todo: pasa los eventos a marcas, sonidos y efectos
  siege_world, _build, _props, _fittings, _decor   edificio, muebles y detalles
  siege_window, siege_board.gdshader   tablones, anclajes, marcos y marcas
  siege_debris      trozos de tablón con el motor de físicas
  siege_weather, siege_traps   lluvia y tormenta; trampas en marcha
  siege_herd, _moves     animales: modelos del laboratorio, andares y ataques
  siege_player, _arms, _gun   soldado, brazos con cinemática inversa y armas
  siege_hud, _menu, _section   marcador, menú propio, mandos, pausa y récords
tools/siege/   scripts que preparan modelos, texturas y sonidos
```

`siege_look`, `siege_zoo`, `siege_hands` y `siege_demo` son escenas de prueba para sacar capturas y no van en las
compilaciones. La procedencia de cada recurso está en [THIRD-PARTY-NOTICES.md](../THIRD-PARTY-NOTICES.md).

## Pruebas

- `tests/siege`: tablas, física de los tablones, navegación a todas las ventanas, economía y un soldado simulado que
  juega con distinta puntería. Con un 30 % de aciertos cae en la ronda 8-9; con un 70 %, entre la 8 y la 11.
- `tests/app/test_siege_ui.gd` y `test_siege_play.gd`: menú en teléfono y escritorio, récords, mandos táctiles y una
  partida con el edificio y los animales de verdad.

## Ideas pendientes

- Una misión con las máquinas del taller: fabricar las piezas de la sirena que espanta a los animales.
- Mensajes de radio.
- Dos jugadores.
