# Hito M4.5: cerrar el piso 1 (v0.11.1, 2026-12-02)

El piso 1 terminado y como vara de calidad para los pisos 2 a 5. Diseño: [diseno/mazmorra-zona1.md](diseno/mazmorra-zona1.md) §8 y §11. Reglas de bajada: [decisiones-m4.md](decisiones-m4.md).

Capturas en `docs/capturas-mazmorra/m4-5/` (`tools/capturas_m4_5.gd -- pendientes`). La ronda de pulido está en `pulido/`, con su lista de defectos ([pulido/defectos.md](capturas-mazmorra/m4-5/pulido/defectos.md)).

## Pendientes del piso 1

### Escudo del Capitán Esqueleto

`game/enemies/captain_skeleton.gd`; valores en `data/enemies.json` → `capitan`.

1. **Dibujo propio:** un escudo de tablas en forma de blasón, rojo gastado, con borde de hierro remachado, una calavera con huesos cruzados y un tajo viejo (`assets/propio/escudo_capitan.png`).
   - Va en la mano según hacia dónde mira: delante si mira abajo o a un costado (de canto, más angosto) y detrás del cuerpo si mira arriba.
2. **Bloqueo:** con la guardia arriba, los golpes de frente (110°) **no hacen daño**.
   - Saltan chispas frías, suena el hierro agudo, hay una pausa corta, el escudo retrocede y destella, y sale "¡Bloquea!" en celeste en vez del número.
   - Antes frenaba el 85% del daño. Lo cambié porque un número chico no se lee como "no le pegues de frente".
3. **Guardia abierta** (cuándo se le puede pegar):
   - después de su tajo, 1 s (`guardia_tajo`), con el escudo bajo y hacia un costado;
   - aturdido después de que la embestida choca: 2 s, con el escudo tirado en el piso, y recibe el doble.
   - Mientras se le puede pegar, arriba de la cabeza titila una **flecha dorada** ("pegale ahora").
   - Motivo: el patrón se aprende en dos peleas: esquivar el tajo y entrar, o hacerlo chocar contra una columna.
4. **Romperlo:** cada bloqueo raja el escudo (las rajaduras crecen en el dibujo). Al bloquear **8 golpes** (`escudo_aguante`) se parte:
   - astillas rojas y trozos de hierro, derrumbe más hierro grave, sacudida y el aviso "¡Le rompiste el escudo!";
   - el Capitán se tambalea 1,4 s (`rotura_aturdido`);
   - desde ahí pelea sin escudo: le entra todo de frente, pero es un 20% más rápido (`sin_escudo_rapidez`) y embiste el doble de seguido (`sin_escudo_embestida`).
   - Así, insistir de frente también tiene salida, pero lo vuelve más peligroso.
5. `tests/captain_test.gd` (15 comprobaciones). En `floor1_test`, el bloqueo ahora da 0 de daño.

### Easter egg del eco

6. En la sala del eco (`"eco"` en `piso1.json`: charco y hongo en tiles de la sala, 20 s) hay un charco quieto y tres hongos que brillan con luz verde (`game/dungeon/eco_egg.gd`).
   - Quedarse **quieto 20 s** pasa la música a la **caja de música** y del charco suben burbujas, con más ondas.
   - Al moverse o salir de la sala vuelve la música de la mazmorra.
7. **La caja de música** (`assets/propio/musica_caja.wav`, `tools/arte/musica.js`): el punteo de la mazmorra dos octavas arriba, con timbre de campanita, un arpegio chico y eco, más lenta. Es la misma melodía, así se reconoce.
8. Los 30 de oro "en el fondo del charco" son el cofre común de la sala (M4).

### Pista de la llama inclinada

9. `"pista": {"llama": "oeste"}` en la sala de los murciélagos. La antorcha más cercana a ese costado se inclina desde abajo (el soporte queda firme), con la luz corrida y un hilo de humo que se va hacia la pared (`Room.lean_torch`).
   - Es la antorcha de la pared norte más cercana al muro falso: el motor no tiene antorchas en las paredes de los costados.

### Altar de bendiciones

10. **El altar** (letra `&` en el descanso, `game/dungeon/altar.gd`): estrado de dos escalones y pedestal con la ronda de diez puntos de los Fundadores (`assets/propio/altar.png`), con una luz dorada que flota en el cuenco y suelta motas.
    - Al tocarlo se elige **1 de 3** bendiciones, en tarjetas grandes (`game/ui/blessing_panel.gd`).
    - Usado, la luz se apaga y queda un hilo de humo.
11. **Las seis bendiciones** (`data/bendiciones.json`):

    | Bendición | Efecto |
    |---|---|
    | Filo | +20% de daño |
    | Vigor | +25 de vida máxima |
    | Piedra | +3 de defensa |
    | Brisa | +12% de velocidad |
    | Fortuna | +35% de oro de los enemigos |
    | Sangre | cura 2 por golpe que entra |

    - Las tres se sortean con la semilla de la incursión: siempre las mismas en esa bajada, sin repetir las que ya tenés.
12. **Duración: la incursión.**
    - Siguen al volver a entrar al piso, al cruzar el portal del pergamino (la incursión continúa) y al revivir.
    - Se pierden al morir y volver, y al terminar la bajada (escalera de subida desde el piso 1 o portal de salida).
    - **Un altar por piso por incursión.**
    - Motivo: es la regla del GDD ("hasta que vuelvas a la aldea o mueras"), adaptada al M4. El pergamino no termina la incursión, así que no las saca; volver a pie sí, y eso suma tensión al "¿sigo o vuelvo?".
