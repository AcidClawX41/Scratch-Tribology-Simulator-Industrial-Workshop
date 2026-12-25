## Modo asedio · las tablas del juego: garras por niveles, materiales de las barricadas, animales y sus ataques, armas,
## mejoras y premios.
##
## Qué es física y qué es juego: la profundidad de cada zarpazo sale de core/lab/physics.gd (siege_barricade.gd la calcula
## al empezar) con las garras del catálogo (Catalog.CLAWS) y sus materiales (Catalog.INLAYS). Todo lo demás de este
## archivo —vida, velocidad, daño al jugador, precios, puntos, grosores de los tablones— es «juego»: números elegidos
## para que la partida empiece fácil y suba despacio; no son medidas de nada.
extends RefCounted

## Los niveles de garra, del nativo al más duro. inlay: su id en Catalog.INLAYS («none» = la queratina de la especie).
## dmg: lo que multiplica el daño al jugador (juego). from: la ronda en la que empiezan a verse.
const TIERS := [
	{ "id": "queratina", "inlay": "none", "name": "Queratina", "dmg": 1.0, "from": 1, "col": "#B9A384" },
	{ "id": "titanio", "inlay": "titanio", "name": "Titanio", "dmg": 1.12, "from": 5, "col": "#B8BFC7" },
	{ "id": "acero", "inlay": "acero", "name": "Acero", "dmg": 1.25, "from": 8, "col": "#C7CDD6" },
	{ "id": "hematites", "inlay": "hematites", "name": "Hematites", "dmg": 1.4, "from": 12, "col": "#8A6A70" },
	{ "id": "tungsteno", "inlay": "tungsteno", "name": "Carburo de tungsteno", "dmg": 1.6, "from": 16, "col": "#9AA4B0" },
	{ "id": "moissanita", "inlay": "moissanita", "name": "Moissanita", "dmg": 1.8, "from": 21, "col": "#BFF0C8" },
	{ "id": "diamante", "inlay": "diamante", "name": "Diamante", "dmg": 2.0, "from": 26, "col": "#E6F4FF" },
]
## Rondas que tarda un nivel nuevo en pasar de raro a normal.
const TIER_BLEND := 4.0

## Materiales de las barricadas, del que se empieza al más exótico. target: el material de Catalog.TARGETS con el que se
## calcula la garra; mm: el grosor del tablón o la placa (juego); price: lo que cuesta pasar a él; brittle: se rompe a
## trozos con los golpes de punta.
const BOARDS := [
	{ "id": "pino", "name": "Pino", "target": "madera", "mm": 38.0, "price": 0, "kind": "madera",
		"note": "Blando: cualquier garra lo ara." },
	{ "id": "roble", "name": "Roble", "target": "puertamadera", "mm": 30.0, "price": 750, "kind": "madera",
		"note": "El doble de duro que el pino." },
	{ "id": "aluminio", "name": "Aluminio", "target": "puertametal", "mm": 12.0, "price": 1500, "kind": "metal",
		"note": "La queratina no lo marca; el acero sí." },
	{ "id": "inox", "name": "Acero inoxidable", "target": "acero", "mm": 9.0, "price": 3000, "kind": "metal",
		"note": "Aguanta el titanio y casi todo el acero." },
	{ "id": "cuarzo", "name": "Cuarzo", "target": "cuarzo", "mm": 25.0, "price": 5000, "kind": "piedra", "brittle": true,
		"note": "No se raya, pero un golpe de punta lo astilla." },
	{ "id": "zafiro", "name": "Zafiro", "target": "zafiro", "mm": 18.0, "price": 8500, "kind": "piedra", "brittle": true,
		"note": "Solo le puede la moissanita y el diamante." },
	{ "id": "diamante", "name": "Diamante", "target": "diamante", "mm": 8.0, "price": 15000, "kind": "piedra", "brittle": true,
		"note": "Ni el diamante lo ara. Los anclajes son otra cosa." },
]
const BOARDS_PER_WINDOW := 6

