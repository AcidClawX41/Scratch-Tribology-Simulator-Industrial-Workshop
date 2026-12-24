# Torno: trabajo de interior y dialecto Fanuc T

El torno taladra, mandrina y rosca por dentro, y ejecuta programas en dos lenguajes: Fagor 8055 T y Fanuc T
(sistema A). Aquí están las herramientas, los ciclos, la pieza D y lo que el modelo no hace.

## 1. Cómo se corta por dentro

Vista desde la pared, un agujero es una pieza exterior con el radio al revés. `lathe_bore.gd` es el mismo torno de
`lathe.gd` con el perfil en la coordenada ρ = R0 − r (R0: radio del bruto). Las crestas de avance, la rugosidad y la V de
la rosca salen del mismo cálculo que por fuera. Solo cambian:

- el volumen de cada anillo, π·(r1² − r0²) con los radios de verdad;
- la rugosidad de la pared taladrada: Ra 6,3 µm, la parte alta de lo habitual (1,6–6,3 µm, ASME B46.1);
- los choques: la barra tiene material a los dos lados, y también choca con la pared de enfrente.

Alarmas propias: broca fuera del eje (la pieza gira y la broca no: tiene que ir en X0) y hélice de la broca enterrada
(la viruta no puede salir).

## 2. Herramientas

| Herramienta | Datos | Fuente |
|---|---|---|
| Barra A16R-SCLCR 09-R con CCMT09T304-PF o CCMT09T308-PM | mango Ø16 · agujero mínimo Ø20 · WF 11 · voladizo 64 mm | Sandvik Coromant, *Turning tools 2015*, p. A402 |
| Barra de roscar 266RKF-16-16-R con 266RL-16MM01A150M | mango Ø16 · agujero mínimo Ø20 · WF 12 · paso 1,5 | CoroThread 266, fichas de distribuidores (secundaria) |
| Brocas HSS Ø10, 16, 20 y 22 | DIN 345, mango Morse, punta de 118° | tabla DIN 345 de fabricantes (secundaria) |

Son **estimación**: la media anchura del bloque de la torreta (35 mm), lo que asoma el cuerpo por delante de la punta, y
el largo de filo y la profundidad máxima de la plaquita de roscar.

La punta de la barra de mandrinar es la forma **F5** del Fagor y la de roscar, **F66**.

## 3. Ciclos del Fagor 8055 T por dentro

- **G83, taladrado axial** (§9.6, p. 176-178): `G83 X Z I B D K H C L R`. `B` es el primer paso, `R` el factor que
  reduce los siguientes y `L` el mínimo; `H` es lo que retrocede (sin `H`, sale del todo); `K`, la espera en
  centésimas de segundo.
- **G81, G82, G68 y G69**: el ciclo es interior si el punto de llamada está dentro del agujero. Las demasías se
  restan y la compensación hacia el plato es **G41**, al revés que por fuera.
- **G86 con I negativa**: la profundidad va hacia fuera, así que la rosca es interior.

## 4. Fanuc T, sistema A

Fuente: FANUC, *Series 0i-MODEL F, For Lathe System, Operator's manual*, B-64604EN-1/01.

| Se programa | Qué hace | Página |
|---|---|---|
| X, Z / U, W | absolutas / incrementales (no hay G90/G91) | 13 |
| G98 / G99 | avance por minuto / por vuelta | 13-15 |
| G50 S, G96, G97 | tope de rpm, Vc constante, rpm fijas | 13-15 |
| G32 | roscado de un tramo | 24 |
| G90, G92, G94 | cilindrar, roscar y refrentar en un bloque; modales | 34-46 |
| G71, G72 + G70 | desbaste (tipo I) y acabado del contorno P…Q | 52-57, 74-75 |
| G74 | taladrado con pasos; Q en milésimas | 78 |
| G76 | roscado en varias pasadas, en dos bloques | 82-84 |
| M98 P / M99 | subprogramas `O1234` | — |

**El punto decimal importa.** `X50` son 50 milésimas y `X50.` son 50 mm. El simulador lo ejecuta como el control y avisa.

**Los mismos códigos significan otra cosa:** G71 desbasta en Fanuc y pone milímetros en Fagor; G92 rosca en Fanuc y pone
el tope de rpm en Fagor. Si se escribe un código del otro control, el error dice cuál es el equivalente.

**Diferencias conocidas con un Fanuc real:**

- La retirada a 45° de G71 va aquí en rápido; en el Fanuc, al avance de corte.
- La tabla de correctores usa los códigos de forma del Fagor. La punta imaginaria de Fanuc se numera de otra manera: solo
  coinciden la 3 y la 6.
- La salida de rosca de G92 mide un paso (en el control es un parámetro; el valor es una estimación).

**No soportado, con su mensaje:** macros (`#1`), `,C` y `,R`, G53, G73, G75, G33 y los contornos de tipo II de G71.

## 5. Pieza D · casquillo roscado

Diseño propio para practicar. Bruto Ø50 × 70 de C45E, 25 mm en el plato.

| Cota | Tolerancia | Fuente |
|---|---|---|
| Ø46 por fuera | h9 | ISO 286 |
| Agujero Ø25 | H8 (0 / +0,033) | ISO 286 |
| Rosca M30×1,5 | 6H: D1 28,376 (+0,300), D2 29,026 (+0,200) | ISO 965-1 |
| Longitudes 22, 35 y 36, y chaflán 1×45° | media | ISO 2768-1 |

Los programas de ejemplo están en Fagor (**Pieza D · interior**) y en Fanuc (**D en Fanuc**). También hay una **A en
Fanuc**. Los tres terminan sin paradas y con nota 10 (`test_gcode_inner.gd`, `test_gcode_fanuc.gd`).

## 6. En pantalla

- **Corte** quita un cuarto de la pieza para ver el agujero y la herramienta por dentro. Viene puesto en la pieza D.
- La vista 2D dibuja el agujero, el contorno interior del plano y sus cotas.
- La capa de desviación también colorea la pared del agujero.
- En manual, la lista de herramientas incluye las barras y las brocas.

## 7. Límites del modelo

- **No hay flexión ni vibración de la barra.** En un taller, un voladizo de 4 veces el diámetro es el límite habitual de
  una barra de acero, y se nota en la medida y en el acabado.
- No hay atasco ni calentamiento de la broca, más allá del aviso de la hélice.
- No hay rebaba a la salida de los agujeros ni tronzado.
- El modelo es axisimétrico: la hélice de la rosca existe en el tiempo y en el dibujo, no en el perfil.
