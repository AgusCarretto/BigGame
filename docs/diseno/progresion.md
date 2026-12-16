# Progresión de objetos y dificultad

Decidido el 2026-12-11 (R3.1); corazones, atributos y dash en R3.7 (2026-12-15, `docs/decisiones-r3.7.md`). Manda sobre lo que digan el GDD y los docs de cada hito. Los números viven en `data/progresion.json` (objetos, forja, corazones, accesorios), `data/dificultad.json` (la curva por piso) y, desde R3.7, `data/atributos.json` y `data/habilidades.json`.

## 1. La regla

1. **Herramientas: una por zona.** Zona 1, bombas; zona 2, gancho; zona 3, arco; después, en el orden que pida cada zona (linterna, aletas, botas de salto…). Los puzzles de cada zona giran alrededor de su herramienta, y volver con la de la zona siguiente abre secretos viejos.
2. **Una sola espada y una sola coraza, que suben de tier.** Cada tier tiene nombre propio, aspecto nuevo (el dibujo y, en la espada, el color y el efecto del tajo) y más poder. **El último tier de cada una cambia cómo se juega**, no es solo más fuerte.
   - **La espada sube un tier con cada jefe de zona**, sola, al abrir el cofre del jefe. No se compra ni se forja.
   - **La coraza sube en la herrería de Bruno** con materiales de la mazmorra (los de los élites y los comunes de cada zona), más oro.
   - Bruno afila la espada (+1 a +5, y +6 con la misión del fuelle): cada mejora suma daño y se conserva al subir de tier.
   - **R3.8a: la coraza no tiene mejoras.** Sube solo de tier, con la forja: del Jubón se pasa directo a la Cota de Hueso. Antes tenía +1 a +5 y solo el +3 restaba algo (niveles vacíos). **Nada se cobra sin dar algo** (`Progress.upgrade_gain`).
3. **Accesorios:** pocos, con identidad (cambian algo que se nota, no un +2 %). Una ranura. Salen de secretos, misiones y la cadena larga; nunca de la tienda.
4. **Los élites dan pedazos de corazón o materiales. Nunca equipo.** Los que no dan pedazo dan materiales.
5. **La Corona del Rey es un trofeo de historia:** no se vende, no se equipa, no da nada. Se guarda como trofeo (`Progress.trophies`); se va a mostrar en la pantalla de personaje cuando se rehaga el menú.
6. **Una cadena secundaria larga, por partes,** que se desbloquea al terminar la zona 1 y recorre las zonas. Su premio es opcional y deseable; nunca algo que un puzzle exija.

## 2. La espada (un tier por jefe de zona)

| Tier | Nombre | Se gana | Aspecto | Daño base |
|---|---|---|---|---|
| 0 | Espada corta | al empezar (Doña Inés) | acero gris; tajo blanco | 0 |
| 1 | Hoja del Juramento | Rey Esqueleto (zona 1) | dorada; tajo dorado con chispas | 14 |
| 2 | Hoja de Raíz | Madre Raíz (zona 2) | madera viva; tajo verde que suelta hojitas | 28 |
| 3 | Hoja de Piedra Viva | El Coloso (zona 3) | gris con vetas; tajo con polvo, empuja más | 42 |
| 4 | Hoja del Espejo | Serpiente del Espejo (zona 4) | plateada; el tajo deja un reflejo que corta otra vez | 56 |
| 5 | Hoja Escrita | El Rey Momia (zona 5) | con letras; el tajo deja runas en el aire | 70 |
| 6 | Hoja Velada | La Dama Velada (zona 6) | pálida; tajo con velo | 84 |
| 7 | Hoja Prisma | El Prisma (zona 7) | de cristal; el tajo se abre en colores | 98 |
| 8 | Hoja de la Guardia | El Caballero Hueco (zona 8) | ancha; el tajo frena flechas | 112 |
| 9 | Hoja de Brasa | La Forja Viva (zona 9) | encendida siempre (prende antorchas sin brasero) | 126 |
| 10 | **La Vuelta de la Luz** | El Primero (zona 10) | blanca, da luz propia | 140 |

**El último tier cambia cómo se juega:** mantener el botón de ataque carga un tajo de luz que sale de la espada, cruza la sala y alumbra lo que toca (prende antorchas, revela lo escondido y le hace daño de verdad a lo que vive de la oscuridad). Es la herramienta de la pelea final, no solo más daño.