## Los ataques: how: «aranazo» (arrastra la garra) o «puncion» (la clava), que es lo que se le pide a la física; «golpe» no
## usa la garra (pico, cabezazo, empujón). wind, hit, back: aviso, golpe y vuelta (s). dmg: al jugador. w: con qué
## frecuencia lo elige. claws, spread, len: las marcas que deja (cuántas, separación y largo, m; dibujo).
## anim: el movimiento (app/siege/enemies/siege_moves.gd). far: distancia desde la que se lanza (m).
const ATTACKS := {
	"talon": { "name": "Talones por delante", "how": "aranazo", "wind": 0.5, "hit": 0.16, "back": 0.45, "k": 1.0, "w": 3.0,
		"claws": 3, "spread": 0.035, "len": 0.3, "anim": "talon", "far": 1.6 },
	"picado": { "name": "Picado", "how": "puncion", "wind": 0.75, "hit": 0.2, "back": 0.8, "k": 1.5, "w": 1.4,
		"claws": 4, "spread": 0.05, "len": 0.06, "anim": "picado", "far": 5.0 },
	"agarre": { "name": "Agarre", "how": "puncion", "wind": 0.55, "hit": 0.18, "back": 0.6, "k": 1.2, "w": 1.6,
		"claws": 4, "spread": 0.06, "len": 0.05, "anim": "agarre", "far": 1.7 },
	"pico": { "name": "Picotazo", "how": "golpe", "wind": 0.35, "hit": 0.12, "back": 0.35, "k": 0.7, "w": 1.6,
		"claws": 1, "spread": 0.0, "len": 0.03, "anim": "pico", "far": 1.4 },
	"hoz": { "name": "Garra en hoz", "how": "puncion", "wind": 0.5, "hit": 0.18, "back": 0.6, "k": 1.35, "w": 1.6,
		"claws": 1, "spread": 0.0, "len": 0.09, "anim": "hoz", "far": 2.0 },
	"rasgar": { "name": "Desgarro con la hoz", "how": "aranazo", "wind": 0.4, "hit": 0.2, "back": 0.45, "k": 1.0, "w": 2.2,
		"claws": 2, "spread": 0.05, "len": 0.42, "anim": "rasgar", "far": 1.9 },
	"salto": { "name": "Salto y sujeción", "how": "puncion", "wind": 0.6, "hit": 0.34, "back": 0.8, "k": 1.7, "w": 1.0,
		"claws": 2, "spread": 0.18, "len": 0.09, "anim": "salto", "far": 4.6 },
	"mordisco": { "name": "Mordisco", "how": "golpe", "wind": 0.4, "hit": 0.12, "back": 0.4, "k": 0.85, "w": 1.4,
		"claws": 4, "spread": 0.05, "len": 0.03, "anim": "mordisco", "far": 1.7 },
	"daga": { "name": "Patada con la daga", "how": "puncion", "wind": 0.55, "hit": 0.14, "back": 0.6, "k": 1.4, "w": 2.0,
		"claws": 1, "spread": 0.0, "len": 0.1, "anim": "daga", "far": 2.1 },
	"patada": { "name": "Patada de arriba abajo", "how": "aranazo", "wind": 0.5, "hit": 0.18, "back": 0.5, "k": 1.1, "w": 2.0,
		"claws": 3, "spread": 0.07, "len": 0.5, "anim": "patada", "far": 2.0 },
	"zarpazo": { "name": "Zarpazo", "how": "aranazo", "wind": 0.45, "hit": 0.16, "back": 0.45, "k": 1.0, "w": 3.0,
		"claws": 4, "spread": 0.045, "len": 0.5, "anim": "zarpazo", "far": 2.1 },
	"doble": { "name": "Doble zarpazo", "how": "aranazo", "wind": 0.6, "hit": 0.32, "back": 0.6, "k": 1.5, "w": 1.4,
		"claws": 8, "spread": 0.045, "len": 0.42, "anim": "doble", "far": 2.2 },
	"embestida": { "name": "Embestida", "how": "golpe", "wind": 0.8, "hit": 0.24, "back": 0.9, "k": 1.6, "w": 1.2,
		"claws": 5, "spread": 0.06, "len": 0.2, "anim": "embestida", "far": 3.6 },
}

