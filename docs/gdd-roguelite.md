# Documento de diseño — Roguelite de aldea y mazmorra

Título provisorio: **Underlight** (alternativas: *Sealbound*, *Lumen Hollow*, *The Last Lantern*, *Emberdeep*). Verificar que no exista otro juego con el mismo nombre en Play Store.
Idioma del juego: inglés primero, español después (traducciones preparadas desde el día 1).
Arte: ecosistema **LPC (Liberated Pixel Cup)**, gratis, con créditos obligatorios (CC-BY-SA, OGA-BY, CC-BY, CC0; nada solo GPL). Personajes por capas con el generador LPC. Motor: Godot 4, en horizontal, para celular.

---

**Género:** RPG de acción y aventura en la línea de FATE, con mazmorras generadas y elementos de roguelite.

## 1. La idea en una línea
Un chico de la profecía baja piso por piso a una mazmorra bajo su aldea para volver a sellar a un monstruo legendario. Entre bajada y bajada vuelve a la aldea a mejorar su equipo, cumplir encargos y descubrir la historia.

## 2. Pilares (lo que nunca se negocia)
1. **Combate que se siente bien en el celu:** joystick, botón de ataque con apuntado automático, esquivar y un botón de objeto. Cada golpe lo das vos.
2. **"¿Sigo bajando o vuelvo?":** cada bajada es una apuesta. Seguir da más botín; morir te hace perder lo que llevás encima.
3. **La aldea crece con vos:** cada vuelta trae algo nuevo (un NPC, una mejora, un pedazo de historia).
4. **Explorar paga:** cada piso tiene secretos, paredes para volar y alguna sorpresa rara.
5. **Luminoso:** aunque sea una mazmorra, nunca es oscuro ni deprimente. Luces cálidas, colores vivos.

## 3. Historia (borrador para pulir)
- **La aldea:** *Lumen Hollow*, construida sobre la entrada de una caverna. Hace 300 años, los fundadores sellaron ahí abajo al **Devorador de Luz** (*The Hollow King*, nombre a definir), un monstruo que se alimenta de la luz del mundo.
- **El sello:** 10 **Piedras Selladoras**, una en el corazón de cada zona de la caverna, mantienen al monstruo dormido. Cada piedra tiene un **guardián**.
- **La crisis:** las piedras empezaron a apagarse. Algo corrompió a los guardianes, y del fondo suben criaturas que antes no existían. La luz de la aldea se debilita (se ve: los faroles parpadean más con cada zona que falta).
- **El protagonista:** un chico o chica de la aldea (el jugador elige y le pone nombre; por defecto, Kay), nacido la noche en que la primera piedra se apagó, como dice la profecía. El anciano lo sabe desde siempre y lo prepara.
- **El misterio:** una figura encapuchada aparece cada tanto en la caverna, siempre un paso adelante, rompiendo sellos. ¿Quién es y por qué lo hace? (Ideas para el final: un fundador que nunca murió, un aldeano que todos creen desaparecido, o alguien cercano al protagonista.)
- **Cómo se cuenta:** diálogos cortos con retrato (a armar a partir de los personajes LPC), notas escondidas en la caverna y cambios visibles en la aldea. Nada de cinemáticas largas: en el celu la gente quiere jugar.
- **Final:** en el piso 50, el Devorador de Luz. Al vencerlo, la aldea se ilumina por completo y se abre un modo "después del final" (pisos infinitos o dificultad mayor).

## 4. Estructura del mundo

### La caverna
- **50 pisos, en 10 zonas de 5 pisos.** Cada zona tiene su bioma, sus enemigos y su música.
- **Cada piso termina con un enemigo élite** (más fuerte, con un ataque especial y buen botín).
- **Cada 5 pisos, un jefe grande:** el guardián de la Piedra Selladora de esa zona. 10 jefes + el Devorador de Luz.
  - *Por qué no un jefe por piso:* 50 jefes es una montaña de trabajo, y si todo es jefe, nada se siente especial. El élite de cada piso da el pico de tensión; el jefe de zona, el evento.