Los nombres salen de los jefes tal como los conoce el jugador (nombre de monstruo), nunca de los fundadores: no adelantan el giro (`historia.md` §1).

## 3. La coraza (se forja con Bruno)

| Tier | Nombre | Zona | Materiales (además de oro y comunes) | Defensa (cuartos de corazón que resta) |
|---|---|---|---|---|
| 0 | Jubón | al empezar | — | 0 cuartos |
| 1 | Cota de Hueso | 1 (mitad) | Placa del Capitán (élite del piso 1) | 1 |
| 2 | Coraza Honda | 1 (final) | Cristal de la Mina (élite del piso 3) y Placa del Juramento (élite del piso 5) | 2 |
| 3 | Coraza de Corteza | 2 | de los élites de la zona 2 | 3 |
| 4 | Coraza de Sillar | 3 | de los élites de la zona 3 | 4 |
| 5 | Coraza de Escamas | 4 | … | 5 |
| 6 | Coraza de Arena | 5 | … | 6 |
| 7 | Coraza Velada | 6 | … | 7 |
| 8 | Coraza de Cuarzo | 7 | … | 8 |
| 9 | Coraza de la Guardia | 8 | … | 9 |
| 10 | **Manto del Farol** | 9 | … | 10 |

**El último tier cambia cómo se juega:** un esquive justo (en el último instante antes del golpe) deja un destello que aturde a quien atacaba y abre un contraataque.

R3.7a: la coraza **resta cuartos de corazón enteros** a cada golpe (no un porcentaje) y siempre deja pasar al menos un cuarto. R3.8a: la resta es solo la de su tier (ya no hay mejoras de Bruno en la coraza ni `herreria.cuarto_cada`).

### La herrería (R3.8a)

- **Espada:** cada mejora dice antes de pagar cuánto más pega un tajo ("Cada tajo pega 4 más: 10 → 14").
- **Coraza:** la forja muestra la coraza nueva y cuántos cuartos de corazón resta a cada golpe, al lado de la tuya.
- **Costos** (oro y materiales comunes; los de élite los da su élite). Siguen lo que da cada piso recorrido una vez: los pisos 1 y 2 dan alas y gelatina y casi ningún hueso; los huesos salen en el osario.

| Mejora | Oro | Materiales | Se espera al llegar al |
|---|---|---|---|
| Espada +1 | 30 | 2 alas, 2 gelatinas | piso 2 |
| Espada +2 | 60 | 3 alas, 4 gelatinas | piso 3 |
| Espada +3 | 100 | 8 huesos, 2 alas | piso 5 |
| Espada +4 | 160 | 12 huesos, 4 alas, 4 gelatinas | zona 2 |
| Espada +5 | 240 | 16 huesos, 6 alas, 6 gelatinas | zona 2 |
| Espada +6 (fuelle) | 320 | 12 huesos, 6 alas, 8 gelatinas | zona 2 |
| Cota de Hueso | 80 | Placa del Capitán, 1 hueso, 1 ala | piso 2 |
| Coraza Honda | 200 | Cristal de la Mina, Placa del Juramento, 4 gelatinas, 4 alas | el Rey |

`tests/smith_costs_test.gd` comprueba que lo esperado en cada piso (`data/dificultad.json` → `equipo`) se paga con lo que dieron los pisos de antes recorridos una vez (oro promedio de los enemigos y de los cofres; materiales con la probabilidad de cada enemigo), sin contar vasijas, ventas ni encargos. Antes de R3.8a no alcanzaba: la espada +1 y la Cota pedían 11 huesos al llegar al piso 2 y el piso 1 da uno.

La zona 1 tiene dos forjas para enseñar el camino temprano (la primera vuelta al piso 1 ya da la Placa del Capitán). Desde la zona 2, una por zona.

## 4. Lo que dan los élites de la zona 1

