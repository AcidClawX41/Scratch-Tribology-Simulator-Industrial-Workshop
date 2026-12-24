## Taller · programas de ejemplo para el control Fagor 8055 T y, con dialect = "fanucT", para un Fanuc T.
##
## Las piezas A y B de CONTRATOS.md, programadas y comentadas como en un ejercicio de FP de Diseño en Fabricación
## Mecánica, y un programa con tres errores didácticos para que el alumno los busque. Fase 2: las mismas piezas con el
## acabado compensado con G42 (pieza_a_g42 y pieza_b_g42, esta con (RPT)) y la pieza C, un tornillo M20×2,5 con una
## subrutina de acabado y el ciclo de roscado G86 (docs/taller/fagor-fase2.md).
## La pieza D es de interior (G83, G68 por dentro, G41 y G86 con I negativa); fanuc_a y fanuc_d son las piezas A y D en Fanuc.
## - Cero pieza en la cara acabada (Z0), la pieza en Z negativas y X en diámetro (G151).
## - En el acabado se programa el centro de cada tolerancia ISO 286 (tabla IT de CONTRATOS.md).
## - Las condiciones de corte (Vc, f, pasada) son valores didácticos de ejemplo, no datos de catálogo: el modelo de
##   corte del taller decide si son razonables (docs/taller/fuentes-u4.md).
## Uso: interpret_program(EXAMPLE_PROGRAMS[id]["text"], options(id)) con gcode.gd: options() da las tablas de
## herramientas y correctores de la torreta del programa (radio de la punta y código de forma de cada plaquita), sin
## las que G41/G42 no desplazan nada (el control toma R0).
extends RefCounted

const Gcode = preload("res://core/taller/gcode.gd")

