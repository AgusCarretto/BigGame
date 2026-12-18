# Biblia de la historia

**Documento interno: tiene el giro final.** No se muestra a testers ni se copia en textos del juego. Reemplaza al §3 del GDD (el encapuchado y los guardianes corrompidos).

❓ = algo que quiero que confirmes.

---

## 1. La regla del giro

El mejor amigo del protagonista, **Simón**, es el antagonista secreto. El jugador no tiene que sospecharlo nunca.

- **Simón es gris, no una víctima.** Te quiere de verdad y además te guarda un rencor que nunca dijo. Sabe que liberar al Devorador es peligroso y lo hace igual. Las dos cosas son ciertas.
- **Durante el juego no se nota nada de eso.** Es querible, ayuda de verdad y tiene momentos lindos. El rencor se entiende solo después del giro (§9).
- **Simón nunca miente.** Dice verdades y calla dos cosas: lo que sabe de los sellos y lo que siente. Al revisar cualquier diálogo suyo después del giro, tiene que seguir siendo verdad.
- **Simón ayuda de verdad:** la brújula, la caña, consejos sobre enemigos que sirven, secretos compartidos. Si lo sacaras del juego, el jugador estaría peor.
- **Simón nunca:**
  - se pone nervioso, cambia de tema, mira para otro lado o sonríe raro;
  - desaparece en momentos clave o aparece en la mazmorra donde no corresponde;
  - pregunta por los sellos o sabe algo que no debería;
  - tiene una escena "a solas";
  - se queja de que te festejen, se compara con vos o te dice "el elegido" (siempre te llama por tu nombre);
  - dice que su mamá desapareció la noche en que naciste, ni nada que una las dos cosas;
  - se pone serio, se queda callado o se va cuando el pueblo te celebra.
- **Las únicas pistas** son frases de Don Elías (§7), que suenan a consejos de viejo. Más dos pistas del mundo que nadie va a leer así: los ruidos de la noche que se apagan y las noches que se alargan (§6).
- **Pistas falsas:** la Encapuchada (§4) se lleva la sospecha. Ella sí parece mala.

**Dos pruebas para cada escena con Simón:**
1. "Si un jugador desconfiado lee esto sabiendo que hay un traidor, ¿lo señala a Simón?"
2. "¿Esta escena deja ver que Simón está resentido, celoso o dolido con el protagonista?"

Si alguna respuesta es sí, la escena se reescribe.

## 2. La leyenda (lo que sabe todo el mundo)

Hace trescientos años, diez viajeros llegaron a la Hondonada huyendo de una ciudad que se había quedado sin luz. Encontraron, bajo la colina, al **Devorador de Luz**: algo que se come la luz y las voces de lo que toca. Los Diez lo encerraron bajo tierra con sellos, fundaron la aldea encima y, cuando terminaron, "se fueron a descansar". Nadie sabe dónde están enterrados.

La gente lo resume así, y se lo cuenta a los chicos:

> *El mal va a volver. Cuando se parta la piedra, va a nacer un elegido que va a salvar al mundo.*

**Canon de los sellos (R3.11a, opción A):** son **diez sellos abajo, uno por fundador**. A la piedra de la boca nadie la llama sello: es "la piedra" (la que cerraba la cueva). Recién la página arrancada (§3, §10) revela que también lo era: **el undécimo, el de Amparo**. Hasta esa página, ningún texto del juego (Elías, la profecía, diálogos, diario, objetivos, carteles, prólogo) llama sello a la piedra ni deja contar once sellos; las lecturas de la mazmorra cuentan once personas, no once sellos. Lo controla `tests/canon_test.gd`.

Hace diecisiete años, en **la noche sin luz**, se apagaron a la vez todos los faroles, el fuego de las casas y hasta las estrellas, durante una hora. A la mañana, la piedra de la boca de la mazmorra estaba partida al medio. Esa noche nació el protagonista y murió su mamá.

- Desde entonces suben bichos de la cueva y la aldea se acostumbró a convivir con ellos.
- **Cada año, en el cumpleaños del protagonista,** la aldea festeja la **Vuelta de la Luz**: faroles en la plaza, música y torta. Se festeja que la luz volvió y que nació el elegido.
- De Alma, la mamá de Simón, la gente solo recuerda que "se perdió en la cueva cuando Simón era bebé". Nadie une la fecha con la noche sin luz. En el cementerio tiene una piedra sin nombre y sin fecha.

## 3. La verdad (lo que pasó de verdad)

- **Los sellos son los Diez.** No se fueron a descansar: cada fundador bajó a un nivel de la cueva y se ató con un juramento a un sello. Trescientos años después siguen ahí, deformados por el tiempo y la oscuridad: son **los jefes** de cada zona. Atacan a cualquiera que se acerque, porque esa es la promesa: que no pase nadie.
- **Los Diez eran once.** Amparo, la menor, era casi una nena, y nadie la contó: no está en el altar del bosque ni en la cuenta de la leyenda. Ella se ató a **la piedra de la boca**, que también era un sello (el undécimo, aunque nadie la llama así), y la guardaba desde afuera. Solo aparece en dos lugares: en la página arrancada (que nombra a los once) y en el mural de la cascada, como una figura chica fuera de la ronda (§6).
  - En la mazmorra hay indicios, no su nombre (lecturas, `docs/decisiones-r3.8.md`): la zona 1 dice que eran once y, desde el piso 3, que uno era un chico. Su renglón en la lista del piso 1 lo raspó uno de los Diez, por culpa (cuál, sin definir). La zona 2 sigue con otra pregunta: cómo se llamaba. La historia se reparte entre las zonas: ninguna da todo.
