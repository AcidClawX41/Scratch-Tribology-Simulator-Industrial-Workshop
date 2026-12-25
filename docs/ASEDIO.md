# Asedio

Modo de juego aparte: primera persona, encerrado de noche en el taller, con los animales del laboratorio intentando
entrar. No hay zombis humanos. Es la tercera sección del programa y no cambia el laboratorio, la cetrería ni el taller.

Lo que cada garra le hace a cada tablón lo decide la física del programa. La vida, el daño, los precios y el ritmo son
números del juego.

![La partida: los animales han roto las ventanas del vestíbulo](img/asedio-partida.jpg)

## Cómo se juega

- Empiezas con una **Colt .45**, un cuchillo, dos granadas y 500 puntos, detrás de tablones de **pino**.
- Los animales arrancan los tablones y se cuelan cuando hay hueco para su cuerpo: a una lechuza le basta con uno.
- **Puntos:** por cada acierto, por cada muerte (más a la cabeza) y por cada tablón que pones.
- **En las paredes** se compran armas, munición, ventajas y el material de los tablones. En la forja del sótano se
  reforja el arma: el doble de daño y medio cargador más.
- **Las puertas con escombros** abren salas nuevas, con más ventanas que vigilar y mejor material dentro.
- Al superar la ronda hay un respiro para reparar. Cada seis rondas viene una **bandada**: solo rapaces.
- La partida acaba cuando caes. Se guardan las cinco mejores.

| | Teclado y ratón | Mando |
|---|---|---|
| Andar, mirar | W A S D, ratón | palancas |
| Disparar, apuntar | clic izquierdo, clic derecho | RT, LT |
| Usar; mantenido, reforzar | E | A |
| Recargar, cambiar de arma | R, Q o rueda | X, Y |
| Cuchillo, granada | V, G | B, LB |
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
| Buitre | 3 | picotazo; talones |
| Águila | 4 | talones; picado y agarre (punción) |
| Águila arpía | 6 | agarre y picado (punción); talones |
| Velocirraptor | 7 | desgarro con la hoz; garra en hoz y salto (punción); mordisco |
| Casuario | 9 | patada de arriba abajo; patada con la daga (punción); picotazo |
| Tigre | 11 | zarpazo; doble zarpazo; salto (punción); mordisco |
| Oso | 13 | zarpazo; doble zarpazo; embestida; mordisco |
| Velocirraptor de película | 17 | los del velocirraptor, con más alcance |

La ronda 1 trae 5 animales, la 10 trae 22 y la 25, 60, que es el tope.

**Las garras mejoran:** queratina (ronda 1), titanio (5), acero (8), hematites (12), carburo de tungsteno (16),
moissanita (21) y diamante (26). Cada nivel entra poco a poco, mezclado con el anterior. Es el mismo material que se
elige en el laboratorio: cambian el aspecto, lo que raya y el daño. Los ojos encendidos avisan del nivel.

## Los tablones

Golpes de tigre que aguanta un tablón entero, según el material de la garra. Se calculan en `siege_barricade.gd` con
`core/lab/physics.gd`: dureza de garra y tablón, grosor, fuerza y velocidad del animal.

| Tablón | Queratina | Titanio | Acero | Hematites | Tungsteno | Moissanita | Diamante |
|---|--:|--:|--:|--:|--:|--:|--:|
| Pino, 38 mm | 2 | 2 | 2 | 2 | 2 | 2 | 2 |
| Roble, 30 mm | 2 | 2 | 2 | 2 | 2 | 2 | 2 |
| Aluminio, 12 mm | 14 | 2 | 2 | 2 | 2 | 2 | 2 |
| Inoxidable, 9 mm | 14 | 14 | 4 | 2 | 2 | 2 | 2 |
| Cuarzo, 25 mm | 14 | 14 | 14 | 12 | 3 | 3 | 3 |
| Zafiro, 18 mm | 14 | 14 | 14 | 14 | 7 | 4 | 3 |
| Diamante, 8 mm | 14 | 14 | 14 | 14 | 14 | 14 | 6 |

- Una rapaz pequeña tarda más: la lechuza necesita 8 golpes para el pino.
- Aunque la garra no marque el material, el golpe afloja los anclajes. Por eso ninguna ventana es eterna, y el oso, que
  empuja como ninguno, tira cualquiera en 5 golpes.
- Las marcas que se ven son las calculadas: posición, número de garras, separación y profundidad. Los materiales
  frágiles se agrietan alrededor del agujero.
- Si una garra atraviesa el tablón y estás pegado a él, también te alcanza.

![Tablones de zafiro, rayados por moissanita](img/asedio-materiales.jpg)

## El edificio

Tres plantas y ocho salas, de dibujo propio: vestíbulo, armería y nave de máquinas (con el torno, la fresadora y el
taladro del programa) abajo; oficinas, sala de radio y galería arriba; calderas y forja en el sótano.

## Arquitectura

```
core/siege/    reglas, sin gráficos y con semilla: se prueban solas
  siege_data        tablas: garras, tablones, ataques, especies, armas, ventajas
  siege_waves       cuántos, cuáles y con qué garras en cada ronda
  siege_barricade   de la física a la marca y al daño del tablón
  siege_map, siege_nav   salas, ventanas, puertas, compras y caminos
  siege_enemy, siege_game   un animal; la partida entera (step + eventos)
app/siege/     lo que se ve y se oye: lee las reglas, no decide nada
  siege_play        une todo: pasa los eventos a marcas, sonidos y efectos
  siege_world, _build, _props, _window   edificio, muebles y tablones
  siege_herd, _moves     animales: modelos del laboratorio, andares y ataques
  siege_player, _arms, _gun   soldado, brazos con cinemática inversa y armas
  siege_hud, _menu, _section   marcador, menú propio, mandos, pausa y récords
tools/siege/   scripts que preparan modelos, texturas y sonidos
```

`siege_look`, `siege_zoo`, `siege_hands` y `siege_demo` son escenas de prueba para sacar capturas y no van en las
compilaciones. La procedencia de cada recurso está en [THIRD-PARTY-NOTICES.md](../THIRD-PARTY-NOTICES.md).

## Pruebas

- `tests/siege`: tablas, física de los tablones, navegación a todas las ventanas, economía y un soldado simulado que
  juega con distinta puntería. Con un 30 % de aciertos cae en la ronda 7-8; con un 70 %, en la 10-11.
- `tests/app/test_siege_ui.gd` y `test_siege_play.gd`: menú en teléfono y escritorio, récords, mandos táctiles y una
  partida con el edificio y los animales de verdad.

## Ideas pendientes

- Una misión con las máquinas del taller: fabricar las piezas de la sirena que espanta a los animales.
- Un jefe cada quince rondas y mensajes de radio.
- Dos jugadores.