## Los animales. id: el de Catalog.CLAWS y de app/lab/animals (sus garras, sin tocar). air: vuela. from: ronda en la que
## aparece. w: peso en el sorteo. hp, speed (m/s), dmg: juego. grow: el tamaño frente al animal real (juego: los pequeños
## han crecido, para que se les pueda dar). El tamaño real es el de MovingCar.BODIES. gap: tablones caídos que necesita
## para colarse. r: su radio (m). climb: sube a las ventanas de la planta alta. El daño del pico y los colmillos va con el
## nivel de garra, igual que ellas.
const SPECIES := {
	"lechuza": { "name": "Lechuza", "air": true, "from": 1, "w": 3.0, "hp": 40.0, "gap": 2, "r": 0.30, "speed": 2.7, "dmg": 7.0, "grow": 2.1,
		"attacks": ["talon", "pico"], "voice": "lechuza", "wing_hz": 3.2 },
	"halcon": { "name": "Halcón", "air": true, "from": 1, "w": 3.0, "hp": 50.0, "gap": 2, "r": 0.30, "speed": 3.3, "dmg": 9.0, "grow": 1.8,
		"attacks": ["talon", "picado", "pico"], "voice": "halcon", "wing_hz": 4.2 },
	"buho": { "name": "Búho", "air": true, "from": 2, "w": 2.4, "hp": 70.0, "gap": 3, "r": 0.35, "speed": 2.8, "dmg": 11.0, "grow": 1.6,
		"attacks": ["talon", "agarre", "pico"], "voice": "buho", "wing_hz": 2.8 },
	"buitre": { "name": "Buitre", "air": true, "from": 3, "w": 2.0, "hp": 110.0, "gap": 4, "r": 0.45, "speed": 2.4, "dmg": 12.0, "grow": 1.15,
		"attacks": ["pico", "talon"], "voice": "buitre", "wing_hz": 2.2 },
	"aguila": { "name": "Águila", "air": true, "from": 4, "w": 2.2, "hp": 105.0, "gap": 4, "r": 0.45, "speed": 3.6, "dmg": 16.0, "grow": 1.25,
		"attacks": ["talon", "picado", "agarre"], "voice": "aguila", "wing_hz": 2.5 },
	"arpia": { "name": "Águila arpía", "air": true, "from": 6, "w": 1.6, "hp": 150.0, "gap": 4, "r": 0.50, "speed": 3.4, "dmg": 20.0, "grow": 1.2,
		"attacks": ["agarre", "talon", "picado"], "voice": "aguila", "wing_hz": 2.5 },
	"velociraptor": { "name": "Velocirraptor", "air": false, "from": 7, "w": 2.6, "hp": 165.0, "gap": 4, "r": 0.45, "speed": 4.4, "dmg": 20.0, "grow": 1.45,
		"attacks": ["rasgar", "hoz", "salto", "mordisco"], "climb": true, "voice": "velociraptor" },
	"casuario": { "name": "Casuario", "air": false, "from": 9, "w": 2.0, "hp": 230.0, "gap": 5, "r": 0.50, "speed": 4.2, "dmg": 25.0, "grow": 1.0,
		"attacks": ["patada", "daga", "pico"], "voice": "casuario" },
	"tigre": { "name": "Tigre", "air": false, "from": 11, "w": 1.8, "hp": 330.0, "gap": 5, "r": 0.60, "speed": 4.8, "dmg": 30.0, "grow": 1.0,
		"attacks": ["zarpazo", "doble", "salto", "mordisco"], "climb": true, "voice": "tigre" },
	"oso": { "name": "Oso", "air": false, "from": 13, "w": 1.3, "hp": 620.0, "gap": 6, "r": 0.75, "speed": 3.2, "dmg": 36.0, "grow": 1.0,
		"attacks": ["zarpazo", "embestida", "doble", "mordisco"], "voice": "oso" },
	"velociraptor_pelicula": { "name": "Velocirraptor de película", "air": false, "from": 17, "w": 1.4, "hp": 420.0, "gap": 5, "r": 0.60, "speed": 5.2,
		"dmg": 34.0, "grow": 1.0, "attacks": ["rasgar", "hoz", "salto", "mordisco"], "climb": true, "voice": "velociraptor" },
}