- **La noche sin luz:**
  - La mamá del protagonista, Lucía, tenía un parto muy difícil. Alma, herbolaria y su mejor amiga, bajó a la cueva a buscar una raíz que crece en la oscuridad.
  - Ahí abajo, la voz del Devorador le ofreció salvar a su amiga si rompía la piedra. Alma la rompió.
  - El Devorador se la tragó (su cuerpo y su voz), la luz del valle se apagó una hora y Lucía murió igual, dando a luz.
- **Quién lo sabe:** solo Fermín sabía que Alma bajó por Lucía. Se lo contó a Simón a los diez años y le hizo prometer que nunca te lo diría, "para que no cargue con eso". Simón cumplió. Es verdad que lo hizo por esa promesa, y también es verdad que le convenía.
- **Amparo**, al partirse la piedra, perdió la voz y quedó atada a la cueva como una sombra encapuchada. Intenta frenar al elegido, pero no puede hablar.
- **El Devorador** necesita que caigan los once sellos (los diez de abajo y la piedra de la boca, que nadie sabe que es uno), y después que una mano de la Hondonada abra la Puerta del Fondo. No puede hacer nada de eso solo. La profecía es real y no miente: describe lo que va a pasar, no lo que conviene.
- **El Libro de los Diez:** Don Elías tiene el único ejemplar, heredado de generaciones. Le falta una página desde siempre, o eso cree él.
  - La arrancó Simón a los doce años, cuando la voz se lo pidió.
  - La página nombra a los once, dice que los guardianes son los sellos y que la piedra de la boca también era uno (el undécimo, el de Amparo), dibuja la sala de la Puerta del Fondo y cómo se abre, y cuenta **qué le hizo el Devorador a la ciudad de los Diez**: no quedó nadie.
  - La página es de hace trescientos años: no dice qué fue de Amparo después. Simón no sabe que la Encapuchada es ella.
  - Simón la leyó. Sabe lo que puede pasar.

## 4. Personajes

### El protagonista
- Chico o chica, 17 años, nombre elegido (por defecto, Kay). Lo crio Doña Inés y lo cuidó toda la aldea.
- Bueno, terco, algo distraído. No habla mucho: el jugador elige entre dos respuestas en momentos puntuales, siempre de tono. No cambian la historia hasta el final.
- Lo único que sabe de su mamá es su nombre, **Lucía**, y que le gustaba el lago.

### Simón
- 18 años, mejor amigo desde siempre. Casi un hermano: cuando eran chicos, dormían en la casa del otro.
- **Oficio:** aprendiz de cartógrafo y pescador. Dibuja mapas de la aldea, del bosque y del lago. De la mazmorra solo conoce la entrada y la sala de las babas: bajó una vez con Leo, a los once, a escondidas, y no volvió a bajar.
- **Cómo es:** gracioso, cálido, generoso, un poco payaso. Cuida a Leo como a un hermano menor. Tiene paciencia infinita para enseñar.
- **Su herida:** su mamá desapareció cuando él tenía un año. No se acuerda de ella; solo le quedan tres cosas: su brújula, una frase ("lo que el lago se lleva, el lago lo devuelve") y que lo llamaba "pescadito" (según Fermín).
- **Su rencor (nunca dicho):**
  - Su mamá desapareció la noche en que naciste, tratando de salvar a la tuya.
  - Él creció viendo a la aldea adorarte: Elías preparándote, los regalos, la fiesta de la Vuelta de la Luz cada año, en la misma fecha en que él perdió a su mamá. A ella le tocó una piedra sin nombre, y a Fermín, mirar el lago todas las tardes.
  - No te culpa con la cabeza: sabe que eras un bebé. Te culpa igual, en un lugar que no mira. Y se odia un poco por eso, que es otra razón para callarlo.
  - Desde chico organiza tu fiesta de cumpleaños. Nadie en la aldea lo hace con más ganas.
- **Su motivación:**
  - Desde los doce, de noche, oye la voz de su mamá en el fondo del pozo de la plaza. La voz (el Devorador, que usa la voz de Alma) le promete que cuando caigan los sellos ella va a volver.
  - Leyó la página arrancada y sabe que el Devorador vació la ciudad de los Diez. **Lo hace igual.** Se dice que va a poder pararlo, que la voz no lo va a engañar, que un poco de oscuridad es un precio justo para un pueblo que se olvidó de su mamá.
  - Te ayuda a sobrevivir a cada jefe porque te necesita vivo, y también porque te quiere. Ni él sabe separar las dos cosas.
- **Lo que hace mal, concretamente:** arrancó la página, nunca te dijo lo que sabía y, al final, abre la Puerta del Fondo.
- **Su frase:** "Vamos que se puede."
- **Lo que siembra sin saberlo:** su mamá lo llamaba "pescadito". Al final, la voz del Devorador lo llama "hijo". Ahí entiende que no es ella, duda y sigue igual.