| Piso | Élite | Antes (hasta v0.17.0) | Ahora |
|---|---|---|---|
| 1 | Capitán Esqueleto | Coraza del Capitán | **Placa del Capitán** (material de la Cota de Hueso) |
| 2 | Baba Reina | Hoja de la Reina | **Pedazo de corazón** (`z1_reina`) |
| 3 | Gusano de Roca | Coraza de Cristal | **Cristal de la Mina** (material de la Coraza Honda) |
| 4 | Capitanes gemelos | Hoja Gemela | **Pedazo de corazón** (`z1_gemelos`) |
| 5 | Caballero del Juramento | Coraza del Juramento | **Placa del Juramento** (material de la Coraza Honda) |
| 5 | Rey Esqueleto (jefe) | Espada del Rey y Corona | **La espada pasa a tier 1** (Hoja del Juramento), **un corazón entero** (`z1_rey`) y **la Corona del Rey** (trofeo) |

Los otros dos pedazos de la zona 1 están escondidos: uno en la mazmorra y uno en la aldea (ver §8).

## 5. Accesorios

- Una ranura. Cada uno cambia algo que se nota.
- Zona 1: el **Amuleto de Marta** (premio de la flor de luna de Don Elías; antes era un adorno): las pociones curan un corazón más (cuatro en vez de tres).
- Los próximos salen de secretos de la zona 2 en adelante y del final de la cadena.

## 6. La cadena larga: El cuaderno de Leo

- Leo (14 años) admira al protagonista y quiere ser explorador. Después del Rey, le pide que le traiga una cosa de cada zona para su cuaderno ("cuando sea grande voy a bajar yo"). Diez partes, una por zona.
- **Parte 1 (zona 1):** un hueso, un ala y una gelatina de las Cuevas, y contarle cómo es abajo. Premio: oro (R3.7a: ya no da pedazo de corazón; los corazones solo salen de las fuentes de §8).
- Cada parte siguiente se abre al vencer al jefe de esa zona y pide algo de esa zona (un secreto, un material raro, una foto con el pez de ese lago…).
- **Premio final:** el **Farolito de Leo**, accesorio único: alumbra alrededor en las salas oscuras y marca en el mapa los secretos de las salas ya visitadas. Ayuda, nunca hace falta.
- Por qué Leo: es el chico que mira al elegido como a un héroe; el final de la historia le da peso a esa mirada sin tocar el giro.

## 7. La curva de dificultad

`data/dificultad.json` tiene, por piso:

- **equipo esperado:** el tier y las mejoras con que se llega (espada, defensa de la coraza en cuartos, corazones y puntos de Fuerza; el jefe puede tener el suyo);
- **enemigos:** los que salen en el piso (la simulación los recorre);
- **golpes para matar**, por clase de enemigo (débil, común, resistente, élite, jefe), con ese equipo;
- **daño recibido** en cuartos de corazón (el golpe más fuerte de cada clase, con la defensa esperada);
- **enemigos a la vez** (lo más que pone una tanda de una sala);
- **agresividad:** cuánto se acortan los avisos y las esperas entre ataques.

Cada piso aplica tres multiplicadores a sus enemigos (vida, daño y agresividad). Los élites y el jefe tienen sus números propios en `data/enemies.json`, puestos para caer en su rango. `tests/difficulty_test.gd` comprueba que todos los enemigos de cada piso caigan en la curva.

- **Antes del dash (pisos 1 a 3), todo se evita caminando:** cada aviso alcanza para salir del alcance desde parado, con 0,1 s de reacción y 0,05 s de margen (`tests/avoid_test.gd`). Ningún puzzle ni sala pide el dash.
- **Agresividad (R3.7c):** 1 / 1,05 / 1,1 / 1,2 / 1,25. Los pisos 4 y 5 aprietan más porque ya hay dash.
- **Con daño real:** `tools/simular_dificultad.gd` pone el equipo esperado de verdad y cuenta golpes recibidos (con y sin coraza) y tajos para vencer; la tabla está en `docs/decisiones-r3.7.md`. Comunes: el jugador cae con 7 a 10 golpes; élites y jefes, con 4 a 5 de su golpe más fuerte.

## 8. Los corazones (R3.7a)

- La vida del jugador son **corazones partidos en cuartos**, como en los Zelda. Por dentro, 1 corazón = 20 y un cuarto = 5: **todo daño y curación al jugador es de cuartos enteros, nunca menos de uno**.
- Se empieza con **5 corazones**. El tope es **20** (dos filas de diez en el HUD).
- **4 pedazos = 1 corazón nuevo** y la vida se llena. Cada pedazo tiene su id (`data/progresion.json` → `corazones.pedazos`), se consigue una sola vez y no se pierde al morir; un enemigo que reaparece no lo vuelve a dar.
- **Zona 1: 4 pedazos y un corazón entero**, nada más (5 + 1 + 1 = 7 al terminarla):

