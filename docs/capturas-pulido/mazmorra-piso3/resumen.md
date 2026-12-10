# Pulido visual del piso 3, Las Minas (M5.2)

Dos rondas, cada una con sus capturas `antes_*` y `despues_*` (`tools/capturas_piso3.gd -- <carpeta> <prefijo>`):

- [Ronda 1](ronda-1/defectos.md), 14 defectos. Identidad de mina:
  - vigas que ya no parecen puertas;
  - madera vieja;
  - rieles con topes;
  - luz y pared menos naranjas;
  - faroles;
  - rocas grises;
  - corona de la baba;
  - explosión con quemado y anillo de polvo;
  - montículo del gusano;
  - decoración fuera de los botones;
  - el gusano de lección fuera del sorteo.
- [Ronda 2](ronda-2/defectos.md), 11 defectos:
  - vías con uniones (curva, cruce y salida por las puertas);
  - el cofre del derrumbe fuera de los botones;
  - el brillo del mineral;
  - cuerdas y vidrio;
  - lajas y cristales del remate.

## FPS (`tools/medir_fps_piso3.gd`, misma PC, ventana 1280 × 720)

| Lugar | Antes | Después |
|---|---|---|
| Entrada | 368 | 386 |
| Cruce | 227 | 238 |
| Élite | 373 | 387 |
| Emboscada | 242 | 241 |
| **Promedio** | **302** | **313** |

El pulido no costó rendimiento: la marca de quemado y el surco del gusano son dibujos chicos, y las vías tienen una pieza por celda en vez de dos en los cruces.