### Don Elías
- 74 años, el sabio de la aldea y guardián del Libro de los Diez. Viudo de Marta.
- Conoce la profecía desde chico y la cree. Por eso te prepara: él es el que te manda a bajar y el que dice que "los que velan abajo caerán ante su mano" se refiere a los jefes. Es honesto y se equivoca de buena fe.
- Habla con frases del Libro sin darse cuenta: las leyó tantas veces que ya son su manera de hablar. Esas son las pistas (§7). Después del giro, las reconoce y se derrumba.
- Cálido, irónico, le gustan las palomas y las estrellas. Le habla a Marta en el cementerio.

### Otros
| Personaje | Quién es | Para qué está en la historia |
|---|---|---|
| **Alma** | mamá de Simón, herbolaria; partió la piedra de la boca | el origen de todo; su voz es la del Devorador |
| **Lucía** | mamá del protagonista; murió en la noche sin luz | la vida que Alma quiso salvar |
| **Fermín** | carpintero, papá de Simón | ternura; arregla cosas para vos; guarda el secreto de Alma y no sabe nada de lo demás |
| **Doña Inés** | te crio | el hogar; te reta cuando volvés herido |
| **Marta** | esposa de Elías, ya fallecida | las frases de Elías sobre el duelo |
| **Rosa, Bruno, Leo, Clara, Julián, Tomás, Ramiro, Marga** | la aldea | la vida que se pone en juego; Leo (14 años) admira al protagonista y a Simón |
| **La Encapuchada (Amparo)** | la undécima de los Diez, la que no contaron; guardiana de la piedra de la boca (el undécimo sello, sin que nadie lo sepa), sin voz | pista falsa: aparece antes de cada jefe, levanta barreras y huye; parece la que despierta a los monstruos |
| **El Devorador de Luz** | lo que está abajo | casi no se ve hasta el final: es una ausencia de luz con voces prestadas |

## 5. Los Diez y los sellos por zona

Cada jefe es un fundador. El jugador los conoce solo por el nombre de monstruo hasta el final. Al morir, cada uno dice una frase corta que suena a lamento de villano y es, en realidad, la última palabra de alguien que cumplió su promesa.

| Zona | Jefe (nombre de monstruo) | Fundador | Última frase |
|---|---|---|---|
| 1 Cuevas | **El Rey Esqueleto** | Osorio, el Escudero | "…el juramento… ¿quién va a velar ahora…?" |
| 2 Bosque subterráneo | **La Madre Raíz** | Hiedra, la Jardinera | "Crecí… tanto… para taparlo…" |
| 3 Ruinas | **El Coloso** | Tadeo, el Constructor | "Todavía… no estaba terminado…" |
| 4 Lago oculto | **La Serpiente del Espejo** | Nerea, la Barquera | "El agua… ya no lo va a frenar…" |
| 5 Desierto enterrado | **El Rey Momia** | Ciro, el Escriba | "Leé… lo que falta…" (deja una tablilla rota, ver abajo) |
| 6 Pueblo abandonado | **La Dama Velada** | Benigna, la Curandera | "No… lo dejes entrar… a tu casa…" |
| 7 Cristal | **El Prisma** | Vidal, el Vidriero | "Tanta luz… y tanta sombra atrás tuyo…" |
| 8 Castillo hundido | **El Caballero Hueco** | Gualterio, el Caballero | "Trescientos años… de guardia… y vos…" |
| 9 Magma | **La Forja Viva** | Brasa, la Herrera | "Se apaga… el último fuego…" |
| 10 Abismo | **El Primero** | Aurelio, el que los guio | "Elegido… mirá… quién está detrás tuyo." (y ahí empieza el giro) |

- **La tablilla de Ciro (zona 5)** dice, borrosa: "*…y quien abra la puerta será quien la guarde…*". Se lee como una frase sobre el elegido. En realidad anuncia el final (§10).
- **Lo que ve el jugador al vencer a cada jefe (siempre bueno):** se abre el portal, la aldea festeja, llega un NPC o un local nuevo, Bruno tiene materiales nuevos.
- **Lo que pasa de verdad (casi invisible):** ver §6.

## 6. Pistas del mundo (no son de Simón)

1. **Los ruidos de la noche.** Al empezar, de noche se oyen golpes lejanos desde la cueva; Clara lo comenta. Son los guardianes peleando contra lo que intenta subir. Al vencer al jefe de cada zona, los ruidos de **esa** zona se apagan, y la aldea lo vive como un alivio ("¡ni un ruido!"). Después de la zona 10 hay silencio total.
2. **Las noches más largas.** Con cada sello roto, la noche dura 24 minutos más del juego: 10 sellos × 24 min = 4 h, así que pasa de 9 h a 13 h al final. Lo comenta Tomás como cosa del clima ("este año los días se acortan temprano"). Lo maneja `data/dia.json`.
3. **El mural de la cascada** (secreto 1 de la región): diez figuras en ronda alrededor de una luz, con las manos juntas. Cada figura tiene un objeto que coincide con su jefe (el escudo de Osorio, la regadera de Hiedra…). Afuera de la ronda hay una figura chica, de espaldas, mirando hacia afuera: Amparo. Es imposible de leer así antes del final; después, se puede volver a mirarlo. Se deja en la primera partida (decidido el 2026-11-30): si alguien une las figuras con los jefes, descubre lo de los fundadores, no lo de Simón.

## 7. Las frases de Don Elías, en orden

Cada una aparece en un momento donde suena a consejo de viejo. **Ninguna menciona a Simón, la amistad, sus dichos ni su familia.**