13. **Cómo se ve que la tenés:**
    - un ícono chico de cada bendición (rombo de su color con su símbolo) a la derecha de "Nv" en el HUD;
    - una columna de luz del color de la bendición al elegirla;
    - el cartel "Bendición: …".
    - El altar dice cuáles tenés.
14. **No es parte de la bolsa** (no son objetos). La bendición del círculo de hongos (secreto de la región) sigue como estaba.

### Pieza de equipo del élite

15. **La Coraza del Capitán** (armadura: defensa 6, +3 por nivel; el jubón da 0 y +2), con ícono propio (`assets/propio/icono_coraza_capitan.png`). Se mejora en la herrería como cualquier armadura.
16. **El cofre del élite** pasa a `"contenido": "equipo"` (con brillo, más sus 80 de oro).
    - Es permanente: no se sortea de nuevo.
    - La coraza entra directo a lo tuyo, **fuera de la bolsa**. Motivo: el cofre no vuelve, y si al caer se perdiera, se perdería para siempre.

## Assets del M4

17. **Animación de leer el pergamino:** `spellcast` del generador LPC, en todas las capas del protagonista.
    - Revisé el CREDITS de cada capa en `sheet_definitions`: todas ofrecen **OGA-BY 3.0** (la sombra es CC0), y la licencia es por carpeta, así que cubre su `spellcast`. Las que además ofrecen CC-BY-SA o GPL se usan por la opción OGA-BY.
    - La espada no tiene `spellcast`: durante la lectura las manos quedan libres.
    - Sube los brazos y repite los últimos cuadros (`LOOP_FROM`).
18. **Sonidos sintetizados** (`tools/arte/musica.js`, arte propio):
    - `lectura.wav`: zumbido que crece 1,2 s con notas de cristal que suben;
    - `caer.wav`: acorde grave de re menor que baja, con dos latidos sordos.
19. **Cofre de la plaza:** dibujo propio de 48 × 40 (`assets/propio/cofre_aldea.png`), más grande que uno de botín. Tiene tapa abombada, tablas con vetas, zunchos de hierro, cantoneras y cerradura de bronce y el sol de los Diez grabado. Mantiene el destello en la cerradura.

### Licencias de lo nuevo

| Archivo | Licencia | Origen |
|---|---|---|
| `assets/lpc/generator/spritesheets/**/spellcast.png` (cuerpo, cabeza, cara, pelo, ropa, pantalón, botas) | OGA-BY 3.0 | generador LPC (autores en `CREDITS.md`) |
| `assets/lpc/generator/spritesheets/shadow/adult/spellcast.png` | CC0 | generador LPC |
| `assets/propio/escudo_capitan.png`, `icono_coraza_capitan.png`, `altar.png`, `cofre_aldea.png` | propio | `tools/arte/propio.js` |
| `assets/propio/lectura.wav`, `caer.wav`, `musica_caja.wav` | propio | `tools/arte/musica.js` |
| `assets/propio/escalera.png` (redibujada, paleta tibia) | propio | `tools/arte/propio.js` |

`importar.js` los acepta y `licenses_test` pasa.

## Ajuste de reglas: cerrar el juego en medio de una pelea

20. **Al guardar** con enemigos vivos en la sala del jugador, la incursión anota la pelea (`pelea`: piso y sala). Cada enemigo vencido guarda en qué sala estaba.
21. **Al abrir el juego** (`Main.start_place`): aparecés en la entrada del piso y **todos los enemigos de esa sala vuelven**, también los que habías vencido en esa pelea. La sala no cuenta como limpia.
22. **Al terminar una pelea** (la sala queda sin enemigos) se guarda en el momento: desde ahí cuenta como limpia aunque cierres.
23. **Test:** sección "cerrar en medio de una pelea" de `tests/descent_test.gd`.

## Pulido visual del piso 1

24. **Ronda de 13 defectos, todos arreglados o mejorados.** Detalle y capturas de antes y después en [pulido/defectos.md](capturas-mazmorra/m4-5/pulido/defectos.md). En resumen:
    - la barra del élite solo en su sala;
    - espada en llamas sin mancha blanca;
    - fuente y altar sin quemarse;
    - charco y hongos del eco;
    - estrellitas y flecha del Capitán a la vista y hueso más legible;
    - topes de pared con bloques;
    - pozo con pared de adentro;
    - bases de palanca y pedestales de piedra tallada;
    - escalera de bajada con paleta tibia;
    - nada de dos piezas iguales pegadas.
25. **Rendimiento:** los FPS quedaron igual que antes. El eco y el altar se redibujan solo cuando se ven, y los topes y el pozo se arman una vez como texturas.
26. **Biblia de arte:** sumé las varas nuevas y la regla de rendimiento.

## Pendiente

- Del pulido:
  - el piso repite la misma losa;
  - los parches de baldosa rota tienen borde recto;
  - el primer cuadro de la explosión.
- Antorchas en las paredes de los costados (para que la llama inclinada esté justo al lado del muro falso).
- La pieza del élite de los pisos 2 a 4 (cada élite, la suya).
- Más bendiciones (rebote, escudo de un golpe) cuando haya efectos para dibujarlas.
- La caja de música suena solo en la sala del eco. Si se sale y se vuelve, hay que esperar los 20 s de nuevo.

**Versión 0.11.1.**
