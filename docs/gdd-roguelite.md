# Documento de diseño — Acción y aventura de aldea y mazmorra

> Actualizado el 2026-11-30: ya no es un roguelite (§2, §4, §5 y §6). El detalle del mundo, la mazmorra de la zona 1 y la historia está en [diseno/](diseno/); donde choquen con este documento, mandan ellos.

Título provisorio: **Underlight** (alternativas: *Sealbound*, *Lumen Hollow*, *The Last Lantern*, *Emberdeep*). Verificar que no exista otro juego con el mismo nombre en Play Store.
Idioma del juego: inglés primero, español después (traducciones preparadas desde el día 1).
Arte: ecosistema **LPC (Liberated Pixel Cup)**, con créditos obligatorios. Solo CC0, OGA-BY o packs comerciales verificados (CLAUDE.md, "Arte, créditos y licencias"); CC-BY, CC-BY-SA y GPL quedan afuera. Personajes por capas con el generador LPC. Motor: Godot 4, en horizontal, para celular.

---

**Género:** RPG de acción y aventura en la línea de FATE, con bajadas a una mazmorra de pisos hechos a mano (estilo Zelda). No es un roguelite: lo resuelto queda resuelto, y los pisos se pueden repetir para farmear.

## 1. La idea en una línea
Un chico de la profecía baja piso por piso a una mazmorra bajo su aldea para volver a sellar a un monstruo legendario. Entre bajada y bajada vuelve a la aldea a mejorar su equipo, cumplir encargos y descubrir la historia.

## 2. Pilares (lo que nunca se negocia)
1. **Combate que se siente bien en el celu:** joystick, botón de ataque con apuntado automático, esquivar y un botón de objeto. Cada golpe lo das vos.
2. **"¿Sigo bajando o vuelvo?":** cada bajada es una apuesta. Seguir da más botín y bendiciones; morir te devuelve a la aldea sin el botín de la bolsa y con menos oro. Lo que está en los cofres de guardado y el equipo puesto nunca se pierden, y lo resuelto en la mazmorra queda resuelto.
3. **La aldea crece con vos:** cada vuelta trae algo nuevo (un NPC, una mejora, un pedazo de historia).
4. **Explorar paga:** cada piso tiene secretos, paredes para volar y alguna sorpresa rara.
5. **Luminoso:** aunque sea una mazmorra, nunca es oscuro ni deprimente. Luces cálidas, colores vivos. En la mazmorra, ambiente ámbar, braseros y antorchas en cada sala (diseno/mazmorra-zona1.md, "Luz").

## 3. Historia

La historia completa, con el giro final, está en [diseno/historia.md](diseno/historia.md) (documento interno: no se muestra a testers). Lo que sigue es solo lo que sabe el jugador al empezar.

- **La aldea:** la Hondonada (*Lumen Hollow*), construida sobre la entrada de una caverna. Hace 300 años, diez viajeros, los Diez, encerraron ahí abajo con sellos al **Devorador de Luz**, algo que se come la luz y las voces.
- **La profecía:** "Cuando se rompa el primer sello, va a nacer un elegido que va a salvar al mundo."
- **La noche sin luz:** hace diecisiete años se apagó toda luz del valle durante una hora, la piedra de la boca de la mazmorra amaneció partida y nació el protagonista. Desde entonces suben bichos de la cueva.
- **El protagonista:** chico o chica de 17 años (el jugador elige y le pone nombre; por defecto, Kay). Don Elías, el sabio que guarda el Libro de los Diez, lo prepara para bajar. Su mejor amigo, Simón, lo acompaña en la aldea.
- **El misterio:** una figura encapuchada aparece en la caverna antes de cada jefe, cierra rejas y huye.
- **Cómo se cuenta:** diálogos cortos con retrato, notas escondidas, frases de los aldeanos y cambios visibles en la aldea. Nada de cinemáticas largas: en el celu la gente quiere jugar.
- **Final:** en el piso 50, el Devorador de Luz, con una elección. Después se abre un modo "después del final" (pisos infinitos o dificultad mayor).

## 4. Estructura del mundo

