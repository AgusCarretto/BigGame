# Pulido del piso 2 (La Gruta de los Hongos), ronda 2

Arranca de las capturas de después de la ronda 1 (copiadas acá como `antes_*.png`). `despues_*.png`: las 19 capturas de `tools/capturas_piso2.gd`.

| # | Defecto | Dónde | Regla de la biblia | Estado |
|---|---|---|---|---|
| 1 | La sala de la Reina sigue con zonas grandes de un solo tono en el medio. | `antes_09_reina` | §3.6 | **Arreglado:** más hongos que brillan en el medio (perla, azul, verde), ramos blancos; cada pantalla de la sala tiene 6 a 10 detalles (`despues_09_reina`). |
| 2 | Las baldosas rotas del desgaste se leen como pozos negros (se confunden con los pozos de los puzzles). | `antes_07b_apagon_oscuro`, nichos | §3.9 | **Arreglado:** 0 a 1 por sala en todo el piso (1 en el polvo). |
| 3 | Las manchas del desgaste en la sala de la Reina se amontonan como hojas oscuras. | `antes_09_reina` | §3.4 | **Mejorado:** 4 a 5 en vez de 8 a 10. |
| 4 | Los charquitos del remate son de un verde menta parejo, sin volumen. | `antes_09e_remate` | §3.1 y §3.2 | **Arreglado:** tres tonos (borde oscuro, cuerpo, centro claro) y un brillo de 1 px. |
| 5 | La corona tirada en el piso se pierde entre las monedas. | `antes_09f_corona` | §3.9 (lo que importa se distingue) | **Mejorado:** ya quieta, destella cada 1,2 s. |
| 6 | Un hongo de la pared se ve a través del botón "Mapa". | arriba a la derecha | §3.9 | **Pendiente** (igual que en el piso 1; se decide para todos los pisos juntos). |
| 7 | El polvo del muro falso de los murciélagos queda contra la pared oeste, fino. | `despues_03_murcielagos` | §3.9 | **Bien:** se ve sin llamar la atención; es una pista opcional. |

## Resultado de las dos rondas

- Ronda 1: 12 defectos (6 arreglados, 4 mejorados, 2 pasados a esta ronda). Ronda 2: 7 (3 arreglados, 2 mejorados, 1 que quedó bien y 1 pendiente: el hongo detrás del botón "Mapa", que es de todos los pisos).
- FPS (PC, `tools/medir_fps_piso2.gd`): ver `../resumen.md`.