| # | Cuándo | Lo que dice | Cómo suena en el momento | Qué se entiende después |
|---|---|---|---|---|
| 1 | Día 1, cuando cuenta la leyenda de los Diez | "Una promesa no se rompe de golpe. Se rompe de a una palabra." | reflexión sobre cómo la aldea olvidó a los fundadores | cada jefe es una palabra de la promesa; vos la vas rompiendo |
| 2 | Al volver del piso 1, si le contás de las puertas cerradas | "Las puertas que más cuestan no están para que no pases. Están para que no pase otro." | las trabas de la mazmorra te protegen | los jefes no te frenan a vos: frenan al Devorador |
| 3 | Misión "La flor de luna", después del jefe de la zona 1 | "Marta roncaba como un oso. El día que dejó de roncar aprendí lo que vale un ruido en la noche." | anécdota tierna sobre su esposa | los ruidos que se apagaron eran el guardián que dejó de pelear |
| 4 | Zona 2, en su colmenar | "Las cosas que mejor se cuidan son las que nadie sabe que alguien está cuidando." | humildad, abejas | los fundadores cuidaban la aldea sin que nadie lo supiera |
| 5 | Zona 3, cuando Fermín termina el puente | "Lo que se construye para durar no se construye para uno, sino para los que vienen." | elogio a Fermín | los Diez se ataron a los sellos por los que iban a nacer |
| 6 | Zona 4, mirando el lago desde la colina | "Mirá el agua: todo lo de arriba está abajo, dado vuelta, y parece lo mismo. Hay libros que se leen así." | un viejo que se pone poético con el reflejo | la profecía se leyó al revés: el elegido no protege los sellos, los rompe |
| 7 | Zona 5, con el libro abierto | "Leí este libro toda mi vida y cada año dice otra cosa. El libro no cambió." | la edad cambia cómo leemos | leyó lo que quería leer; y además le faltaba una página |
| 8 | Zona 6, en el cementerio | "Los que extrañan oyen voces. Yo oigo a Marta todas las tardes. Pero los muertos no piden nada, y eso me deja tranquilo." | duelo, ternura | la voz que le pide cosas a Simón no es de una muerta |
| 9 | Zona 7, mirando las estrellas | "Toda luz tira una sombra. Cuanto más cerca estás de la luz, más larga la sombra que dejás atrás." | advertencia sobre la fama del elegido | cuanto más te celebraban, más crecía el rencor de quien caminaba detrás tuyo |
| 10 | Zona 8, sobre un juramento de Bruno | "Los juramentos se cumplen hasta después de muertos. Por eso hay que tener cuidado con lo que uno jura." | consejo sobre las promesas | los guardianes cumplen muertos; y hay promesas de silencio que pesan diecisiete años |
| 11 | Zona 9, en la fragua | "No hay fuego que dé calor sin quemar algo. Preguntá siempre qué se está quemando." | sabiduría de herrero | cada victoria quemaba un sello |
| 12 | Antes de bajar a la zona 10 | "Cuando llegues al fondo, acordate de que elegís vos. No la profecía. No yo. Nadie." | despedida | la última línea de la profecía: el mundo será lo que el elegido elija (perdonar o no, §10) |

Después del giro, Elías abre el Libro y encuentra las doce frases, una por página: estaban todas escritas ahí.

## 8. Los momentos lindos de Simón

Uno o dos por zona. Ninguno deja ver el rencor: son lindos porque, en ese momento, Simón te quiere.

| Zona | Momento |
|---|---|
| 1 | Te regala la brújula de su mamá en la boca de la mazmorra ("Nunca la usé. Me da miedo perderme sin ella. Llevala vos"). |
| 1 | Te enseña a pescar en el muelle y te cuenta que su mamá le decía "pescadito". |
| 2 | Las marcas de tiza: encuentran juntos el estanque que buscaba de chico. Se ríe de su letra de nene. |
| 2 | **La nota de Alma** (secreto 4, se abre con el gancho). La escena salta apenas abrís el cofre de la isla, a cualquier hora: Simón te vio cruzar desde el muelle y llega nadando. Lee la nota ("Para Simón, cuando aprenda a nadar") sentado bajo el sauce. Llora. Vos elegís abrazarlo o quedarte al lado. Después, mirando el agua: "Lo que el lago se lleva, el lago lo devuelve. Tenía razón." |
| 3 | Te dibuja un mapa de la aldea "para que no te pierdas volviendo", con un dibujito tuyo en tu casa. |
| 4 | Le enseña a nadar a Leo en la orilla; Leo se hunde, Simón se tira vestido. |
| 5 | **La Vuelta de la Luz:** tu cumpleaños. Simón organiza todo: cuelga los faroles, convence a Marga de hacer la torta (sale torcida) y da el discurso, que es un desastre gracioso. Es el que más se ríe. |
| 6 | Volvés muy herido: Simón te lleva a lo de Inés y se queda toda la noche. Inés lo reta a él también. |
| 7 | **Estrellas fugaces.** Simón te despierta tirando piedritas a la ventana, como el día 1, y te lleva al muelle con Leo. Se tiran en las tablas a mirar el cielo. Simón inventa constelaciones: "Esa es el Viejo Bigotes. Esa es Leo roncando. Esa sos vos esquivando para el mismo lado." Leo se duerme primero; Simón, después. Vos elegís taparlos con tu abrigo o quedarte mirando. |
| 8 | Fermín se lastima en el taller; Simón termina el bote del papá para que Fermín lo vea en el agua. |
| 9 | La noche antes de la última bajada, en el muelle: "Ojalá que cuando esto termine podamos pescar al Viejo Bigotes. Vos y yo." (Es un deseo, no una promesa: Simón no promete lo que sabe que no va a cumplir. El Viejo Bigotes no se puede sacar hasta después del final, ver mundo.md §10.) |