### La caverna
- **50 pisos, en 10 zonas de 5 pisos.** Cada zona tiene su bioma, sus enemigos y su música.
- **Cada piso termina con un enemigo élite** (más fuerte, con un ataque especial y buen botín).
- **Cada 5 pisos, un jefe grande:** el guardián de la Piedra Selladora de esa zona. 10 jefes + el Devorador de Luz.
  - *Por qué no un jefe por piso:* 50 jefes es una montaña de trabajo, y si todo es jefe, nada se siente especial. El élite de cada piso da el pico de tensión; el jefe de zona, el evento.
- **Portal del jefe:** vencer al jefe de una zona abre un portal a la aldea y deja alcanzada la zona siguiente.
- **Por dónde se baja:** desde la boca de la mazmorra, directo al comienzo de cada zona ya alcanzada (piso 1, 6, 11…). Los pisos intermedios se recorren caminando desde ahí.
- **Pisos:** mapas de 10 a 12 salas conectadas (estilo mazmorra de Zelda), hechos a mano con plantillas y con orden fijo, para que los puzzles, las llaves y los secretos estén pensados. Los pisos 2 y 4 de cada zona son más de pelea que de puzzle. Incluyen:
  - salas de combate con oleadas, de tesoro y de descanso (fuente que cura, altar de bendiciones y escalera);
  - paredes agrietadas (bombas), puzzles cortos (palancas, placas, bloques, antorchas, caminos de luz) y salas secretas;
  - easter eggs: uno por piso (detalle de la zona 1 en diseno/mazmorra-zona1.md).
- **Lo resuelto queda resuelto:** puzzles, puertas, cerrojos y atajos, para siempre. Cada vez que entrás a un piso reaparecen los enemigos y se sortea de nuevo el botín chico, así cualquier piso se puede repetir para farmear.
- **Bajar al siguiente piso:** la escalera de la sala de descanso, después del élite. Solo baja.
- **Volver a la aldea:** a pie, por la **escalera de subida** que tiene la entrada de cada piso (lleva al piso de arriba; desde el piso 1, a la aldea): gratis pero lento. O por el portal del jefe, o con el **pergamino de regreso** (se vende en lo de Rosa), que es la forma cómoda. El pergamino se usa en cualquier lugar salvo en pelea o en la sala del jefe, y abre un portal que queda abierto en la plaza para volver al mismo lugar, hasta que lo cruces de vuelta o uses otro pergamino.
- Reglas completas: diseno/mazmorra-zona1.md §9.

### Las 10 zonas (arte LPC; el detalle sale del inventario en docs/arte-inventario.md)
| # | Zona | Idea |
|---|---|---|
| 1 | Cuevas | Tutorial: babas, murciélagos, serpientes |
| 2 | Bosque subterráneo | Plantas, escarabajos, arañas |
| 3 | Ruinas antiguas | Puzzles, gólems, estatuas que se mueven |
| 4 | Lago oculto | Agua y cascadas, criaturas de agua; puentes |
| 5 | Desierto enterrado | Momias, escorpiones, hombres lagarto |
| 6 | Pueblo abandonado | Fantasmas, zombies, historia del encapuchado |
| 7 | Cavernas de cristal | Recolores + luces; orbes, reflejos |
| 8 | Castillo hundido | Esqueletos armados, caballeros de la muerte, trampas |
| 9 | Magma | Recolores + efectos de fuego; drakes, diablillos |
| 10 | El Abismo de la Luz | Todo lo anterior, corrompido |

**Jefes:** LPC tiene pocos jefes grandes. Se arman con criaturas agrandadas, recoloreadas y con efectos (aura, partículas, luz); candidatos: gólem, liche, caballero de la muerte, rey no-muerto, drakes.

**Alcance honesto:** 10 zonas es mucho arte y contenido para una persona. Propuesta:
- **Lanzamiento:** zonas 1 a 3 (15 pisos, 3 jefes). El juego se puede terminar "por ahora" con un gancho de historia.
- **Actualizaciones:** 1 zona nueva cada tanto. Además de repartir el trabajo, cada actualización es una excusa para que los jugadores vuelvan (y para avisar en el Discord del bot).

