# Progresión de objetos y dificultad

Decidido el 2026-12-11 (R3.1). Manda sobre lo que digan el GDD y los docs de cada hito. Los números viven en `data/progresion.json` (objetos, forja, corazones, accesorios) y `data/dificultad.json` (la curva por piso).

## 1. La regla

1. **Herramientas: una por zona.** Zona 1, bombas; zona 2, gancho; zona 3, arco; después, en el orden que pida cada zona (linterna, aletas, botas de salto…). Los puzzles de cada zona giran alrededor de su herramienta, y volver con la de la zona siguiente abre secretos viejos.
2. **Una sola espada y una sola coraza, que suben de tier.** Cada tier tiene nombre propio, aspecto nuevo (el dibujo y, en la espada, el color y el efecto del tajo) y más poder. **El último tier de cada una cambia cómo se juega**, no es solo más fuerte.
   - **La espada sube un tier con cada jefe de zona**, sola, al abrir el cofre del jefe. No se compra ni se forja.
   - **La coraza sube en la herrería de Bruno** con materiales de la mazmorra (los de los élites y los comunes de cada zona), más oro.
   - Bruno sigue afilando y ajustando (+1 a +5, y +6 con la misión del fuelle): son mejoras chicas dentro del tier, y se conservan al subir de tier.
3. **Accesorios:** pocos, con identidad (cambian algo que se nota, no un +2 %). Una ranura. Salen de secretos, misiones y la cadena larga; nunca de la tienda.
4. **Los élites dan fragmentos de corazón (4 = +1 corazón), materiales o mejoras chicas. Nunca equipo.**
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

| Tier | Nombre | Zona | Materiales (además de oro y comunes) | Defensa base |
|---|---|---|---|---|
| 0 | Jubón | al empezar | — | 0 |
| 1 | Cota de Hueso | 1 (mitad) | Placa del Capitán (élite del piso 1) | 4 |
| 2 | Coraza Honda | 1 (final) | Cristal de la Mina (élite del piso 3) y Placa del Juramento (élite del piso 5) | 8 |
| 3 | Coraza de Corteza | 2 | de los élites de la zona 2 | 12 |
| 4 | Coraza de Sillar | 3 | de los élites de la zona 3 | 16 |
| 5 | Coraza de Escamas | 4 | … | 20 |
| 6 | Coraza de Arena | 5 | … | 24 |
| 7 | Coraza Velada | 6 | … | 28 |
| 8 | Coraza de Cuarzo | 7 | … | 32 |
| 9 | Coraza de la Guardia | 8 | … | 36 |
| 10 | **Manto del Farol** | 9 | … | 40 |

**El último tier cambia cómo se juega:** un esquive justo (en el último instante antes del golpe) deja un destello que aturde a quien atacaba y abre un contraataque.

La zona 1 tiene dos forjas para enseñar el camino temprano (la primera vuelta al piso 1 ya da la Placa del Capitán). Desde la zona 2, una por zona.

## 4. Lo que dan los élites de la zona 1

| Piso | Élite | Antes (hasta v0.17.0) | Ahora |
|---|---|---|---|
| 1 | Capitán Esqueleto | Coraza del Capitán | **Placa del Capitán** (material de la Cota de Hueso) |
| 2 | Baba Reina | Hoja de la Reina | **Fragmento de corazón** |
| 3 | Gusano de Roca | Coraza de Cristal | **Cristal de la Mina** (material de la Coraza Honda) |
| 4 | Capitanes gemelos | Hoja Gemela | **Fragmento de corazón** |
| 5 | Caballero del Juramento | Coraza del Juramento | **Placa del Juramento** (material de la Coraza Honda) |
| 5 | Rey Esqueleto (jefe) | Espada del Rey y Corona | **La espada pasa a tier 1** (Hoja del Juramento) y **la Corona del Rey** (trofeo) |

El tercer fragmento de la zona 1 es el premio de la primera parte de la cadena; el cuarto llega en la zona 2. Un corazón es +20 de vida.

## 5. Accesorios

- Una ranura. Cada uno cambia algo que se nota.
- Zona 1: el **Amuleto de Marta** (premio de la flor de luna de Don Elías; antes era un adorno): las pociones curan un 30 % más.
- Los próximos salen de secretos de la zona 2 en adelante y del final de la cadena.

## 6. La cadena larga: El cuaderno de Leo

- Leo (14 años) admira al protagonista y quiere ser explorador. Después del Rey, le pide que le traiga una cosa de cada zona para su cuaderno ("cuando sea grande voy a bajar yo"). Diez partes, una por zona.
- **Parte 1 (zona 1):** un hueso, un ala y una gelatina de las Cuevas, y contarle cómo es abajo. Premio: un fragmento de corazón (Leo lo encontró "en la orilla del lago, brillando").
- Cada parte siguiente se abre al vencer al jefe de esa zona y pide algo de esa zona (un secreto, un material raro, una foto con el pez de ese lago…).
- **Premio final:** el **Farolito de Leo**, accesorio único: alumbra alrededor en las salas oscuras y marca en el mapa los secretos de las salas ya visitadas. Ayuda, nunca hace falta.
- Por qué Leo: es el chico que mira al elegido como a un héroe; el final de la historia le da peso a esa mirada sin tocar el giro.

## 7. La curva de dificultad

`data/dificultad.json` tiene, por piso:

- **equipo esperado:** el tier y las mejoras con que se llega (espada, coraza, nivel de cuenta, vida);
- **golpes para matar**, por clase de enemigo (débil, común, resistente, élite, jefe), con ese equipo;
- **daño recibido** como % de la vida esperada, por clase;
- **enemigos a la vez** (lo más que pone una tanda de una sala);
- **agresividad:** cuánto se acortan los avisos y las esperas entre ataques.

Cada piso aplica tres multiplicadores a sus enemigos (vida, daño y agresividad). Los élites y el jefe tienen sus números propios en `data/enemies.json`, puestos para caer en su rango. `tests/difficulty_test.gd` comprueba que todos los enemigos de cada piso caigan en la curva.