| Id | De dónde | Cómo |
|---|---|---|
| `z1_reina` | Baba Reina (élite del piso 2) | su cofre |
| `z1_minas` | Piso 3, detrás de la pared agrietada del polvorín | con una bomba; la pista: las grietas laten en rojo |
| `z1_gemelos` | Capitanes gemelos (élite del piso 4) | su cofre |
| `z1_estanque` | Aldea, el estanque escondido | se abre con las piedras rúnicas; el pedazo brilla en la orilla |
| `z1_rey` (entero) | Rey Esqueleto | al vencerlo |

- No hay otras fuentes de vida máxima: ni puntos de nivel, ni misiones. Lo único temporal (dura la bajada): la bendición de los hongos y la bendición Vigor del altar, un corazón cada una.
- **Poción:** 3 corazones (4 con el Amuleto de Marta). **Revivir:** 3 corazones. **Fuente y cama:** todo.
- **Cada zona nueva** trae 4 pedazos (2 de élites, 1 escondido en la mazmorra con su herramienta, 1 en la superficie) y un corazón entero de su jefe (dos corazones por zona): el tope de 20 se alcanza hacia el final de la zona 8. Desde ahí, los pedazos de más se pueden cambiar por otra cosa (a decidir con la zona 8).


## 9. Los atributos (R3.7b)

Cada nivel de cuenta da puntos para tres atributos; ninguno da vida (la vida son los corazones, §8). Los números viven en `data/atributos.json`: cada efecto vale lo de base, más lo de cada punto, más lo de las bendiciones, y nunca pasa su tope.

| Atributo | Qué cambia | Por punto | Tope |
|---|---|---|---|
| **Fuerza** | daño de cada tajo | +3 % | +50 % (con la bendición) |
| **Agilidad** | velocidad al caminar | +1,5 % | +25 % (con la bendición) |
| | velocidad de ataque | +2 % | +20 % |
| | recarga del dash (desde que se aprende) | −3 % | −30 % |
| **Suerte** | golpe crítico (×1,5, número dorado, chispas doradas y una pausa más larga) | +2 % (base 3 %) | 25 % |
| | botín: probabilidad de material y oro de los enemigos | +4 % | +40 % |

- **Fuerza sube poco a propósito:** la mejora grande del daño es la espada (§2). Diez puntos de Fuerza son menos que un tier de espada.
- **Máximo:** 10 puntos por atributo.
- **Repartir:** en la pestaña Equipo. Cada "+" muestra antes qué cambia (de cuánto a cuánto) y recién se aplica al confirmar.
- **El primer aviso:** la primera vez que hay puntos sin repartir, en un momento tranquilo (sin pelea, sin diálogo ni menú abierto), un cartel lleva a Equipo.

## 10. Habilidades: el dash (R3.7c)

- Las habilidades se aprenden en la historia, no con puntos. Están en `data/habilidades.json`: quién la enseña (`aprende_al_vencer`, un id de enemigo), la escena y la práctica.
- **Dash:** se aprende al vencer al Gusano de Roca (piso 3), con la mochila del aventurero y su nota, y una práctica de tres marcas. Antes, su botón no se ve y ningún texto lo nombra.
- **Números** (`data/combat.json` → `dodge`): 64 px en 0,18 s, invulnerable 0,15 s, recarga de 1 s (se ve en el botón), sin encadenar. La Agilidad acorta la recarga hasta un 30 %. Apretarlo sin parar no evita todo: entre dash y dash queda al descubierto.

## 11. Magia (para la zona 2 o 3; no está en el juego)

La magia no es un cuarto atributo: es **un sistema propio** que llega con la zona 2 o la 3.

- Una barra aparte (maná o "luz") que se llena pegando o con el tiempo, y 2 o 3 hechizos que se aprenden como el dash (§10: de un jefe o de un personaje, con su escena y su práctica).
- Sus números irían en su propio `data/magia.json`; si hiciera falta mejorarla, con objetos (un báculo, un anillo) y no con puntos de nivel, para que los tres atributos sigan siendo pocos y claros.
- A decidir con la historia (`docs/diseno/historia.md`): quién enseña la magia y por qué recién ahí.