## 9. El rencor: cómo se esconde y cómo se relee

### Relecturas (lo que cambia después del giro)

| Escena | Antes del giro | Después del giro |
|---|---|---|
| "Si es para retarte, digo que fue mi culpa. Como siempre." (§11.2) | chiste de amigo | toda la vida cargó con lo tuyo |
| La brújula: "Siempre señala lo importante" (§11.4) | regalo tierno | señalaba los sellos; y era lo único que le quedaba de su mamá |
| "Tenía tanto miedo de que no volvieras" (§11.11) | cariño | te necesitaba vivo; y además te quiere: las dos cosas |
| El brindis "¡Por {nombre}, que bajó y volvió!" (§11.11) | orgullo | el pueblo te celebra otra vez, y él es el que levanta el vaso; su mamá bajó y no volvió |
| "Lo que el lago se lleva, el lago lo devuelve. Tenía razón." (§8, zona 2) | la nota que apareció en la isla | ya creía que su mamá iba a volver |
| "Esa sos vos esquivando para el mismo lado." (§8, zona 7) | una broma | en la pelea final te espera de ese lado |
| La Vuelta de la Luz (zona 5) | tu cumpleaños, el momento más lindo | organizó durante años la fiesta del día en que perdió a su mamá |
| Nunca te llama "elegido" | cercanía | nunca pudo decirlo |

### Revisión de las escenas escritas

Revisé cada escena anterior al giro con las dos pruebas del §1:

- **Prólogo, despertar, leyenda, puertas, Rey Esqueleto (§11.1–11.3, 11.6, 11.10):** Simón no aparece o solo hace chistes y acompaña. Sin rencor.
- **Brújula y primer regreso (§11.4–11.5):** generosidad y consejos útiles. Sin rencor.
- **Pesca (§11.7):** habla de su mamá con ternura, sin fecha ni relación con la noche sin luz. Sin rencor.
- **La Encapuchada (§11.8):** especula como cualquiera. Sin rencor.
- **Nota y fiesta (§11.9, 11.11):** ánimo, festejo y miedo a perderte. Sin rencor.
- **Momentos lindos (§8):** cambié el de la zona 9 (era una promesa; ahora es un deseo) y el de la zona 5 (ahora es la Vuelta de la Luz, que solo pesa después). La nota de Alma pasó a la zona 2 (salta al encontrarla) y la zona 7 tiene las estrellas fugaces: ninguna de las dos tiene a nadie celebrándote.
- **Frases de Elías (§7):** la 6 ya no usa el dicho del lago; la 9 y la 10 tocan el rencor solo en su lectura posterior.

**Revisión de "Simón nunca miente" (2026-11-30).** Cosas que lo hacían mentir sin querer, ya corregidas:
- El dibujo "S y {nombre} estuvieron acá" estaba en una sala secreta del piso 1, más allá de "la segunda sala" que Simón dice conocer. Ahora está en el árbol hueco (mundo.md §7, secreto 2), su escondite de chicos.
- El dibujo en tiza de la entrada del piso 1 es de Simón y Leo (una "S" y una "L"), no de Simón y vos.
- Simón dibujaba "los primeros pisos" de la mazmorra: ahora solo conoce la entrada y la sala de las babas (§4).
- En la pelea final, la sala la conoce por la página arrancada, no por sus mapas (§10).
- El brindis decía "que bajó donde nadie baja", y Simón y Leo habían bajado. Ahora es "que bajó y volvió".
- El Viejo Bigotes se podía pescar antes del deseo de la zona 9. Ahora corta la línea hasta después del final.

Regla para escribir lo que falta: Simón puede hablar de su mamá con cariño, pero **nunca** en la misma escena en que alguien te celebra.

## 10. El giro, la pelea y el final

### El giro (zona 10, al vencer a El Primero)

1. El Primero, al morir, dice: "Elegido… mirá… quién está detrás tuyo."
2. El jugador se da vuelta. Es Simón. Bajó por el túnel del pozo de la plaza: el jugador lo conoce hasta la Cisterna (secreto 5), pero un tiro sigue bajando, más hondo de lo que se puede explorar. Es la primera vez que Simón baja por ahí. Tiene la página arrancada en la mano.
3. Simón no cambia de cara ni de voz. Habla igual que siempre, tranquilo:
   - "No te mentí nunca. Ni una vez. Fijate."
   - "Los jefes eran los sellos. Estaba en esta página. La arranqué yo, a los doce."
   - "Los rompiste vos. Yo solo no te dije."
   - "Mi mamá bajó la noche que naciste. Bajó por la tuya. No volvió."
   - "A la mañana, el pueblo festejaba que había nacido el elegido. Diecisiete años festejando. A ella le pusieron una piedra sin nombre."
   - "Sé lo que hay ahí abajo. Lo leí. Sé lo que le hizo a la ciudad de los Diez. Lo hago igual."
