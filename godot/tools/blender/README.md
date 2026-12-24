# Modelos hechos con Blender

Los guiones de esta carpeta modelan las máquinas del taller sin abrir la ventana de Blender y escriben los `.glb` que usa la
aplicación. Solo hacen falta para cambiar un modelo: la aplicación lleva los `.glb` ya hechos.

```bash
python3 -m venv .venv && .venv/bin/pip install bpy   # Blender 5 como módulo de Python
.venv/bin/python fresadora.py                        # → app/taller/mill3d/fresadora.glb
.venv/bin/python taladro.py                          # → app/taller/mill3d/taladro.glb
```

- `piezas.py`: las piezas básicas (torneados, fundiciones, perfiles, tubos, volantes, tornillos) en el marco de Godot (metros,
  +y arriba, +z hacia el operario).
- Las cotas que comparten con las escenas son las de `mill_3d.gd` y `drill_3d.gd`; si cambian allí, cambian aquí.
- Cada superficie lleva el nombre de su material y los colores los pone `machine_model.gd`.