## Armas. dmg por bala (o perdigón), rpm, mag (cargador), reserve, reload (s; uno a uno si shells), spread (grados desde la
## cadera), ads (apuntando), kick (grados), fov (al apuntar), price y ammo (en la pared). Juego.
const WEAPONS := {
	"colt": { "name": "Pistola .45", "note": "Tipo 1911. Con ella empiezas.", "dmg": 34.0, "crit": 2.0, "rpm": 340.0, "mag": 8,
		"reserve": 64, "reload": 1.7, "spread": 1.1, "ads": 0.25, "kick": 1.5, "fov": 58.0, "price": 500, "ammo": 250, "pierce": 1 },
	"revolver": { "name": "Revólver .38", "note": "Seis tiros, y cada uno cuenta.", "dmg": 88.0, "crit": 2.2, "rpm": 170.0, "mag": 6,
		"reserve": 48, "reload": 2.6, "spread": 0.9, "ads": 0.15, "kick": 3.6, "fov": 56.0, "price": 900, "ammo": 450, "pierce": 1 },
	"recortada": { "name": "Recortada", "note": "Dos cañones. De cerca, y punto.", "dmg": 34.0, "crit": 1.3, "rpm": 260.0, "mag": 2,
		"reserve": 40, "reload": 2.3, "spread": 5.5, "ads": 4.5, "kick": 6.5, "fov": 62.0, "price": 1200, "ammo": 600, "pellets": 9,
		"range": 9.0, "pierce": 1 },
	"cerrojo": { "name": "Rifle de cerrojo", "note": "7,62 mm. Atraviesa a varios en fila.", "dmg": 210.0, "crit": 2.6, "rpm": 52.0,
		"mag": 5, "reserve": 50, "reload": 2.8, "spread": 1.8, "ads": 0.03, "kick": 4.6, "fov": 32.0, "price": 750, "ammo": 375,
		"pierce": 3 },
	"subfusil": { "name": "Subfusil", "note": "9 mm. Cadencia y movilidad.", "dmg": 30.0, "crit": 1.7, "rpm": 540.0, "mag": 32,
		"reserve": 192, "reload": 2.2, "spread": 2.1, "ads": 0.9, "kick": 0.85, "fov": 58.0, "price": 1500, "ammo": 750, "auto": true,
		"pierce": 1 },
	"bombeo": { "name": "Escopeta de corredera", "note": "Seis cartuchos; se cargan de uno en uno.", "dmg": 32.0, "crit": 1.3,
		"rpm": 72.0, "mag": 6, "reserve": 48, "reload": 0.55, "shells": true, "spread": 3.6, "ads": 2.6, "kick": 5.2, "fov": 60.0,
		"price": 2000, "ammo": 1000, "pellets": 9, "range": 14.0, "pierce": 2 },
	"asalto": { "name": "Fusil de asalto", "note": "7,62 corto. Automático y serio.", "dmg": 62.0, "crit": 1.9, "rpm": 600.0, "mag": 30,
		"reserve": 210, "reload": 2.5, "spread": 1.9, "ads": 0.45, "kick": 1.35, "fov": 50.0, "price": 3500, "ammo": 1500, "auto": true,
		"pierce": 2 },
}
const START_WEAPON := "colt"
const KNIFE := { "dmg": 120.0, "reach": 2.1, "rpm": 75.0 }
const GRENADE := { "dmg": 320.0, "radius": 5.0, "fuse": 2.2, "max": 4, "per_round": 2 }
const WEAPON_SLOTS := 2
## Banco del armero: el arma en la mano hace el doble de daño y lleva más cargador (una vez por arma).
const FORGE := { "price": 5000, "dmg": 2.0, "mag": 1.5 }

## Mejoras del soldado (una vez cada una).
const PERKS := {
	"placas": { "name": "Placas antibalas", "note": "Aguantas el doble.", "price": 2500 },
	"manos": { "name": "Manos de tornero", "note": "Recargas en la mitad de tiempo.", "price": 2500 },
	"botas": { "name": "Botas de seguridad", "note": "Corres más y te cansas menos.", "price": 2000 },
	"cafe": { "name": "Café de máquina", "note": "Refuerzas las ventanas el doble de rápido.", "price": 1500 },
}

## Premios que sueltan a veces. s: duración (0 = al momento).
const DROPS := {
	"municion": { "name": "Munición al máximo", "s": 0.0, "col": "#58E0B5" },
	"dobles": { "name": "Puntos dobles", "s": 30.0, "col": "#F2C14E" },
	"letal": { "name": "Golpe letal", "s": 25.0, "col": "#FF6B6B" },
	"carpintero": { "name": "Carpintero", "s": 0.0, "col": "#C79A5E" },
	"silbato": { "name": "Silbato de cetrería", "s": 0.0, "col": "#9FD0FF" },
}

## Economía.
const START_POINTS := 500
const PTS_HIT := 10
const PTS_KILL := 60
const PTS_CRIT := 100
const PTS_KNIFE := 130
const PTS_BOARD := 10
const BOARD_PTS_ROUND := 80  # tope por ronda de puntos por tapiar: tapiar no puede ser un negocio
const DROP_CHANCE := 0.035
const DROPS_PER_ROUND := 3

## El soldado.
const HEALTH := 100.0
const HEAL_WAIT_S := 4.5
const HEAL_PER_S := 28.0
const REPAIR_S := 0.75

## Rondas.
const BREAK_S := 9.0
const FIRST_BREAK_S := 6.0
const HUNT_EVERY := 6  # cada tantas rondas, una bandada: solo rapaces, muchas y rápidas; al acabarla, munición


static func tier(i: int) -> Dictionary:
	return TIERS[clampi(i, 0, TIERS.size() - 1)]


static func board(i: int) -> Dictionary:
	return BOARDS[clampi(i, 0, BOARDS.size() - 1)]