4. Simón apoya la mano en la Puerta del Fondo. Desde adentro sube la voz de Alma: "Hijo. Viniste."
5. Simón se queda quieto. Largo silencio. "…Ella me decía pescadito."
6. **Duda.** El jugador elige: "Simón, pará." / quedarse callado.
   - Simón: "Ya sé que no es ella." Pausa. "Pero llegué hasta acá. Si paro ahora, ¿para qué fue todo?"
7. Empuja la puerta. Se empieza a abrir, despacio. Se da vuelta hacia vos y saca la espada de madera con la que entrenaban de chicos, que ahora tiene una hoja de verdad. "No te quiero lastimar. Pero no me vas a frenar."

### La pelea contra Simón

Simón pelea con lo que sabe de vos. No es más fuerte que el jugador, es más **listo**: lo conoce desde los cuatro años. La puerta se abre durante toda la pelea, de fondo.

1. **"Te conozco."**
   - Esquiva el tercer golpe del combo (lo ve venir) y contraataca.
   - Si esquivás dos veces seguidas para el mismo lado, te espera ahí.
   - Si mantenés apretado el ataque, se aleja justo fuera del alcance.
   - "Siempre esquivás para el mismo lado. Desde los ocho." / "El tercero lo tirás largo. Siempre."
2. **"Conozco el lugar."** La sala tiene palancas y placas que estaban dibujadas en la página arrancada; Simón la estudió seis años:
   - cierra rejas que parten la sala y apaga braseros;
   - tira bombas ("Rosa también me vende a mí");
   - te engancha con la línea de pescar y te arrastra hacia él.
3. **"La sombra."** La puerta ya está casi abierta y el Devorador le presta oscuridad:
   - la sala se oscurece y Simón ataca desde la sombra;
   - para verlo hay que prender los braseros con la espada en llamas, lo que se aprendió en el piso 1;
   - a media vida toma una poción de Rosa.
- Simón nunca insulta, nunca grita y nunca hace trampa con nadie más (Leo, Fermín). Habla poco, triste y tranquilo.
- Al perder cae de rodillas. No muere. La puerta ya está abierta.

### El Devorador

Sube el Devorador de Luz: una ausencia con forma, que habla con las voces de todo lo que se tragó (Alma, gente de la ciudad de los Diez). Pelea final. Simón no ayuda ni estorba: mira desde el piso. Al final, el Devorador queda empujado contra la puerta, que no se puede cerrar sin un guardián.

### La culpa del protagonista

El giro tiene dos culpas, no una. Simón sabía y calló; el protagonista no sabía y rompió los diez sellos con su espada: mató a diez personas que cumplían su promesa. El eje del final es ese: **vos lo hiciste sin saber, él sabiendo.** Ninguno de los dos queda limpio.

- En el giro, Simón lo dice sin crueldad, porque es verdad: "Los rompiste vos. Yo solo no te dije."
- Antes de elegir, alrededor de la Puerta del Fondo hay diez marcas apagadas, una por cada jefe. Al acercarse, se oyen una por una las últimas frases de los jefes (§5), bajito. No acusan: es lo último que dijeron.
- Los dos finales tratan esa culpa (abajo), y en los dos el protagonista hace algo por los once.

### El final (con elección)

La tablilla de Ciro lo decía: "quien abra la puerta será quien la guarde". Simón la abrió. El jugador elige:

- **Perdonarlo** (redención):
  - El protagonista: "Los rompimos entre los dos."
  - Simón: "No me lo merezco." Pausa. "Me quedo yo. Y no porque lo diga la tablilla: porque quiero."
  - Entra por su propia voluntad, y la puerta se cierra con él como guardián, como hicieron los Diez.
  - **Epílogo:** las noches vuelven a acortarse. De noche, en la aldea, se oyen otra vez golpes lejanos desde la cueva. Elías sonríe: "Ahora sé qué eran los ruidos."
  - Por pedido del protagonista, la piedra del cementerio tiene nombre: *Alma*. La fiesta de la Vuelta de la Luz pasa a ser también la de ella.
  - Pescás con Fermín en el muelle, con la brújula. Pica el Viejo Bigotes.
- **No perdonarlo:**
  - El protagonista no dice nada.
  - Simón: "Está bien. Me lo gané."
  - La puerta lo arrastra adentro contra su voluntad y el sello se cierra sobre él: es un prisionero, no un guardián.
  - **Epílogo:** la oscuridad queda contenida, pero las noches siguen largas. De la cueva no sale ningún ruido.
  - Elías: "Una promesa que no se elige no es una promesa. Es una celda."
  - La piedra de Alma sigue sin nombre. Fermín mira el lago todas las tardes.
- **En los dos finales:**
  - Al cerrarse la puerta, la Encapuchada recupera la voz un momento: "Éramos once. A mí no me contaron." Y se deshace.
  - Elías lee la página arrancada y encuentra once nombres, y que la piedra también era un sello: "Siempre contamos diez." Después abre el Libro y encuentra sus doce frases (§7).
    - Candidata para esta escena (de R3.8): "Uno cuenta lo que le enseñaron a contar." En la zona 1 Elías no acepta que fueran once (§11.12); acá, con la página en la mano, lo entiende.
  - Por pedido del protagonista, el altar del bosque suma los once nombres y, para Amparo, una vela chica aparte, afuera de la ronda, como en el mural.
  - **Las salas de los diez jefes quedan con un farol prendido**, que el protagonista bajó a dejar. Elías: "Yo te mandé a bajar. Esto lo cargamos los dos." En el final con perdón lo dice abrazándolo; en el otro, mirando las velas del altar.
