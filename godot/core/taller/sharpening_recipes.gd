## Taller industrial · las recetas del tutorial de afilado: qué herramienta, en qué máquina, con qué ángulo y con qué mano.
## Solo datos. Los ángulos son los de sharpening.gd (tests/taller/test_sharpening_guide.gd lo comprueba); la fuerza, el
## tiempo y las pasadas están elegidos con sharpening_sim.gd para que cada receta acabe bien (nota ≥ 9): son del simulador,
## no de un manual. Lo escribe para quien no ha afilado nunca: frases cortas, sin dar nada por sabido.
##
## Receta: { id, group, name, tool, machine, wheel, hand, fast (conviene ×10), leather (pasadas por el cuero, 0 si no),
##   why (por qué ese ángulo y esa máquina), pages: [[título, texto], …] (lecciones antes de empezar), trick, bad }
extends RefCounted

const MR := "mrcm_mr_13b"
const T8 := "tormek_t8"

const GROUPS := [["cero", "Empieza aquí"], ["brocas", "Brocas"], ["cuchillos", "Cuchillos y navajas"], ["otros", "Hacha, césped y fresa"]]

## Lecciones que se repiten.
const PAGE_SAFE := ["Antes de encender nada", "Gafas siempre y cascos si hace ruido. Nada de guantes, mangas sueltas, anillos ni pelo suelto cerca de la muela. Ponte a un lado, no enfrente. No pares la muela con la mano: apágala y espera."]
const PAGE_BLADE := ["Cómo se afila un cuchillo", "El filo son dos cuestas que se juntan. Se gastan las dos por igual hasta que se tocan y sale un hilillo de metal al otro lado: la rebaba. Cuando la notas en todo el largo, el filo está hecho. Falta quitarla en el cuero."]
const PAGE_POINT := ["Cómo es una broca", "Mira la punta de frente: tiene dos filos (los labios) y, en el centro, un puente que no corta (el alma). Afilar es dejar los dos labios igual de largos y con el mismo ángulo. Si uno queda más largo, el agujero sale grande y torcido."]
const PAGE_HAND := ["Sujetarla bien", "Tan fina no cabe en la MR-13B, que empieza en Ø3. Ponla en un portabrocas de mano, con solo unos milímetros fuera, y apoya las dos manos en la mesa. Trabaja con lupa y buena luz."]