## 5. Bucle principal
1. En la aldea: comprar, mejorar, aceptar encargos, guardar en los cofres, descansar.
2. Bajar al comienzo de una zona alcanzada, o cruzar el portal del pergamino que quedó abierto.
3. Explorar el piso: pelear, resolver puzzles, juntar botín, buscar secretos. En cada descanso, elegir: seguir bajando o volver (con un pergamino, o a pie por las escaleras de subida).
4. Volver con todo (a pie, por el portal del jefe o con el pergamino) o morir: volvés a la aldea sin el botín de la bolsa y con menos oro.
5. Repetir, cada vez más fuerte y más abajo. Los pisos ya resueltos sirven para farmear.

## 6. Muerte y revivir
- **Si morís, volvés a la aldea** (despertás en tu casa):
  - Perdés **todo el botín de la bolsa** (objetos y materiales que llevabas encima).
  - Perdés **un porcentaje del oro** que llevás encima (el valor va en `data/economia.json`).
  - Perdés las bendiciones de la bajada.
  - **Conservás** el equipo puesto, el nivel, las mejoras de la herrería, las zonas alcanzadas, todo lo resuelto en la mazmorra y lo guardado en los cofres.
- **Cofres de guardado:** uno en tu casa y otro en la plaza de la aldea. Lo que está ahí (objetos, materiales y oro) nunca se pierde.
- **Revivir ahí mismo:** al morir, una vez por bajada, podés **pagar mucho oro** para levantarte en el lugar con **25% de la barra de vida**, sin perder nada. El costo crece con la profundidad. Es una decisión dolorosa, que es lo que la hace buena.
- **Vida:** barra de vida (no corazones), con buen diseño. Número visible al tocarla.

## 7. Combate y controles
- **Joystick** en la mitad izquierda de la pantalla.
- **Botón de ataque** (derecha, el más grande): apuntado automático al enemigo más cercano; el personaje se da vuelta y ataca. Mantenerlo apretado encadena ataques.
- **Botón de esquivar:** rodada corta con invulnerabilidad breve y tiempo de recarga.
- **Botón de objeto o habilidad:** bomba, gancho, hechizo, según lo equipado.
- **Opción "ataque automático"** en Opciones, para jugar relajado (ataca solo al quedarse quieto, como Archero).
- **Armas (cada una cambia el ataque, con animaciones LPC):**
  - **Espada:** golpe en arco, corto alcance (animación de corte).
  - **Lanza:** estocada en línea, más alcance (animación de estocada).
  - **Arco:** disparo a distancia, lento, perfora (animación de arco).
  - **Bastón:** proyectil mágico o magia en área (animación de hechizo).
  - **Shurikens:** lanzamiento rápido que rebota (arte a dibujar en estilo LPC).
- **Sensación de golpe:** destello blanco, retroceso, pausa mínima al impactar, sacudida leve y números de daño. Se usan en lugar de la animación de "recibir golpe", que en LPC solo mira hacia abajo.
- **Objetos de explorar y pelear (estilo Zelda):** bombas, gancho, linterna, botas de salto. Cada uno se encuentra en una zona y abre caminos en las siguientes; volver a zonas viejas con un objeto nuevo revela secretos.
- **Enemigos por arquetipo:** cargador, tirador, saltador, invocador, explosivo, escudado. Cada zona combina 4 o 5, con variantes de color y estadísticas.
- **Élites:** un enemigo normal más grande, con aura, un ataque especial y botín garantizado.
- **Jefes:** 2 o 3 fases, patrones legibles y un punto débil. Se presentan con retrato y nombre (como el Rey Baba de la demo).

## 8. Progresión

### Permanente (cuenta)
- **Nivel del personaje:** la experiencia se gana al matar enemigos y no se pierde al morir.
- **Puntos de estadística:** 3 por nivel, para repartir en:
  - **Fuerza:** daño.
  - **Vitalidad:** vida máxima y defensa.
  - **Agilidad:** velocidad de ataque y de movimiento.
  - **Suerte:** chance y daño crítico, calidad del botín.
  - Reiniciar el reparto en la aldea, pagando oro (el primero es gratis).