const EXAMPLE_PROGRAMS := {
	"pieza_a": {
		"title": "Pieza A · Eje escalonado",
		"description": "Refrentado con G82, desbaste de los tres diámetros con G81 y acabado del perfil con G01.",
		"material": "C45E",
		"stock": { "diameter": 50.0, "length": 85.0, "in_chuck": 25.0 },
		"tools": ["T1", "T3"],
		# torreta con la que se ha probado en el torno simulado (ids de core/taller/lathe_tools.gd)
		"turret": { "1": "PCLNR2525M12/CNMG120408-PM", "3": "PVJNR2525M16HP/VNMG160404-PF" },
		"text": """; ==============================================================
; PIEZA A · EJE ESCALONADO · control Fagor 8055 T
; Material C45E · bruto Ø50 x 85 · 25 mm dentro del plato
; Cero pieza en la cara acabada (Z0): la pieza queda en Z negativas.
; X en diámetro (G151). En el acabado se programa el centro de
; cada tolerancia (ISO 286):
;   Ø30 h9 (0/-0,052)  -> X29.974
;   Ø40 h9 (0/-0,062)  -> X39.969
;   Ø46 ±0,1           -> X46
; T1: desbaste exterior · T3: acabado exterior
; ==============================================================
N10 G90 G71 G95 G151          ; absolutas, mm, avance por vuelta, X en diámetro
N20 G92 S2500                 ; tope de giro para la velocidad de corte constante
N30 T1 D1                     ; herramienta de desbaste
N40 G96 S180 M3 M8            ; Vc 180 m/min, giro a derechas y refrigerante
N50 G00 X52 Z2 F0.25          ; punto de llamada; F0.25 mm/rev para desbastar
; --- Refrentado de la cara hasta Z0, en pasadas de 1 mm ---
N60 G82 X52 Z0 Q0 R0 C1 D1
; --- Desbaste de los tres diámetros: creces de 0,3 en X y 0,1 en Z ---
N70 G81 X46 Z0 Q46 R-55 C2 D1 L0.3 M0.1       ; Ø46 hasta Z-55
N80 G00 X47                                    ; nuevo punto de llamada
N90 G81 X40 Z0 Q40 R-40 C2 D1 L0.3 M0.1       ; Ø40 hasta Z-40
N100 G00 X41
N110 G81 X30 Z0 Q30 R-20 C2 D1 L0.3 M0.1      ; Ø30 hasta Z-20
N120 G00 X100 Z100            ; punto de cambio de herramienta
; --- Acabado del perfil ---
N130 T3 D3                    ; herramienta de acabado
N140 G96 S220                 ; Vc 220 m/min
N150 G00 X27.974 Z2           ; frente al inicio del chaflán
N160 G01 Z0 F0.1              ; hasta la cara, a 0,1 mm/rev
N170 X29.974 Z-1              ; chaflán 1x45°
N180 Z-20                     ; Ø30 h9
N190 X39.969                  ; hombro
N200 Z-40                     ; Ø40 h9 (Ra 1,6)
N210 X46                      ; hombro
N220 Z-55                     ; Ø46 ±0,1
N230 X52                      ; salida por encima del bruto
N240 G00 X100 Z100 M9         ; retirada y refrigerante cerrado
N250 M30                      ; fin de programa
""",
	},
	"pieza_b": {
		"title": "Pieza B · Bulón",
		"description": "Refrentado con G01 y perfil completo con G68: desbaste, pasada final de desbaste y acabado.",
		"material": "EN AW-6082 T6",
		"stock": { "diameter": 40.0, "length": 70.0, "in_chuck": 20.0 },
		"tools": ["T2"],
		# DNMG 15 04 08-PM: admite pasadas de hasta 6 mm para el desbaste de G68 (C2) y con rε 0,8 y H0.1 deja Ra ≈ 0,4 µm
		"turret": { "2": "PDJNR2525M15/DNMG150408-PM" },
		"text": """; ==============================================================
; PIEZA B · BULÓN · control Fagor 8055 T
; Material EN AW-6082 T6 · bruto Ø40 x 70 · 20 mm dentro del plato
; Cero pieza en la cara acabada (Z0). X en diámetro (G151).
; Centro de cada tolerancia (ISO 286):
;   Ø24 h8 (0/-0,033)  -> X23.9835
;   Ø36 js9 (±0,031)   -> X36
; Una sola herramienta para aluminio (T2): el ciclo G68 desbasta,
; da la pasada final de desbaste (F) y la de acabado (H).
; Sin D, cada pasada se retira siguiendo el perfil: el acabado
; encuentra unas creces más uniformes.
; ==============================================================
N10 G90 G71 G95 G151          ; absolutas, mm, avance por vuelta, X en diámetro
N20 G92 S3000                 ; tope de giro para G96
N30 T2 D2                     ; herramienta de desbaste y acabado para aluminio
N40 G96 S300 M3 M8            ; Vc 300 m/min, giro a derechas y refrigerante
N50 G00 X44 Z0                ; a la altura de la cara
N60 G01 X-0.8 F0.15           ; refrentado pasando el eje hasta X-2·rε (rε 0,4): sin pezón en el centro
N70 G00 Z2                    ; separarse de la cara
N80 X44 F0.25                 ; punto de llamada; F0.25 mm/rev para desbastar
; --- Desbaste, pasada final y acabado del perfil N200-N260 ---
; X Z: inicio del perfil · C: paso · L M: creces en X y en Z
; F: avance de la pasada final · H: avance de acabado · S E: etiquetas
N90 G68 X22.9835 Z0 C2 L0.3 M0.1 F0.2 H0.1 S200 E260
N100 G00 X100 Z100 M9         ; retirada y refrigerante cerrado
N110 M30                      ; fin de programa
; ---------- Perfil de acabado (etiquetas S200 y E260) ----------
N200 G01 X23.9835 Z-0.5       ; chaflán 0,5x45°
N210 Z-13                     ; Ø24 h8 (Ra 1,6)
N220 G02 X27.9835 Z-15 R2     ; radio cóncavo R2 en el hombro
N230 G01 X36                  ; cara del hombro
N240 Z-35                     ; Ø36 js9
N250 X38 Z-45                 ; cono de Ø36 a Ø38
N260 X42                      ; salida por encima del bruto
""",
	},
	"pieza_a_g42": {
		"title": "Pieza A · con G42",
		"description": "La pieza A con el acabado compensado (G42): chaflán, hombros y diámetros a cota con la punta redonda.",
		"material": "C45E",
		"stock": { "diameter": 50.0, "length": 85.0, "in_chuck": 25.0 },
		"tools": ["T1", "T3"],
		"turret": { "1": "PCLNR2525M12/CNMG120408-PM", "3": "PVJNR2525M16HP/VNMG160404-PF" },
		"text": """; ==============================================================
; PIEZA A CON G42 · EJE ESCALONADO · control Fagor 8055 T
; Material C45E · bruto Ø50 x 85 · 25 mm dentro del plato
; Igual que la pieza A, pero el acabado lleva la compensación
; del radio de la punta (G42, manual p. 133-140): el CNC toma
; el radio R0,4 y el código de forma F3 del corrector D3 y
; desplaza la trayectoria para que la punta redonda deje el
; chaflán y los hombros a cota. Sin G42, el chaflán 1x45° sale
; de 0,77 mm. La cara se refrenta pasando el eje hasta X-2·rε
; (Q-1.6 con rε 0,8): la punta redonda no deja pezón.
; ==============================================================
N10 G90 G71 G95 G151          ; absolutas, mm, avance por vuelta, X en diámetro
N20 G92 S2500                 ; tope de giro para la velocidad de corte constante
N30 T1 D1                     ; herramienta de desbaste
N40 G96 S180 M3 M8            ; Vc 180 m/min, giro a derechas y refrigerante
N50 G00 X52 Z2 F0.25          ; punto de llamada; F0.25 mm/rev para desbastar
; --- Refrentado de la cara hasta Z0, en pasadas de 1 mm ---
N60 G82 X52 Z0 Q-1.6 R0 C1 D1  ; pasando el eje hasta X-2·rε: sin pezón
; --- Desbaste de los tres diámetros: creces de 0,3 en X y 0,1 en Z ---
N70 G81 X46 Z0 Q46 R-55 C2 D1 L0.3 M0.1       ; Ø46 hasta Z-55
N80 G00 X47                                    ; nuevo punto de llamada
N90 G81 X40 Z0 Q40 R-40 C2 D1 L0.3 M0.1       ; Ø40 hasta Z-40
N100 G00 X41
N110 G81 X30 Z0 Q30 R-20 C2 D1 L0.3 M0.1      ; Ø30 hasta Z-20
N120 G00 X100 Z100            ; punto de cambio de herramienta
; --- Acabado del perfil con G42 ---
N130 T3 D3                    ; herramienta de acabado; D3: R0,4 F3
N140 G96 S220                 ; Vc 220 m/min
N150 G00 X20 Z2               ; frente a la cara, por debajo del chaflán
N160 G42 G01 Z0 F0.1          ; activa G42 en la entrada hasta la cara
N170 X27.974                  ; por la cara hasta el chaflán
N180 X29.974 Z-1              ; chaflán 1x45°
N190 Z-20                     ; Ø30 h9
N200 X39.969                  ; hombro
N210 Z-40                     ; Ø40 h9 (Ra 1,6)
N220 X46                      ; hombro
N230 Z-55                     ; Ø46 ±0,1
N240 X52                      ; salida por encima del bruto
N250 G40 G00 X100 Z100 M9     ; anula G42 al retirarse y cierra el refrigerante
N260 M30                      ; fin de programa
""",
	},
	"pieza_b_g42": {
		"title": "Pieza B · con G42 y RPT",
		"description": "G68 desbasta sin H y el acabado repite el perfil con (RPT) y G42: chaflán, R2 y cono a cota.",
		"material": "EN AW-6082 T6",
		"stock": { "diameter": 40.0, "length": 70.0, "in_chuck": 20.0 },
		"tools": ["T2"],
		"turret": { "2": "PDJNR2525M15/DNMG150408-PM" },
		"text": """; ==============================================================
; PIEZA B CON G42 · BULÓN · control Fagor 8055 T
; Material EN AW-6082 T6 · bruto Ø40 x 70 · 20 mm dentro del plato
; El ciclo G68 desbasta y da la pasada final de desbaste (F),
; pero sin H. El acabado va aparte, con G42 (R0,8 y F3 del
; corrector D2), repitiendo los bloques del perfil con
; (RPT N200, N260) (manual, p. 289): RPT no anula la
; compensación. Así el chaflán, el R2 y el cono salen a cota.
; ==============================================================
N10 G90 G71 G95 G151          ; absolutas, mm, avance por vuelta, X en diámetro
N20 G92 S3000                 ; tope de giro para G96
N30 T2 D2                     ; herramienta de desbaste y acabado para aluminio
N40 G96 S300 M3 M8            ; Vc 300 m/min, giro a derechas y refrigerante
N50 G00 X44 Z0                ; a la altura de la cara
N60 G01 X-1.6 F0.15           ; refrentado pasando el eje hasta X-2·rε (rε 0,8): sin pezón
N70 G00 Z2                    ; separarse de la cara
N80 X44 F0.25                 ; punto de llamada; F0.25 mm/rev para desbastar
; --- Desbaste y pasada final de desbaste del perfil N200-N260 ---
N90 G68 X22.9835 Z0 C2 L0.3 M0.1 F0.2 S200 E260
; --- Acabado: el mismo perfil, repetido con G42 ---
N100 G00 X18 Z2               ; frente a la cara, por debajo del chaflán
N110 G42 G01 Z0 F0.1          ; activa G42 en la entrada hasta la cara
N120 X22.9835                 ; por la cara hasta el inicio del chaflán
N130 (RPT N200, N260)         ; perfil de acabado, compensado
N140 G40 G00 X100 Z100 M9     ; anula G42 al retirarse y cierra el refrigerante
N150 M30                      ; fin de programa
; ---------- Perfil (etiquetas S200 y E260) ----------
N200 G01 X23.9835 Z-0.5       ; chaflán 0,5x45°
N210 Z-13                     ; Ø24 h8 (Ra 1,6)
N220 G02 X27.9835 Z-15 R2     ; radio cóncavo R2 en el hombro
N230 G01 X36                  ; cara del hombro
N240 Z-35                     ; Ø36 js9
N250 X38 Z-45                 ; cono de Ø36 a Ø38
N260 X42                      ; salida por encima del bruto
""",
	},
	"pieza_c": {
		"title": "Pieza C · Tornillo M20×2,5",
		"description": "Desbaste con G81, acabado con G42 en una subrutina (CALL) y rosca M20×2,5 con el ciclo G86.",
		"material": "C45E",
		"stock": { "diameter": 30.0, "length": 75.0, "in_chuck": 25.0 },
		"tools": ["T1", "T3", "T5"],
		"turret": { "1": "PCLNR2525M12/CNMG120408-PM", "3": "PVJNR2525M16HP/VNMG160404-PF",
			"5": "266RFG-2525-16/266RG-16MM01A250M" },
		"text": """; ==============================================================
; PIEZA C · TORNILLO M20x2,5 · control Fagor 8055 T
; Material C45E · bruto Ø30 x 75 · 25 mm dentro del plato
; Cero pieza en la cara acabada (Z0). X en diámetro (G151).
; Rosca métrica ISO M20x2,5-6g (ISO 68-1 e ISO 965-1):
;   Ø exterior 19,623-19,958  -> se tornea a X19.79
;   Ø medio 18,164-18,334 · paso 2,5
;   H = 0,866·P = 2,165 · h3 = 0,6134·P = 1,534 (del Ø20)
;   desde X19.79, I1.49 deja el Ø medio en el centro de 6g
; T1: desbaste · T3: acabado con G42 · T5: roscar 60° (F62)
; El acabado es la subrutina 10 (CALL, manual p. 291-292) y la
; rosca, el ciclo G86 (p. 187): 14 pasadas de B·raíz(n) con
; penetración por el flanco (A30) y salida de rosca J de 1 paso.
; ==============================================================
N10 G90 G71 G95 G151          ; absolutas, mm, avance por vuelta, X en diámetro
N20 G92 S2500                 ; tope de giro para G96
N30 T1 D1                     ; herramienta de desbaste
N40 G96 S180 M3 M8            ; Vc 180 m/min, giro a derechas y refrigerante
N50 G00 X32 Z2 F0.25          ; punto de llamada; F0.25 mm/rev para desbastar
; --- Refrentado de la cara hasta Z0, pasando el eje hasta X-2·rε ---
N60 G82 X32 Z0 Q-1.6 R0 C1 D1
; --- Desbaste: creces de 0,3 en X y 0,1 en Z ---
N70 G81 X26 Z0 Q26 R-45 C2 D1 L0.3 M0.1       ; Ø26 hasta Z-45
N80 G00 X27                                    ; nuevo punto de llamada
N90 G81 X20 Z0 Q20 R-32 C2 D1 L0.3 M0.1       ; Ø20 hasta Z-32
N100 G00 X100 Z100            ; punto de cambio de herramienta
; --- Acabado del perfil: subrutina 10, con G42 ---
N110 T3 D3                    ; herramienta de acabado; D3: R0,4 F3
N120 G96 S220                 ; Vc 220 m/min
N130 (CALL 10)
N140 G00 X100 Z100
; --- Rosca M20x2,5 con G86 ---
N150 T5 D5                    ; herramienta de roscar; D5: R0,361 F62
N160 G97 S1000                ; rpm fijas: 2,5 x 1000 = 2500 mm/min
N170 G00 X24 Z10              ; cerca del punto de aproximación
; X Z: inicio (2 pasos por delante de la cara) · Q R: final · I: profundidad
; B E: pasadas B·raíz(n), incremento mínimo E · D: distancia de seguridad
; L: acabado · C: paso · J: salida de rosca · A: penetración por el flanco
N180 G86 X19.79 Z5 Q19.79 R-24 I1.49 B0.4 E0.05 D1 L0.05 C2.5 J2.5 A30
N190 G00 X100 Z100 M9         ; retirada y refrigerante cerrado
N200 M30                      ; fin de programa
; ---------- Subrutina 10: perfil de acabado con G42 ----------
N300 (SUB 10)
N310 G00 X14 Z2               ; frente a la cara, por debajo del chaflán
N320 G42 G01 Z0 F0.1          ; activa G42 en la entrada hasta la cara
N330 X16.79                   ; por la cara hasta el chaflán
N340 X19.79 Z-1.5             ; chaflán de entrada de la rosca (por debajo del Ø de fondo)
N350 Z-32                     ; Ø exterior de la rosca
N360 X26                      ; hombro
N370 Z-45                     ; Ø26
N380 X32                      ; salida por encima del bruto
N390 G40 G00 X40 Z2           ; anula G42 al retirarse
N400 (RET)
""",
	},
	"pieza_d": {
		"title": "Pieza D · Casquillo roscado (interior)",
		"description": "Trabajo de interior: taladrado con G83, mandrinado con G68 y G41, y rosca M30×1,5 por dentro con G86.",
		"material": "C45E",
		"stock": { "diameter": 50.0, "length": 70.0, "in_chuck": 25.0 },
		"tools": ["T1", "T2", "T3", "T4", "T5", "T6"],
		"turret": { "1": "PCLNR2525M12/CNMG120408-PM", "2": "DIN345-HSS/D22", "3": "PVJNR2525M16HP/VNMG160404-PF",
			"4": "A16R-SCLCR09/CCMT09T308-PM", "5": "266RKF-16-16-R/266RL-16MM01A150M", "6": "A16R-SCLCR09/CCMT09T304-PF" },
		"text": """; ==============================================================
; PIEZA D · CASQUILLO ROSCADO · control Fagor 8055 T
; Material C45E · bruto Ø50 x 70 · 25 mm dentro del plato
; El trabajo de interior: taladrar, mandrinar y roscar por dentro.
; Centro de cada tolerancia:
;   Ø46 h9 (0/-0,062)     -> X45.969
;   Agujero Ø25 H8 (0/+0,033) -> X25.0165
;   M30x1,5-6H: agujero previo Ø28,5 (D1 de 28,376 a 28,676)
; T1 desbaste y T3 acabado por fuera · T2 broca Ø22 de HSS
; T4 y T6 barras de mandrinar de Ø16 · T5 barra de roscar
; ==============================================================
N10 G90 G71 G95 G151          ; absolutas, mm, avance por vuelta, X en diámetro
N20 G92 S2500                 ; tope de giro para G96
; --- Por fuera: cara, Ø46 y chaflán ---
N30 T1 D1
N40 G96 S180 M3 M8            ; Vc 180 m/min, giro a derechas y refrigerante
N50 G00 X52 Z2 F0.25
N60 G82 X52 Z0 Q-1.6 R0 C1 D1 ; refrentado, pasando el eje hasta X-2·rε
N70 G81 X46 Z0 Q46 R-35 C2 D1 L0.3 M0.1
N80 G00 X100 Z100
N90 T3 D3                     ; acabado; D3: R0,4 F3
N100 G96 S220
N110 G00 X36 Z2
N120 G42 G01 Z0 F0.1          ; por fuera y hacia el plato: G42
N130 X43.969
N140 X45.969 Z-1              ; chaflán 1x45°
N150 Z-35                     ; Ø46 h9
N160 X52
N170 G40 G00 X100 Z100
; --- Taladrado Ø22 con la broca de HSS, sacando la viruta ---
N180 T2 D2
N190 G97 S360                 ; rpm fijas: Vc 25 m/min (con G96, en el eje se iría al tope)
N200 G00 X0 Z10 F0.2
; X Z: comienzo · I: profundidad de la punta · B: primer paso
; D: seguridad · K: espera en el fondo (centésimas) · L R: pasos cada vez menores
N210 G83 X0 Z0 I46.6 B14 D3 K20 C1 L6 R0.8
N220 G00 Z20
N230 X100 Z100
; --- Mandrinado: desbaste con G68 por dentro del agujero ---
N240 T4 D4                    ; barra Ø16 con rε 0,8
N250 G96 S150
N260 G00 X21 Z2 F0.2          ; dentro del agujero y delante de la cara
N270 G68 X30.5 Z0 C0.8 D0.4 L0.2 M0.1 F0.15 S500 E540
N280 G00 Z20
N290 X100 Z100
; --- Acabado del agujero repitiendo el perfil, con G41 ---
N300 T6 D6                    ; barra Ø16 con rε 0,4; D6: R0,4 F5
N310 G96 S180
N320 G00 X34 Z2
N330 G41 G01 Z0 F0.08         ; por dentro y hacia el plato: G41 (al revés que por fuera)
N340 X30.5
N350 (RPT N500, N540)
N360 G40 G00 X21 Z2           ; sale por el centro del agujero
N370 Z20
N380 X100 Z100
; --- Rosca interior M30x1,5 ---
N390 T5 D5
N400 G97 S900                 ; 1,5 x 900 = 1350 mm/min
N410 G00 X26 Z8
; I NEGATIVA: la profundidad va hacia fuera, así que la rosca es interior
N420 G86 X28.5 Z4.5 Q28.5 R-19 I-0.8 B0.2 E0.05 D1 L0.03 C1.5 J1.5 A29
N430 G00 Z20
N440 X100 Z100 M9
N450 M30                      ; fin de programa (el tronzado a 35 mm, aparte)
; ---------- Perfil del agujero (etiquetas S500 y E540) ----------
N500 G01 X28.5 Z-1            ; chaflán de entrada 1x45°
N510 Z-22                     ; asiento de la rosca
N520 X25.0165                 ; escalón
N530 Z-36                     ; Ø25 H8 (Ra 1,6)
N540 X21.5                    ; se despega hacia el eje
""",
	},
	"fanuc_a": {
		"title": "Pieza A · en Fanuc",
		"description": "El mismo eje de la pieza A en lenguaje Fanuc T: refrentado G94, desbaste G71 y acabado G70 con G42.",
		"dialect": "fanucT",
		"material": "C45E",
		"stock": { "diameter": 50.0, "length": 85.0, "in_chuck": 25.0 },
		"tools": ["T1", "T3"],
		"turret": { "1": "PCLNR2525M12/CNMG120408-PM", "3": "PVJNR2525M16HP/VNMG160404-PF" },
		"text": """%
O0001 (PIEZA A - EJE ESCALONADO - FANUC T, SISTEMA A)
(MATERIAL C45E - BRUTO D50 X 85 - 25 MM EN EL PLATO)
(OJO: LAS COTAS LLEVAN PUNTO. X50 SIN PUNTO SON 0,050 MM)
(T01 DESBASTE - T03 ACABADO. T0101: HERRAMIENTA 1, CORRECTOR 1)
N10 G21 G40 G99          (MILIMETROS, SIN COMPENSAR, MM/VUELTA)
N20 G50 S2500            (TOPE DE GIRO; EN EL FAGOR ES G92 S)
N30 T0101
N40 G96 S180 M03         (VC 180 M/MIN)
N50 G00 X52. Z2. M08
(REFRENTADO EN UNA PASADA, HASTA X-2RE)
N60 G94 X-1.6 Z0. F0.2
(DESBASTE G71: PASADAS DE 2 MM EN RADIO Y RETIRADA DE 1 MM)
N70 G71 U2. R1.
(CONTORNO N100-N190; CRECES 0,4 EN DIAMETRO Y 0,1 EN Z)
N80 G71 P100 Q190 U0.4 W0.1 F0.25
(CONTORNO: LO USAN G71 Y G70)
N100 G00 G42 X20. S220   (PRIMER BLOQUE: SOLO X)
N110 G01 Z0. F0.1
N120 X27.974
N130 X29.974 Z-1.        (CHAFLAN 1X45)
N140 Z-20.               (D30 H9)
N150 X39.969
N160 Z-40.               (D40 H9, RA 1,6)
N170 X46.
N180 Z-55.               (D46)
N190 X52.
N200 G00 X100. Z100.
N210 T0303
N220 G00 X52. Z2.
N230 G70 P100 Q190       (ACABADO DEL MISMO CONTORNO)
N240 G40 G00 X100. Z100. M09 (G40 YA FUERA DE LA PIEZA)
N250 M30
%
""",
	},
	"fanuc_d": {
		"title": "Pieza D · en Fanuc (interior)",
		"description": "El casquillo roscado en Fanuc T: taladrado G74, mandrinado G71/G70 con G41 y rosca interior con G76.",
		"dialect": "fanucT",
		"material": "C45E",
		"stock": { "diameter": 50.0, "length": 70.0, "in_chuck": 25.0 },
		"tools": ["T1", "T2", "T3", "T4", "T5", "T6"],
		"turret": { "1": "PCLNR2525M12/CNMG120408-PM", "2": "DIN345-HSS/D22", "3": "PVJNR2525M16HP/VNMG160404-PF",
			"4": "A16R-SCLCR09/CCMT09T308-PM", "5": "266RKF-16-16-R/266RL-16MM01A150M", "6": "A16R-SCLCR09/CCMT09T304-PF" },
		"text": """%
O0004 (PIEZA D - CASQUILLO ROSCADO - FANUC T, SISTEMA A)
(MATERIAL C45E - BRUTO D50 X 70 - 25 MM EN EL PLATO)
(T01 Y T03 POR FUERA - T02 BROCA D22 - T04 Y T06 MANDRINAR)
(T05 ROSCAR POR DENTRO)
N10 G21 G40 G99
N20 G50 S2500
(--- POR FUERA ---)
N30 T0101
N40 G96 S180 M03
N50 G00 X52. Z2. M08
N60 G94 X-1.6 Z0. F0.2   (REFRENTADO)
N70 G90 X46.6 Z-34.9 F0.25 (CILINDRADO EN UNA PASADA)
N80 G00 X100. Z100.
N90 T0303
N100 G96 S220
N110 G00 X36. Z2.
N120 G42 G01 Z0. F0.1
N130 X43.969
N140 X45.969 Z-1.
N150 Z-35.
N160 X52.
N170 G40 G00 X100. Z100.
(--- TALADRADO: Q EN MILESIMAS, 8000 = 8 MM ---)
N180 T0202
N190 G97 S360
N200 G00 X0. Z3.
N210 G74 R1.
N220 G74 Z-46.6 Q8000 F0.2
N230 G00 Z20.
N240 X100. Z100.
(--- MANDRINADO: CRECES U NEGATIVAS POR DENTRO ---)
N250 T0404
N260 G96 S150
N270 G00 X21. Z2.
N280 G71 U0.8 R0.4
N290 G71 P300 Q360 U-0.4 W0.1 F0.2
N300 G00 G41 X34. S180   (POR DENTRO, HACIA EL PLATO: G41)
N310 G01 Z0. F0.08
N320 X30.5
N330 X28.5 Z-1.
N340 Z-22.
N350 X25.0165
N355 Z-36.               (D25 H8, RA 1,6)
N360 X21.5
N370 G00 Z20.
N380 X100. Z100.
N390 T0606
N400 G00 X21. Z2.
N410 G70 P300 Q360
N420 G40 G00 Z20.       (G40 DESPUES DE SALIR DEL CONTORNO)
N430 X100. Z100.
(--- ROSCA M30X1.5: P Y Q EN MILESIMAS ---)
N440 T0505
N450 G97 S900
N460 G00 X26.5 Z4.5
(1 PASADA DE ACABADO, SALIDA DE 1 PASO, 60 GRADOS)
N470 G76 P011060 Q50 R0.03
N480 G76 X30.1 Z-19. P800 Q200 F1.5
N490 G00 Z20.
N500 X100. Z100. M09
N510 M30
%
""",
	},
	"errores": {
		"title": "Pieza A con 3 errores",
		"description": "El acabado de la pieza A con tres errores típicos. ¿Los encuentras antes de ejecutarlo?",
		"material": "C45E",
		"stock": { "diameter": 50.0, "length": 85.0, "in_chuck": 25.0 },
		"tools": ["T3"],
		"turret": { "3": "PVJNR2525M16HP/VNMG160404-PF" },
		# lo que el alumno debe descubrir (el simulador da el error con la línea y el bloque)
		"errors": [
			{ "n": 20, "code": "unsupported",
				"why": "G50 no es el tope de giro del 8055 (allí es arista matada controlada): es G92 S2500. " +
					"Costumbre de Fanuc, donde G50 S limita las rpm." },
			{ "n": 90, "code": "arc_impossible",
				"why": "Los extremos del arco distan 1,41 mm y un radio de 0,5 mm no llega: " +
					"el redondeo de 1 mm se programa con R1." },
			{ "n": 120, "code": "g04_alone",
				"why": "La espera del 8055 es G04 K en centésimas de segundo (G04 K150 = 1,5 s); " +
					"con X, la X sería una cota." },
		],
		"text": """; ==============================================================
; PIEZA A · ACABADO · control Fagor 8055 T
; Hay tres errores en este programa. ¿Dónde?
; ==============================================================
N10 G90 G71 G95 G151          ; absolutas, mm, avance por vuelta, X en diámetro
N20 G50 S2500                 ; tope de giro
N30 T3 D3                     ; herramienta de acabado
N40 G96 S220 M3 M8            ; Vc 220 m/min
N50 G00 X27.974 Z2
N60 G01 Z0 F0.1
N70 X29.974 Z-1               ; chaflán 1x45°
N80 Z-19
N90 G02 X31.974 Z-20 R0.5     ; redondeo al pie del hombro
N100 G01 X39.969
N110 Z-40
N120 G04 X1.5                 ; espera de 1,5 s para limpiar el hombro
N130 X46
N140 Z-55
N150 X52
N160 G00 X100 Z100 M9
N170 M30
""",
	},
}


## Opciones del intérprete para un programa de ejemplo: las tablas de herramientas y de correctores de su torreta
## (gcode.gd, turret_options). {} si el programa no existe.
static func options(id: String) -> Dictionary:
	if not EXAMPLE_PROGRAMS.has(id):
		return {}
	var out := Gcode.turret_options(EXAMPLE_PROGRAMS[id]["turret"])
	out["dialect"] = dialect(id)
	return out


## Lenguaje del programa: «fagor8055t» o «fanucT».
static func dialect(id: String) -> String:
	return str(EXAMPLE_PROGRAMS.get(id, {}).get("dialect", "fagor8055t"))