- El modo "después del final" del GDD sale de cualquiera de los dos. Las noches largas del final sin perdón son solo ambiente: la dificultad no cambia (decidido el 2026-11-30).

### Lanzamiento con las zonas 1 a 3

El giro no se revela. El cierre de la zona 3 es un gancho: la Encapuchada aparece frente al jugador por primera vez sin huir, le toma la mano, le deja algo (un pedazo de la piedra de la boca) y se disuelve. Elías no entiende qué es. "Continuará."

## 11. Diálogos clave de la zona 1

Formato: **Quién:** texto. `{nombre}` es el nombre del jugador; `{o/a}` marca las palabras que cambian si es chica. Cada línea va como clave en `i18n/textos.csv` (por ejemplo `STORY_Z1_01`).

### 11.1 Prólogo (antes de crear el personaje)

Cinco cuadros ilustrados (assets/prologo/, provisorios), de 7 a 8 s cada uno, con voz en off y subtítulos (data/prologo.json; guion en i18n/textos.csv, claves PROLOGUE_<plano>_<frase>). 40 s como máximo con el logo del final. Lo que se sacó del guion anterior (la profecía, "el primer sello", "el mal va a volver", los viajeros de la ciudad sin luz) y dónde se cuenta: docs/decisiones-r3.10.md, R3.10b. Desde R3.11a el plano 4 dice "la piedra que cerraba la cueva", no "el sello de piedra" (canon de los sellos, §2).

**Easter egg de Amparo:** en el cuadro 1 hay **once** viajeros, aunque el texto dice "diez". Es a propósito (§3: los Diez eran once) y no se corrige. Quien lo note antes del final tiene la primera pista de que alguien no fue contado.

> *Hace trescientos años, los Diez bajaron a esta cueva. Abajo había algo que se come la luz.*
> *Lo encerraron con sellos de piedra y juraron que nunca saldría. Encima fundaron la aldea.*
> *La aldea creció. De los Diez quedó una historia para contar junto al fuego.*
> *Hace diecisiete años, en la noche sin luz, la piedra que cerraba la cueva se partió.*
> *Esa noche naciste vos. Y allá abajo, algo se está despertando.*

### 11.2 El despertar (tu casa, día 1)

> *(Golpes en la ventana.)*
> **Simón:** ¡{nombre}! Dormilón{/a}. Te estoy tirando piedritas hace diez minutos.
> **Simón:** Don Elías te está buscando. Puso la cara que pone cuando va a decir algo importante. La de las cejas.
> **Simón:** Dale, te acompaño. Si es para retarte, digo que fue mi culpa. Como siempre.

### 11.3 La leyenda (casa de Don Elías)

> **Elías:** Sentate. No, ahí no, que está el gato. Ahí.
> **Elías:** Diecisiete años. Te vi nacer, ¿sabías? Bueno, te vi llorar. Nacer lo hiciste solo{/a}.
> **Elías:** Este libro lo escribieron los Diez. Lo cuido yo, como lo cuidó mi abuelo. Le falta una página. Siempre le faltó.
> **Elías:** Dice que cuando se parta la piedra de la boca va a nacer quien baje donde nadie baja. Y que **los que velan abajo** van a caer ante su mano.
> **Elías:** La piedra se partió la noche que naciste. Los bichos que suben de la cueva no paran. Y los grandes, los que mandan allá abajo, son cada vez más fuertes.
> **Elías:** No te voy a pedir que bajes. Te voy a pedir que pienses si querés.
> **Elías:** *(cerrando el libro)* Una promesa no se rompe de golpe, ¿sabés? Se rompe de a una palabra. Así se olvidó la aldea de los Diez: de a poquito.
> *(Respuesta del jugador: "Voy a bajar." / "¿Y si no soy yo?")*
> **Elías** (si dudás): Puede que no seas vos. Pero alguien tiene que ir a fijarse, y vos sos el{/la} que más ganas tiene. Se te nota.

### 11.4 La brújula (boca de la mazmorra, primera bajada)

> **Simón:** Bueno. Acá es.
> **Simón:** Yo bajé hasta la segunda sala con Leo una vez. Yo tenía once y él siete. Salí corriendo cuando vi una baba. Leo no, Leo le tiró una piedra.
> **Simón:** Tomá. *(te da la brújula)* Era de mi mamá. Papá dice que nunca se perdía con ella.
> **Simón:** Yo nunca la usé. Me da miedo perderme aunque la tenga. Llevala vos: si la aguja señala algo, andá para ahí. Siempre señala lo importante.
> **Simón:** Y volvé, eh. Que me debés una pesca.
> *(Obtenés: Brújula de Alma.)*

### 11.5 El primer regreso (boca de la mazmorra, al volver del piso 1)

> **Simón:** ¡Volviste! Traje dos manzanas por si volvías. Si no volvías me las iba a comer las dos, igual.
> **Simón:** Contame todo. ¿Las babas hacen ruido cuando las pisás? Siempre quise saber.
> **Simón:** Los esqueletos se cubren cuando les pegás de frente. Probá rodearlos y pegarles de costado. Eso me lo enseñó Ramiro, que se lo enseñó un aventurero que pasó hace años.