- **Equipo, 3 ranuras:** **Arma**, **Armadura** y **Amuleto**. Cada pieza tiene rareza (Común, Rara, Épica, Legendaria) y nivel de mejora (+0 a +10). El amuleto es donde viven los efectos especiales (más oro, revivir más barato, explotar al morir...).
- **Herrería (mejora segura):** sube el nivel de la pieza con oro + materiales de monstruos. A +5 y +10, la pieza gana un efecto especial (por ejemplo, shurikens que queman).
- **Hechicero (mejora con suerte):** encanta arma, armadura o amuleto pagando oro: un elemento (fuego, hielo, rayo) o un bonus (+daño, +crítico, +vida). Se puede volver a encantar para buscar un resultado mejor; cada intento cuesta más. Es el gran destino del oro durante todo el juego.
- **Inventario:** bolsa limitada en la caverna (ampliable) y dos **cofres de guardado** ilimitados, compartidos: uno en tu casa y otro en la plaza. Lo que está en un cofre nunca se pierde.
- **Objetos de explorar:** una vez encontrados, son tuyos para siempre.

### Temporal (bajada)
- **Bendiciones:** en cada piso hay un **altar** que ofrece elegir 1 de 3 bendiciones (más daño, rebote, vampirismo, escudo...). Duran **hasta que vuelvas a la aldea o mueras.**
- *Por qué mantenerlas:* hacen que cada bajada se juegue distinta, y le suman tensión a la decisión de volver: si volvés, perdés las bendiciones acumuladas; si seguís, arriesgás el botín.
- *Si después no te convence,* se sacan sin romper nada: el resto del juego funciona solo con la progresión permanente.

## 9. La aldea
| Lugar | Qué hace |
|---|---|
| Tu casa | Descansar (vida completa), guardar partida, cofre de guardado, más adelante decorarla. Al morir, despertás acá |
| Plaza | Cofre de la aldea (el mismo contenido que el de tu casa); ahí llegan los portales de vuelta |
| Tienda | Pociones, bombas, pergaminos de regreso; stock que rota |
| Herrería | Mejorar equipo (+1 a +10); más adelante, forjar piezas nuevas con materiales de jefes |
| Casa del hechicero | Encantar equipo con oro (elementos y bonus, se puede volver a encantar) |
| Casa del anciano | Historia, profecía y **encargos** |
| Tablero de pedidos | Encargos de otros aldeanos (aparecen a medida que avanzás) |
| Entrada de la caverna | Elegir desde el comienzo de qué zona bajar |

**Encargos del anciano y la aldea** (te pagan oro, materiales o equipo):
- De botín: "Traeme 10 gelatinas de baba".
- De hito: "Llegá al piso 10", "Vencé a un élite sin recibir daño".
- De exploración: "Encontrá la nota perdida de la zona 2".
- De historia: desbloquean NPCs nuevos y partes de la historia.

**La aldea cambia:** con cada zona completada vuelve algo de luz, se abre un local nuevo o llega un personaje nuevo.

## 10. Creación de personaje y apariencias
- Al empezar: elegir **chico o chica**, pelo, color de piel y ropa inicial, ponerle **nombre** y ver la vista previa.
- **Personaje por capas (paper doll):** cuerpo, cabeza, pelo, ropa, armadura y arma son capas separadas del generador LPC (un Sprite2D por capa, sincronizadas por un script, con un shader para cambiar colores), animadas en conjunto. El equipo que te ponés se ve en el personaje.
- **Licencias de personajes:** protagonista, NPCs y cosméticos solo con piezas CC0 u OGA-BY.
- **Apariencias (cosméticos):** cada prenda, peinado o accesorio LPC puede ser una apariencia desbloqueable o paga, sin dibujar nada nuevo.
- Las apariencias nunca cambian las estadísticas.
- **Créditos:** cada capa usada tiene autor y licencia en el CREDITS.csv del generador; el juego muestra todos los créditos.
- **Monstruos y tiles:** CC0, OGA-BY o packs comerciales verificados, con la licencia registrada pieza por pieza (`docs/arte-licencias.csv`). CC-BY-SA ya no se usa.