const RECIPES := [
	# ───────────── Empieza aquí ─────────────
	{
		"id": "primera_broca", "group": "cero", "name": "Mi primera broca (desde cero)",
		"tool": { "kind": "broca", "diameter_mm": 8.0, "steel_id": "m2", "work_material": "acero", "point_deg": 118.0, "wear_um": 100.0 },
		"machine": MR, "wheel": "cbn", "hand": { "force_n": 10.0, "hold_s": 2.0, "passes": 6 }, "fast": false, "leather": 0,
		"why": "118° es el ángulo de las brocas de toda la vida: vale para acero normal, latón y para casi todo lo de casa.",
		"pages": [
			["Tranqui: aquí no se rompe nada", "Esto es un simulador. Haz lo que diga el recuadro que parpadea y ya está. Si algo te da pereza, pulsa «Hazlo por mí» y mira cómo se hace. Puedes repetirlo las veces que quieras."],
			["¿Cómo sé que una broca no corta?", "Chirría, hay que apretar mucho, sale polvo en vez de virutas y el metal se calienta. Si la miras con luz, el filo gastado brilla: se ve una rayita blanca. Un filo bueno no refleja nada."],
			PAGE_POINT,
			["¿Qué es «el ángulo»?", "Es lo puntiaguda que es la broca. 118° es una punta normal. 135° es más chata y aguanta mejor el acero inoxidable y los duros. Cuanto más pequeño el número, más picuda."],
			PAGE_SAFE,
			["La máquina que vamos a usar", "La MR-13B tiene tres sitios. Izquierda: alinear la broca. Derecha, delante: afilar la punta. Derecha, arriba: afinar el centro. Se va de uno a otro en ese orden, y no hay que tener pulso: la pinza sujeta la broca por ti."],
		],
		"trick": "Haz siempre las mismas pasadas a un lado y al otro: es lo que deja los dos labios iguales.",
		"bad": "Si después taladra torcido, un labio ha quedado más largo que el otro. Vuelve a alinearla y repite.",
	},
	{
		"id": "primer_cuchillo", "group": "cero", "name": "Mi primer cuchillo (desde cero)",
		"tool": { "kind": "cuchillo", "style": "occidental", "use": "cocina", "steel_id": "x50crmov15", "length_mm": 200.0, "thickness_mm": 0.6, "spine_mm": 2.0, "flat_um": 30.0 },
		"machine": T8, "wheel": "sg250", "hand": { "force_n": 10.0, "passes": 20 }, "fast": true, "leather": 14,
		"why": "17,5° por cada lado (35° en total) es lo normal en un cuchillo de cocina europeo: corta fino y no se mella.",
		"pages": [
			["Tranqui: aquí no se corta nadie", "Haz lo que diga el recuadro que parpadea. Si te pierdes, «Hazlo por mí» hace el paso y sigue."],
			PAGE_BLADE,
			["¿Qué es «el ángulo por lado»?", "Lo que inclinas el cuchillo sobre la piedra. Plano es 0°, de pie es 90°. 17,5° es muy tumbado: como si debajo del lomo cupiera justo un dedo. La máquina lleva una plantilla que lo mantiene por ti."],
			["Por qué esta máquina gira tan despacio", "Si el filo se calienta, el acero se ablanda y ya no aguanta afilado. Esta piedra da 100 vueltas por minuto dentro del agua: así no se calienta."],
			PAGE_SAFE,
		],
		"trick": "Para saber si corta, usa una hoja de papel: tiene que cortarla sin engancharse. Nunca lo pruebes con el dedo.",
		"bad": "Si se engancha en un punto, ahí queda filo romo o rebaba: repite solo unas pasadas y vuelve al cuero.",
	},
	{
		"id": "cual_es", "group": "cero", "name": "¿Qué broca tengo? Aprende a distinguirlas",
		"tool": {}, "machine": "", "wheel": "", "hand": {}, "fast": false, "leather": 0, "why": "", "trick": "", "bad": "",
		"pages": [
			["Broca de metal: dos canales y punta chata", "La espiral normal, con la punta en forma de tejado. Es la que se afila en la MR-13B, de Ø3 a Ø13. Más gorda, en la esmeriladora; más fina, a mano."],
			["Broquita de menos de 3 mm", "Es igual que la de arriba, pero en pequeño. Muchas llevan el mango más gordo que la parte que corta. Se afila a mano, con lupa, en una piedra lenta y con toques de un segundo."],
			["Punta de aguja: un cono larguísimo", "Si acaba como una aguja y no tiene espiral, no es una broca: es una punta de grabar. De lado se ve cortada por la mitad. No taladra, raya y fresa. Se afila girándola tumbada, a 15° por lado."],
			["¿Marrón o negra por la punta?", "Muchas veces no está gastada: está sucia de resina quemada. Déjala en remojo en un limpiador de resina y cepíllala con un cepillo de latón. Vuelve a probarla antes de afilar."],
			["¿Acero o metal duro?", "El metal duro es gris oscuro, pesa mucho y se parte sin doblarse. Solo se afila con diamante. El acero rápido (HSS) brilla más y se afila con la piedra o con CBN. A muchas vueltas, nunca con diamante: el acero se lo come."],
			["La que no se afila aquí", "Las de pared llevan una plaquita soldada en la punta y las de madera, un pincho en el centro. En la MR-13B se estropean: la máquina les borra esa forma."],
			["¿Y si es una fresita de bola o dentada?", "Con muchos dientes pequeños no se puede afilar en casa: hay que rehacer cada diente. Cuesta menos comprar otra."],
		],
	},
	# ───────────── Brocas, de la más gruesa a la más fina ─────────────
	{
		"id": "b16", "group": "brocas", "name": "Ø16 muy gruesa · acero · 118° (a mano)",
		"tool": { "kind": "broca", "diameter_mm": 16.0, "steel_id": "m2", "work_material": "acero", "point_deg": 118.0, "wear_um": 100.0 },
		"machine": "einhell_tc_bg_150", "wheel": "", "hand": { "force_n": 10.0, "hold_s": 1.0, "passes": 18, "rest_s": 3.0, "mode": "periferia" }, "fast": true, "leather": 0,
		"why": "No cabe en la MR-13B (llega a Ø13): se hace a pulso en la esmeriladora. 118°, el de uso general.",
		"pages": [PAGE_POINT, ["A pulso en la esmeriladora", "Apoya la broca con el labio horizontal y su eje a 59° de la cara de la muela: 59 + 59 = 118. Toca con el filo y baja un poco el mango, sin girar la broca. Un toque, media vuelta, otro toque igual."], PAGE_SAFE],
		"trick": "Un segundo de contacto y tres de descanso. Si cambia de color, te has pasado de tiempo.",
		"bad": "No la metas de golpe en agua fría cuando quema: el filo se agrieta.",
	},
	{
		"id": "b13", "group": "brocas", "name": "Ø13 gruesa · acero · 118°",
		"tool": { "kind": "broca", "diameter_mm": 13.0, "steel_id": "m2", "work_material": "acero", "point_deg": 118.0, "wear_um": 100.0 },
		"machine": MR, "wheel": "cbn", "hand": { "force_n": 10.0, "hold_s": 2.0, "passes": 8 }, "fast": false, "leather": 0,
		"why": "Es la más gruesa que admite la máquina. 118°: uso general.",
		"pages": [["Cuanto más gruesa, más paciencia", "Tiene mucho más metal que quitar: necesita el doble de pasadas que una fina. No aprietes más para acabar antes, da más pasadas."]],
		"trick": "En las gruesas se nota mucho el afinado del alma: entran con menos fuerza.",
		"bad": "Si el motor baja de vueltas, estás apretando demasiado.",
	},
	{
		"id": "b10_inox", "group": "brocas", "name": "Ø10 · acero inoxidable · 135°",
		"tool": { "kind": "broca", "diameter_mm": 10.0, "steel_id": "m2", "work_material": "inox", "point_deg": 135.0, "wear_um": 100.0 },
		"machine": MR, "wheel": "cbn", "hand": { "force_n": 10.0, "hold_s": 2.0, "passes": 8 }, "fast": false, "leather": 0,
		"why": "135°, más chata: cada labio trabaja menos rato en el inoxidable, que se endurece si lo frotas.",
		"pages": [["El inoxidable no perdona", "Si la broca roza sin cortar, el inoxidable se pone duro y ya no hay quien entre. Por eso la punta va más chata y con el centro bien afinado: que corte desde el primer momento."]],
		"trick": "Al taladrar: pocas vueltas, aprieta con decisión y aceite. Que nunca gire sin morder.",
		"bad": "Si solo sale polvo, para: ya la has quemado.",
	},
	{
		"id": "b8", "group": "brocas", "name": "Ø8 mediana · acero · 118°",
		"tool": { "kind": "broca", "diameter_mm": 8.0, "steel_id": "m2", "work_material": "acero", "point_deg": 118.0, "wear_um": 100.0 },
		"machine": MR, "wheel": "cbn", "hand": { "force_n": 10.0, "hold_s": 2.0, "passes": 6 }, "fast": false, "leather": 0,
		"why": "118°: la broca de uso general.",
		"pages": [], "trick": "Las brocas de medias medidas, como Ø8,5, van en la pinza siguiente: la de 9.",
		"bad": "Si la pinza no la aprieta, la broca se gira y sale torcida.",
	},
	{
		"id": "b6_alu", "group": "brocas", "name": "Ø6 · aluminio · 135°",
		"tool": { "kind": "broca", "diameter_mm": 6.0, "steel_id": "m2", "work_material": "aluminio", "point_deg": 135.0, "wear_um": 100.0 },
		"machine": MR, "wheel": "cbn", "hand": { "force_n": 8.0, "hold_s": 2.0, "passes": 4 }, "fast": false, "leather": 0,
		"why": "Para aluminio lo ideal son 140°. La escala de la máquina acaba en 135°, y sirve igual.",
		"pages": [], "trick": "El aluminio se pega al filo: unas gotas de alcohol o de aceite al taladrar.",
		"bad": "Si el agujero sale con rebaba, la broca está roma o vas muy despacio.",
	},
	{
		"id": "b6_duro", "group": "brocas", "name": "Ø6 · acero duro · 135°",
		"tool": { "kind": "broca", "diameter_mm": 6.0, "steel_id": "m2", "work_material": "acero_duro", "point_deg": 135.0, "wear_um": 100.0 },
		"machine": MR, "wheel": "cbn", "hand": { "force_n": 8.0, "hold_s": 2.0, "passes": 4 }, "fast": false, "leather": 0,
		"why": "135°: más chata, más metal detrás del filo, aguanta más.",
		"pages": [], "trick": "Marca el punto con un granete: una punta chata patina al empezar.",
		"bad": "Si se mella, el acero es demasiado duro para una broca HSS: prueba con metal duro.",
	},
	{
		"id": "b5_md", "group": "brocas", "name": "Ø5 · broca de metal duro · 135°",
		"tool": { "kind": "broca", "diameter_mm": 5.0, "steel_id": "metal_duro", "work_material": "acero_duro", "point_deg": 135.0, "wear_um": 60.0 },
		"machine": MR, "wheel": "sdc", "hand": { "force_n": 6.0, "hold_s": 2.0, "passes": 4 }, "fast": false, "leather": 0,
		"why": "El metal duro solo se deja amolar por el diamante: hay que cambiar la muela de serie (CBN) por la SDC.",
		"pages": [["Cambiar la muela", "Con la máquina desenchufada: tapa fuera, llave de 4 mm, muela SDC puesta, tapa otra vez. El manual pide probarla tres minutos en vacío antes de usarla."]],
		"trick": "Aprieta poco: el metal duro no se dobla, se parte.",
		"bad": "Nunca lo enfríes de golpe: se agrieta por dentro.",
	},
	{
		"id": "b4", "group": "brocas", "name": "Ø4 fina · acero · 118°",
		"tool": { "kind": "broca", "diameter_mm": 4.0, "steel_id": "m2", "work_material": "acero", "point_deg": 118.0, "wear_um": 60.0 },
		"machine": MR, "wheel": "cbn", "hand": { "force_n": 4.0, "hold_s": 1.0, "passes": 4 }, "fast": false, "leather": 0,
		"why": "118°. Lo que cambia es la mano: poca fuerza y toques cortos.",
		"pages": [["Las finas se queman en un suspiro", "Tienen tan poco metal que el calor no tiene adónde ir. La mitad de fuerza y la mitad de tiempo que con una de Ø8."]],
		"trick": "Un segundo por toque. Si el sonido se apaga, ya está: no insistas.",
		"bad": "Si la punta se pone amarilla o azul, ese trozo se ha ablandado: hay que volver a afilar por detrás de la mancha.",
	},
	{
		"id": "b3", "group": "brocas", "name": "Ø3 · la más fina de la máquina · 118°",
		"tool": { "kind": "broca", "diameter_mm": 3.0, "steel_id": "m2", "work_material": "acero", "point_deg": 118.0, "wear_um": 60.0 },
		"machine": MR, "wheel": "cbn", "hand": { "force_n": 3.0, "hold_s": 1.0, "passes": 4 }, "fast": false, "leather": 0,
		"why": "Ø3 es la pinza más pequeña que trae. 118°.",
		"pages": [["El límite de la máquina", "Por debajo de Ø3 no hay pinza. Con esta, casi sin apretar: el peso de la mano sobra."]],
		"trick": "Usa la lupa para ver que los dos labios han quedado iguales.",
		"bad": "Si se dobla al apoyar, asoma demasiado o aprietas de más.",
	},
	{
		"id": "b2", "group": "brocas", "name": "Ø2 muy fina · 118° (a mano)",
		"tool": { "kind": "broca", "diameter_mm": 2.0, "steel_id": "m2", "work_material": "acero", "point_deg": 118.0, "wear_um": 40.0 },
		"machine": T8, "wheel": "sg250", "hand": { "force_n": 3.0, "hold_s": 1.0, "passes": 6, "rest_s": 1.0 }, "fast": false, "leather": 0,
		"why": "118°: el eje de la broca a 59° de la piedra. Una muela lenta y con agua no la quema.",
		"pages": [PAGE_HAND, ["Un toque por lado", "Labio horizontal, broca a 59° de la piedra, un toque de un segundo. Media vuelta al portabrocas y otro toque igual. Cuenta siempre en pares."]],
		"trick": "Haz una marca en el portabrocas: así sabes cuándo has dado media vuelta justa.",
		"bad": "Si se parte, casi siempre es por apretar de lado.",
	},
	{
		"id": "b1", "group": "brocas", "name": "Ø1 finísima · 118° (a mano)",
		"tool": { "kind": "broca", "diameter_mm": 1.0, "steel_id": "m2", "work_material": "acero", "point_deg": 118.0, "wear_um": 20.0 },
		"machine": T8, "wheel": "sg250", "hand": { "force_n": 1.0, "hold_s": 0.5, "passes": 4, "rest_s": 1.0 }, "fast": false, "leather": 0,
		"why": "118°, igual que las grandes. Con 1 N basta: es el peso de una manzana pequeña.",
		"pages": [PAGE_HAND, ["¿Vale la pena?", "Seamos sinceros: una broca nueva de 1 mm cuesta céntimos y afilarla bien pide lupa y pulso. Hazlo para aprender o si no tienes otra."]],
		"trick": "Deja solo 5 mm fuera del portabrocas.",
		"bad": "Si notas que aprietas, ya es demasiado.",
	},
	{
		"id": "aguja", "group": "brocas", "name": "Punta de aguja · acero · 30° (a mano)",
		"tool": { "kind": "punta", "diameter_mm": 3.175, "steel_id": "m2", "point_deg": 30.0, "wear_um": 40.0 },
		"machine": T8, "wheel": "sg250", "hand": { "force_n": 2.0, "hold_s": 2.0, "passes": 8, "rest_s": 1.0 }, "fast": false, "leather": 0,
		"why": "30° en total: 15° por lado. Es lo normal en las puntas de grabar con mango de 3,175 mm (1/8\").",
		"pages": [["Esto no es una broca", "Es una punta de grabar: un cono cortado por la mitad, con un solo filo. Raya, graba y hace chaflanes; no taladra hondo."], ["Primero, límpiala", "Si está marrón es resina quemada. Remojo en limpiador de resina y cepillo de latón. A veces con eso vuelve a cortar."], PAGE_HAND, ["El movimiento", "Túmbala: el eje a 15° de la piedra. Hazla rodar despacio entre los dedos solo por la parte redonda, desde el filo hacia atrás. La cara plana no se toca: si la rebajas, pierde la mitad."]],
		"trick": "Al acabar, pásala dos veces por la uña con cuidado: si resbala, sigue roma; si se clava, está lista.",
		"bad": "La punta es fragilísima: si se te cae de punta, vuelta a empezar.",
	},
	{
		"id": "aguja_md", "group": "brocas", "name": "Punta de aguja · metal duro · 30° (a mano)",
		"tool": { "kind": "punta", "diameter_mm": 3.175, "steel_id": "metal_duro", "point_deg": 30.0, "wear_um": 40.0 },
		"machine": T8, "wheel": "df250", "hand": { "force_n": 2.0, "hold_s": 2.0, "passes": 8, "rest_s": 1.0 }, "fast": false, "leather": 0,
		"why": "30° en total, 15° por lado. En metal duro la piedra normal no hace nada: hace falta la muela de diamante.",
		"pages": [["¿Cómo sé que es metal duro?", "Gris oscuro, pesada y con el mango de 3,175 mm: casi todas las de minitaladro y CNC pequeña lo son. Una lima de acero resbala por encima sin rayarla."], PAGE_HAND],
		"trick": "Diamante, agua y paciencia. Sin apretar.",
		"bad": "Si salta un trocito, no lo arregles a mano: hay que rebajar toda la punta.",
	},
	# ───────────── Cuchillos y navajas ─────────────
	{
		"id": "k_cocina", "group": "cuchillos", "name": "Cocina europeo · 17,5° por lado",
		"tool": { "kind": "cuchillo", "style": "occidental", "use": "cocina", "steel_id": "x50crmov15", "length_mm": 200.0, "thickness_mm": 0.6, "spine_mm": 2.0, "flat_um": 30.0 },
		"machine": T8, "wheel": "sg250", "hand": { "force_n": 10.0, "passes": 20 }, "fast": true, "leather": 14,
		"why": "35° en total: corta bien y aguanta golpes en la tabla.",
		"pages": [], "trick": "Entre afilado y afilado, la chaira de cocina: no afila, endereza el filo.",
		"bad": "El lavavajillas y las tablas de cristal lo dejan romo enseguida.",
	},
	{
		"id": "k_japones", "group": "cuchillos", "name": "Cocina japonés · 14° por lado",
		"tool": { "kind": "cuchillo", "style": "japones", "use": "cocina", "steel_id": "vg10", "length_mm": 210.0, "thickness_mm": 0.4, "spine_mm": 2.0, "flat_um": 20.0 },
		"machine": T8, "wheel": "sg250", "hand": { "force_n": 8.0, "passes": 24 }, "fast": true, "leather": 14,
		"why": "28° en total: más fino que el europeo porque su acero es más duro. A cambio, se mella antes.",
		"pages": [], "trick": "Solo verduras, carne y pescado sin hueso.",
		"bad": "Nunca huesos ni congelados: salta el filo.",
	},
	{
		"id": "k_filetear", "group": "cuchillos", "name": "Filetear y deshuesar fino · 14,5° por lado",
		"tool": { "kind": "cuchillo", "style": "occidental", "use": "fileteo", "steel_id": "14c28n", "length_mm": 180.0, "thickness_mm": 0.4, "spine_mm": 1.5, "flat_um": 25.0 },
		"machine": T8, "wheel": "sg250", "hand": { "force_n": 8.0, "passes": 24 }, "fast": true, "leather": 14,
		"why": "29° en total: hoja fina y flexible que separa el pescado de la espina.",
		"pages": [["Ojo: la hoja se dobla", "Es flexible. Pon la mano libre cerca de la muela para que no se arquee; si no, el centro queda sin afilar."]],
		"trick": "Pasadas ligeras y al mismo ritmo.", "bad": "Si se dobla mientras afilas, el ángulo cambia.",
	},
	{
		"id": "k_carnicero", "group": "cuchillos", "name": "Carnicero · 17,5° por lado",
		"tool": { "kind": "cuchillo", "style": "occidental", "use": "carnicero", "steel_id": "x50crmov15", "length_mm": 250.0, "thickness_mm": 0.7, "spine_mm": 2.5, "flat_um": 40.0 },
		"machine": T8, "wheel": "sg250", "hand": { "force_n": 12.0, "passes": 24 }, "fast": true, "leather": 14,
		"why": "35° en total: carne todo el día y algún roce con el hueso.",
		"pages": [], "trick": "Sigue la curva de la punta levantando un poco el mango.", "bad": "La punta es lo que más se queda sin afilar.",
	},
	{
		"id": "k_macheta", "group": "cuchillos", "name": "Macheta de picar hueso · 22,5° por lado",
		"tool": { "kind": "cuchillo", "style": "occidental", "use": "cuchilla", "steel_id": "x50crmov15", "length_mm": 180.0, "thickness_mm": 1.0, "spine_mm": 4.0, "flat_um": 60.0 },
		"machine": T8, "wheel": "sg250", "hand": { "force_n": 15.0, "passes": 40 }, "fast": true, "leather": 14,
		"why": "45° en total: un filo gordo que no se rompe al golpear.",
		"pages": [], "trick": "No la quieras como una navaja: necesita fuerza, no finura.", "bad": "Con menos ángulo se mella al primer hueso.",
	},
	{
		"id": "k_caza", "group": "cuchillos", "name": "Cuchillo de caza · 17,5° por lado",
		"tool": { "kind": "cuchillo", "style": "occidental", "use": "caza", "steel_id": "14c28n", "length_mm": 110.0, "thickness_mm": 0.7, "spine_mm": 4.0, "flat_um": 30.0 },
		"machine": T8, "wheel": "sg250", "hand": { "force_n": 10.0, "passes": 24 }, "fast": true, "leather": 14,
		"why": "35° en total: despieza bien y aguanta un roce con el hueso.",
		"pages": [["El lomo gordo engaña", "Un cuchillo de caza es grueso, pero el ángulo se mide en el filo, no en el lomo. Fíate de la plantilla."]],
		"trick": "Llévate una piedrecita fina: unas pasadas en el campo y sigue.", "bad": "Sangre y sal: sécalo siempre o se pica.",
	},
	{
		"id": "k_bolsillo", "group": "cuchillos", "name": "Navaja de bolsillo · 17,5° por lado",
		"tool": { "kind": "cuchillo", "style": "occidental", "use": "caza", "steel_id": "14c28n", "length_mm": 75.0, "thickness_mm": 0.5, "spine_mm": 2.5, "height_mm": 22.0, "flat_um": 25.0 },
		"machine": T8, "wheel": "sg250", "hand": { "force_n": 7.0, "passes": 20 }, "fast": true, "leather": 14,
		"why": "35° en total: el mismo que el de caza. Vale para cuerda, cartón, fruta y madera blanda.",
		"pages": [["Ábrela y bloquéala", "Comprueba que el seguro está puesto antes de acercarla a la muela: que no se te cierre en los dedos."]],
		"trick": "Límpiala por dentro al acabar: el polvo de la piedra gasta el eje.", "bad": "Si la hoja tiene dientes de sierra, esa parte no se afila aquí.",
	},
	{
		"id": "k_talla", "group": "cuchillos", "name": "Cuchillo de talla de madera · 11,5° por lado",
		"tool": { "kind": "cuchillo", "style": "occidental", "use": "talla", "steel_id": "1095", "length_mm": 80.0, "thickness_mm": 0.6, "spine_mm": 2.5, "height_mm": 20.0, "flat_um": 15.0 },
		"machine": T8, "wheel": "sg250", "hand": { "force_n": 8.0, "passes": 30 }, "fast": true, "leather": 16,
		"why": "23° en total: muy fino, para que la madera se corte y no se astille.",
		"pages": [], "trick": "En talla, el cuero manda: unas pasadas cada media hora y casi nunca hace falta la piedra.", "bad": "No hagas palanca: con este filo se parte.",
	},
	{
		"id": "k_afeitar", "group": "cuchillos", "name": "Navaja de afeitar · 8,5° por lado",
		"tool": { "kind": "cuchillo", "style": "occidental", "use": "navaja", "steel_id": "1095", "length_mm": 70.0, "thickness_mm": 0.3, "spine_mm": 5.0, "height_mm": 18.0, "flat_um": 6.0 },
		"machine": T8, "wheel": "sg250", "hand": { "force_n": 4.0, "passes": 30 }, "fast": true, "leather": 16,
		"why": "17° en total: el filo más fino de todos.",
		"pages": [["Aviso de amigo", "Una navaja buena se repasa tumbada sobre una piedra plana muy fina, apoyando a la vez lomo y filo: el propio lomo da el ángulo. La muela es solo para una que esté muy estropeada."]],
		"trick": "Antes de cada afeitado, unas pasadas por el asentador de cuero, siempre con el lomo por delante.", "bad": "Una mella diminuta corta la piel: revísala con lupa.",
	},
	# ───────────── Hacha, césped y fresa ─────────────
	{
		"id": "o_hacha", "group": "otros", "name": "Hacha · 14° por lado",
		"tool": { "kind": "hacha", "steel_id": "1095", "length_mm": 90.0, "flat_um": 40.0 },
		"machine": T8, "wheel": "sg250", "hand": { "force_n": 30.0, "passes": 40 }, "fast": true, "leather": 16,
		"why": "28° en total: muerde la madera y no se mella.",
		"pages": [["Sigue la curva", "El filo del hacha es redondo: balancéala para que toda la curva toque la piedra. Pesa: que la aguante el apoyo, no tus brazos."]],
		"trick": "Guárdala con funda y una gota de aceite.", "bad": "En la esmeriladora rápida se destempla enseguida.",
	},
	{
		"id": "o_cesped", "group": "otros", "name": "Cuchilla de cortacésped · 30° un solo lado",
		"tool": { "kind": "cortacesped", "bevel_deg": 30.0, "length_mm": 70.0, "flat_um": 150.0 },
		"machine": "einhell_tc_bg_150", "wheel": "", "hand": { "force_n": 12.0, "passes": 30, "rest_s": 4.0, "sweep_mm_s": 50.0, "mode": "periferia" }, "fast": true, "leather": 0,
		"why": "30° por arriba y nada por abajo: es como viene de fábrica.",
		"pages": [["Lo primero, que no arranque", "Quita el cable de la bujía o la batería. Marca con rotulador qué lado mira al suelo antes de desmontarla."]],
		"trick": "Quita lo mismo en las dos puntas y cuélgala de un clavo: si se inclina, está desequilibrada.", "bad": "Una cuchilla desequilibrada hace vibrar la máquina y rompe el eje.",
	},
	{
		"id": "o_fresa", "group": "otros", "name": "Fresa de 4 dientes · Ø10",
		"tool": { "kind": "fresa", "diameter_mm": 10.0, "teeth": 4, "steel_id": "m2" },
		"machine": "mrcm_mr_x3", "wheel": "", "hand": { "force_n": 8.0, "hold_s": 2.0, "passes": 8 }, "fast": false, "leather": 0,
		"why": "Los dientes de la punta se afilan con dos cuestas: 7° pegada al filo y otra mayor detrás.",
		"pages": [["Diente a diente", "Cada diente va a su sitio en el divisor. Los cuatro iguales: si uno queda más largo, corta solo ese y se rompe."]],
		"trick": "Repasa solo la punta: los costados no se tocan en esta máquina.", "bad": "Si la fresa está mellada por el lado, ya no sirve para acabados.",
	},
]


static func by_id(id: String) -> Dictionary:
	for r: Dictionary in RECIPES:
		if str(r["id"]) == id:
			return r
	return {}


static func in_group(group: String) -> Array:
	return RECIPES.filter(func(r: Dictionary) -> bool: return str(r["group"]) == group)