- **Portal:** vencer al jefe de una zona activa un portal de ida y vuelta a la aldea. Después podés empezar cualquier bajada desde el último portal activado.
- **Pisos:** mapas de salas conectadas (estilo mazmorra de Zelda), generados con plantillas a mano + variación al azar. Incluyen:
  - salas de combate con oleadas, de tesoro, de descanso (fuente que cura) y tienda ambulante (rara);
  - paredes agrietadas (bombas), puzzles cortos (bloques, interruptores, orbes) y salas secretas;
  - easter eggs raros: un NPC perdido, un cofre burlón, una sala de otro juego, mensajes del encapuchado.
- **Bajar al siguiente piso:** escalera que aparece al limpiar la sala del élite. En ese momento, la decisión: **bajar** o **volver a la aldea con lo juntado**. Volver solo se puede desde el portal o con un objeto de regreso (pergamino, caro y escaso).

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
1. En la aldea: comprar, mejorar, aceptar encargos, descansar.
2. Bajar desde el último portal.
3. Explorar el piso: pelear, juntar botín, buscar secretos. Al limpiar cada piso, elegir: bajar o volver.
4. Volver con todo (si saliste por portal o pergamino) o morir y perder lo de la bajada.
5. Repetir, cada vez más fuerte y más abajo.

## 6. Muerte y revivir
- **Si morís:**
  - Perdés **todo el botín de la bajada** (objetos y materiales que llevabas encima y no guardaste).
  - Perdés **una parte del oro** que llevabas (por ejemplo, 50%).
  - **Conservás** lo permanente: nivel, equipo puesto, mejoras de la herrería, portales activados, lo guardado en el baúl de tu casa.
- **Revivir:** al morir, una vez por bajada, podés **pagar una suma grande de oro** para levantarte con **25% de la barra de vida**. El costo sube con la profundidad. Es una decisión dolorosa, que es lo que la hace buena.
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
- **Inventario:** mochila limitada en la caverna (ampliable) y **baúl** ilimitado en tu casa. Lo que está en el baúl nunca se pierde.
- **Objetos de explorar:** una vez encontrados, son tuyos para siempre.

### Temporal (bajada)
- **Bendiciones:** en cada piso hay un **altar** que ofrece elegir 1 de 3 bendiciones (más daño, rebote, vampirismo, escudo...). Duran **hasta que vuelvas a la aldea o mueras.**
- *Por qué mantenerlas:* hacen que cada bajada se juegue distinta, y le suman tensión a la decisión de volver: si volvés, perdés las bendiciones acumuladas; si seguís, arriesgás el botín.
- *Si después no te convence,* se sacan sin romper nada: el resto del juego funciona solo con la progresión permanente.

## 9. La aldea
| Lugar | Qué hace |
|---|---|
| Tu casa | Descansar (vida completa), guardar partida, baúl, más adelante decorarla |
| Tienda | Pociones, bombas, pergaminos de regreso; stock que rota |
| Herrería | Mejorar equipo (+1 a +10); más adelante, forjar piezas nuevas con materiales de jefes |
| Casa del hechicero | Encantar equipo con oro (elementos y bonus, se puede volver a encantar) |
| Casa del anciano | Historia, profecía y **encargos** |
| Tablero de pedidos | Encargos de otros aldeanos (aparecen a medida que avanzás) |
| Entrada de la caverna | Elegir desde qué portal bajar |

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
- **Monstruos y tiles:** pueden ser CC-BY-SA si no hay alternativa, con la licencia registrada pieza por pieza para poder reemplazarlas (por ejemplo, para iOS).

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
- Nombre definitivo del juego, de la aldea y del monstruo.
- Música y sonido: falta elegir (OpenGameArt CC0, como en Pozo Profundo).
- ¿Mascota que acompaña (en FATE era clave)? Podría pelear, llevar objetos o vender botín.
- Identidad del encapuchado.
- Tamaño de los personajes en pantalla (zoom de la cámara). La resolución base ya está fijada (§11).