### 11.6 Las puertas (casa de Don Elías, después del piso 1)

> **Elías:** ¿Puertas cerradas? ¿Rejas que se abren con palancas? Ajá. Los Diez eran gente prolija.
> **Elías:** Las puertas que más cuestan no están ahí para que no pases, ¿eh? Están para que no pase otro.

### 11.7 La pesca (muelle, la primera tarde libre)

> **Simón:** Vení, que hoy pican. Esta caña era mía cuando era chico; ahora es tuya. Es de bambú, no te rías.
> *(Tutorial de pesca.)*
> **Simón:** ¡Eso! Mirá qué lindo. Es una mojarra, pero es tu mojarra.
> **Simón:** Mi mamá pescaba acá. Papá dice que me sentaba en sus rodillas y me decía "pescadito". No me acuerdo de nada, pero me gusta que me lo cuente.
> **Simón:** Ella decía que lo que el lago se lleva, el lago lo devuelve. Papá todavía viene a mirar el agua a veces.
> *(Silencio corto. El corcho se mueve.)*
> **Simón:** ¡Tirá, tirá! ¡Ay, se fue! Bueno, mañana.

### 11.7b El dash (piso 3, al vencer al Gusano de Roca; R3.7c)

Cierra la semilla de 11.5: el aventurero que le enseñó a Ramiro pasó por las minas. No dice quién era ni adelanta nada del giro.

> *(Al pie de la pared, entre las piedras que dejó el gusano, asoma una mochila vieja, aplastada, con unas botas gastadas adentro. Al lado, clavada en la pared, hay una nota con letra apurada.)*
> **La nota:** "Esa mochila es mía. El gusano se quedó con mis botas, no con mis piernas. Un paso largo justo cuando viene el golpe, y lo atravesás."
> *(Aprendés el dash. Tres marcas en el piso para probarlo.)*

**Canon del aventurero (2026-12-16):**
- Las notas de "letra apurada" de la mazmorra (`data/lecturas.json`, pisos 2 a 5) y la nota de la mochila son de la misma persona: **el aventurero que le enseñó a Ramiro** (§11.5).
- Bajó varias veces, en los últimos diecisiete años (antes la boca estaba sellada). Perdió la mochila escapando del Gusano; volvió en otra bajada, clavó la nota al lado de la mochila y siguió hasta el piso 5 ("Hasta acá llegué").
- Qué fue de él queda abierto.
- **Las notas no son de Alma.** Alma bajó una sola vez, la noche sin luz, y el Devorador se la tragó esa misma noche (§3). Además su letra aparece en la nota del lago (zona 2): si fuera la misma letra, uniría su desaparición con la mazmorra (§1).

### 11.8 La Encapuchada (piso 4, antes de la sala de la llave grande)

> *(Una figura con capucha, de espaldas, al fondo de la sala. Al acercarte, levanta una mano: se cierran las rejas y aparecen esqueletos. Desaparece.)*

Al volver a la aldea:

> **Simón:** ¿Una encapuchada? ¿Y te cerró las rejas?
> **Simón:** Elías siempre dijo que algo despertó a los de abajo. Ojalá no sea ella. Ojalá sea solo una loca que vive en la cueva. *(Pausa.)* No, no me convence tampoco.

### 11.9 Antes del jefe (piso 5, frente a la puerta grande)

> *(En la mochila, entre las manzanas que Simón te metió antes de salir, hay un papelito doblado.)*
> **Nota de Simón:** "Si estás leyendo esto, estás por entrar a algo grande. Vamos que se puede. Te guardo la caña. — S."

### 11.10 El Rey Esqueleto

Al entrar:
> **Rey Esqueleto:** *(voz hueca, lenta)* Nadie… pasa.

Al morir:
> **Rey Esqueleto:** …el juramento… ¿quién… va a velar… ahora…?
> *(Se apaga una luz en el fondo de la sala. Se abre el portal.)*

### 11.11 La vuelta (posada El Farol, esa noche)

> *(Fiesta. Bruno canta mal. Leo imita al Rey Esqueleto con una olla en la cabeza.)*
> **Clara:** ¿Escuchan? Ni un ruido de la cueva. ¡Por fin una noche tranquila!
> **Simón:** *(levantando el vaso)* ¡Por {nombre}, que bajó y volvió!
> **Simón:** *(más tarde, afuera, bajito)* Tenía tanto miedo de que no volvieras. No le digas a nadie.
> **Elías** (al día siguiente, en el cementerio, durante "La flor de luna"): Marta roncaba como un oso, ¿sabés? El día que dejó de roncar aprendí lo que vale un ruido en la noche.

### 11.12 Los once (casa de Don Elías, con las trece lecturas de la zona 1 y el Rey vencido; R3.8)

Una sola vez. Elías no sabe más que lo que le contás, y no lo acepta: el hilo sigue en la zona 2 ("¿cómo se llamaba el once?"), y él lo entiende recién con la página arrancada (§10).

> *(Le contás a Don Elías lo que leíste abajo: la lista, las raciones, los ganchos, las manos.)*
> **Elías:** ¿Once? No. El libro dice diez, y lo leí mil veces. La piedra vieja engaña.
> *(Apoya la mano en la tapa del libro. No lo abre.)*