## 10b. Economía
- **Oro:** se gana en la caverna y en los encargos; se gasta en tienda, herrería y revivir.
- **Materiales:** sueltos de monstruos y jefes; se usan en la herrería y los encargos.
- **Monetización (más adelante, siempre amable):** cosméticos (trajes, mascotas que solo acompañan), pase de temporada con cosméticos y comodidades, y quitar anuncios. Nada que se pueda comprar debería hacerte ganar.

## 11. Técnico
- Godot 4, GDScript tipado, horizontal, resolución base **640×360** (tiles LPC de 32×32).
- **No arrancar de cero:**
  - Opcional, solo como referencia de código: proyecto de ejemplo de Ninja Adventure para Godot 4 (pixel-boy, CC0), para movimiento y tilemaps de vista desde arriba. https://github.com/pixel-boy/NinjaAdventure
  - Base de Pozo Profundo: guardado, audio, opciones, métricas, créditos con test, scripts de export, simulador.
  - Complementos con licencia libre: Dialogue Manager (Nathan Hoad, MIT) para diálogos con retrato; LimboAI (MIT) para la inteligencia de enemigos y jefes, si hace falta.
  - Regla: solo código con licencia explícita que permita uso comercial (MIT, CC0, Apache, etc.), conservando su archivo de licencia. Un repositorio sin licencia no se copia aunque sea público.
  - Regla de arte: antes de usar cualquier asset, revisar que su licencia no prohíba productos hechos con ayuda de IA (por ejemplo, Mana Seed lo prohíbe). "No usar para entrenar IA" no nos afecta.
- **Arte intercambiable:** sprites, tilesets y animaciones referenciados desde datos, para poder cambiar de pack más adelante (por ejemplo, a uno de 32×32 más detallado) sin reprogramar.
- **Datos en archivos:** enemigos, armas, objetos, bendiciones, zonas, encargos y diálogos en `data/`.
- **Traducciones:** todo texto visible con `tr()` y claves; planilla CSV con columnas `en` y `es`. Ningún texto escrito directo en el código.
- **Iluminación:** luces 2D de Godot, sombras, glow; normal maps generados para el tileset.
- **Guardado en la nube** desde temprano (lo aprendido con iPhone en Pozo Profundo).

## 12. Hoja de ruta
| Versión | Qué tiene | Para qué |
|---|---|---|
| v0.1 | Combate en 1 sala: jugador por capas, 3 enemigos, ataque con botón, esquivar | Que pelear se sienta bien |
| v0.2 | Piso generado con salas, puertas, oleadas, élite y escalera | Que explorar un piso sea divertido |
| v0.3 | Aldea mínima: casa, tienda y entrada; volver y bajar | El bucle completo |
| v0.4 | Nivel, equipo, inventario, baúl, muerte y revivir | La progresión |
| v0.5 | Zona 1 completa: 5 pisos, enemigos, jefe, portal | Primera porción "de verdad" |
| v0.6 | Herrería, encargos del anciano, historia inicial | La aldea viva |
| v0.7 | Zonas 2 y 3 + bombas y gancho | Contenido de lanzamiento |
| v0.8 | Pulido, traducción al español, guardado en la nube, testers | Prueba cerrada |
| 1.0 | Play Store | Lanzamiento |

Como con Pozo Profundo: web para probar rápido, testers con la familia y la comunidad del bot, y métricas desde el principio.

## 13. Preguntas abiertas
- Nombre definitivo del juego. (La aldea es la Hondonada y el monstruo, el Devorador de Luz.)
- Música: la de la aldea y la mazmorra es propia (`tools/arte/musica.js`); falta decidir si se compra o encarga la de los jefes y el giro.
- ¿Mascota que acompaña (en FATE era clave)? Podría pelear, llevar objetos o vender botín.
- ~~Identidad del encapuchado.~~ Resuelta en diseno/historia.md.
- Tamaño de los personajes en pantalla (zoom de la cámara). La resolución base ya está fijada (§11).
