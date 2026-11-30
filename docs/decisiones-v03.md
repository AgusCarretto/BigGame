# Decisiones de v0.2.1 y v0.3, tomadas sin consultar

Trabajo autónomo desde el 2026-11-30. Cada decisión dice qué elegí y por qué; cualquiera se puede cambiar.

## v0.2.1: los 5 pendientes de v0.2

1. **Qué eran "los 5 puntos":** los tomé como los 5 pendientes de la lista "qué no quedó" de `resumen-noche.md`, sin contar probar en el celular, que no puedo hacer yo:
   - carteles de interacción;
   - escalera;
   - música;
   - texto de la tienda;
   - bajar desde el último portal.
2. **Carteles:** en vez de un botón "hablar", cada lugar tiene un cartel flotante con su nombre ("Casa: descansar", "Pociones", "Mazmorra"). Se sigue activando al pisar la zona, que en el celu es lo más simple. Así no hace falta un botón más en pantalla.
3. **Escalera:** la redibujé (sigue siendo arte propio). Tiene un marco de bloques de piedra con junta, paredes laterales en sombra y 5 escalones que se angostan y oscurecen, cada uno con su borde iluminado.
4. **Música:** no encontré música CC0 ya bajada (Pozo no tiene), así que la compuse y sinteticé por código con `tools/arte/musica.js`. Es arte propio.
   - **Aldea:** tranquila, en Re mayor, 42 s.
   - **Mazmorra:** oscura, en La menor, con bordón y eco, 29 s.
   - Las dos son loops exactos: el eco que pasa el final se suma al principio. Van en WAV comprimido con QOA y con loop en la importación.
5. **Tienda:** en vez de "No te alcanza el oro", dice "Te faltan N de oro".
6. **Bajar desde el último portal:** se guarda el piso más hondo desde el que volviste por el portal (`portal` en el guardado).
   - Si hay uno, la entrada abre un cartel con dos opciones: Piso 1 o el piso siguiente al del último portal. Nunca pasa del último piso.
   - Morir no lo borra.
   - El cartel es genérico (`ChoicePanel`) y lo van a usar también el anciano y el herrero.
## v0.3, hito 1: materiales y anciano

7. **Materiales:**
   - El esqueleto suelta huesos (70%), el murciélago alas (60%) y la baba gelatina (65%).
   - Saltan y los trae el mismo imán que a las monedas, pero no giran: se mecen.
   - Como el oro, los de la bajada se guardan al volver por el portal y se pierden al morir.
   - Los valores están en `data/progresion.json`.
8. **Íconos:** hueso, ala, gelatina, espadas, armadura, cofre y yunque son arte propio (`tools/arte/iconos.js`).
9. **Anciano coleccionista:**
   - Está en la plaza, a la izquierda de la fuente, con un hueso flotando y el cartel "Coleccionista". Es un personaje del generador LPC con piezas aptas: cabeza de anciano, barba blanca, capa.
   - Al pisar delante suyo se abre su cartel: cuántos materiales tenés y a cuánto los paga, un botón "Vender X" por tipo y "Cobrar hazañas".
   - Vende por tipo y no todo junto, porque el herrero también va a pedir materiales.
10. **Hazañas:**
    - primer esqueleto: 15;
    - 10 murciélagos: 30;
    - 10 babas: 30;
    - 25 esqueletos: 60;
    - llegar al piso 2: 20;
    - llegar al piso 4: 60.

    Solo cuentan los enemigos de la mazmorra; los de la sala de pruebas reaparecen y se podrían farmear. Se cobran una sola vez.
11. **Guardado:** se suman materiales, enemigos vencidos por tipo y hazañas cobradas.
## v0.3, hito 2: inventario y equipo

12. **Ranuras:** arma y armadura; el amuleto queda para después, como pediste. Se empieza con la espada corta y el jubón de cuero puestos.
    - **Espada corta:** daño +0, +4 por nivel.
    - **Jubón:** defensa +0, +2 por nivel.
    - Sin mejoras no suman nada, así el balance de v0.2 queda igual.
13. **Cómo cuentan:**
    - El daño del arma se suma a cada tajo del combo.
    - La defensa se resta a cada golpe que recibís, con un mínimo de 1.
    - Los valores están en `data/progresion.json` (`objetos`).
14. **Pantalla de inventario:** botón "Bolsa" arriba a la derecha, al lado de "Menú". Pausa el juego.
    - **Izquierda:** lo que tenés puesto, con ícono grande, nombre (+N en dorado si está mejorado) y su número.
    - **Derecha:** la bolsa en dos columnas de botones grandes. Tocar un objeto lo equipa.
    - **Abajo:** materiales, pociones y oro.
    - Se puede abrir también en la mazmorra; el juego queda en pausa.
15. **Lo que no cambia:** la armadura no cambia la ropa del personaje. El arma se va a ver distinta con las mejoras (hito 3).
16. **Cartel del anciano:** para que entre en el celular, cada botón dice cuánto vendés ("Vender 7 huesos (+35 de oro)"), en vez de listar las cantidades aparte.
## v0.3, hito 3: herrero

17. **Herrería:** edificio nuevo entre la casa y la tienda. Tiene fachada clara con techo rojo, una luz de fragua naranja que titila saliendo por la puerta y humo que sube del techo.
    - Para hacerle lugar saqué dos árboles y moví a la tendera frente a su tienda.
    - El herrero (generador LPC: delantal, barba, cabeza rapada; todo apto) está en la plaza con un yunque al lado (arte propio) y una espada flotando.
18. **Mejoras:** +1 a +5 para lo que tenés puesto, arma o armadura. Cada nivel cuesta oro y materiales (`data/progresion.json`, `herreria`):
    - el arma pide sobre todo huesos;
    - la armadura pide sobre todo gelatina;
    - las alas se piden en los niveles altos.

    Si no alcanza, el botón queda gris y debajo dice qué falta ("Te faltan 1 huesos").
19. **Se ve en el juego:**
    - La espada mejorada toma un tinte dorado que late, con un destello que recorre la hoja; cuanto más nivel, más fuerte.
    - El jugador lleva una luz chica del color del arma, que en la mazmorra se nota como un resplandor.
    - La espada ósea del jefe tiene su propio color violeta aunque no esté mejorada.
    - Probé un contorno brillante, pero ensuciaba el cuerpo cuando la espada pasa por delante, y lo saqué.
20. **Sonido:** al mejorar suena un golpe de metal (Kenney Impact, CC0, ya estaba en Pozo).
## v0.3, hito 4: nivel de cuenta

21. **Experiencia:** por cada enemigo vencido en la mazmorra, con un 20% más por cada piso pasando el 1.
    - Por enemigo: esqueleto 12, murciélago 5, baba 7, jefe 150.
    - La sala de pruebas no da experiencia: sus enemigos reaparecen.
    - La experiencia no se pierde al morir; el nivel es de la cuenta.
22. **Curva:** para pasar del nivel N al N+1 hacen falta 40 × 1,35^(N-1) (40, 54, 73, 98…). Cada nivel da 2 puntos.
23. **Atributos:** cada uno tiene un tope de 10 puntos. Todo está en `data/progresion.json` (`experiencia`).
    - **Vida:** +8 de vida máxima por punto.
    - **Fuerza:** +5% de daño por punto, sobre el daño del tajo más el del arma.
    - **Velocidad:** +2,5% de velocidad al caminar por punto.
24. **Dónde se reparten:** en la Bolsa, debajo de lo puesto, con un botón "+" por atributo. El botón "Bolsa" se pone dorado y dice "+N" mientras haya puntos sin repartir.
25. **HUD:** barra fina celeste de experiencia debajo de la vida y "Nv N" al lado del número de vida. Al subir, la barra destella.
26. **Festejo:**
    - columna de luz dorada que sube desde el jugador, dos anillos que se abren en el piso, chispas y una luz dorada alrededor;
    - el personaje destella en blanco;
    - suena una campana (Kenney Impact, CC0);
    - cartel "¡Nivel N! Tenés X puntos para repartir en la Bolsa";
    - la vida se llena.
## v0.3, hito 5: mini-jefe en el piso 5

27. **El Rey Esqueleto:**
    - Es el esqueleto del generador al doble de tamaño. El doble entero mantiene el pixel nítido; 1,5× deformaba los píxeles. Tiene un tono lila apenas frío para distinguirlo.
    - 900 de vida, casi no retrocede al recibir golpes.
    - Está solo en una sala grande con 4 columnas y antorchas.
    - Al entrar al piso aparece el aviso "El Rey Esqueleto te espera…".
28. **Tres ataques**, cada uno con un aviso rojo en el piso que se va llenando hasta el golpe, más el cuerpo teñido de rojo:
    - **Tajo amplio:** abanico de 150° delante. Aviso de 0,8 s, daño 22.
    - **Golpe al piso:** círculo alrededor. Aviso de 1,05 s, daño 28; sacude la cámara y levanta polvo.
    - **Embestida:** franja hacia el jugador. Aviso de 0,85 s; mientras avisa sigue apuntando, pero cada vez más lento, así que se puede esquivar de costado. Después corre por la franja, daño 20.
    - No repite el mismo ataque tres veces seguidas.
    - Con menos de la mitad de vida se enoja: avisa y se mueve un 30% más rápido, y su barra se pone naranja.
    - Todos los números están en `data/enemies.json` (`boss`).
29. **Barra de vida del jefe:** arriba al centro, con su nombre, franja clara que baja de a poco y marco dorado. Aparece con fundido y se va al vencerlo.
30. **Cofre:**
    - Al vencerlo cae un cofre con rebote y brillo. Al tocarlo se abre, sale la espada ósea flotando con chispas y aparece el cartel "¡Conseguiste: Espada ósea! Ponétela desde la Bolsa".
    - **Espada ósea:** daño +10, +5 por nivel, con brillo violeta propio.
    - Las veces siguientes el cofre trae 2 pociones, para que no se dupliquen espadas.
31. **Premios por vencerlo:** oro 80–120, 150 de experiencia y la hazaña "Vencer al Rey Esqueleto" (+150 con el anciano).
32. **Pisos:** ahora son 5. El piso 4 tiene escalera al 5, y el 5 solo tiene el portal de vuelta.
33. **Arreglo de paso:** las monedas y materiales caían donde el enemigo había aparecido y no donde murió. Ahora caen donde muere.
## Otra PC: entorno, fuentes de arte y creación de personaje (2026-11-30)

34. **`assets_src` de la otra PC:** la copia traída (`assets_src_otra`) tenía todo lo de la de esta PC más 62 archivos (`revised/` de ElizaWy, `bat-evert/`, vistas previas de la baba y `links.txt` actualizado), con el generador en el mismo commit. Quedó como `assets_src/`. La vieja no la borré: la moví a `../assets_src_vieja`, fuera del repo.
35. **Tests en una PC nueva:** fallaban los 21 porque Godot nunca había importado el proyecto (no había `.godot/`). Con `godot --headless --path . --import` pasan. Lo anoté en CLAUDE.md.
36. **butler:** instalé la 15.32.0 de la URL del CLAUDE.md en `%LOCALAPPDATA%\butler` y verifiqué la firma (itch corp.).
37. **Publicar "al terminar cada punto":** publico cuando el juego cambia. Los puntos del entorno y de `bajar_fuentes.ps1` no tocan el juego, así que no subo una versión igual a la anterior.
38. **`bajar_fuentes.ps1`:**
    - El manifiesto (repositorios con su commit y archivos con su sha256) vive en `docs/arte-fuentes.md` y el script lo lee de ahí, para que haya una sola lista.
    - OpenGameArt sí deja bajar los archivos directos; el documento decía que no. Tres zips tienen otro nombre en el servidor (`Atlas_0.zip`, `dungeon_0.zip`, `ItemsAndEffects_0.zip`); los que se llaman igual que los nuestros son otros archivos. Los sha256 coinciden con los de antes.
    - La lista de ElizaWy del documento tenía 33 archivos; la carpeta real tiene 59 (se sumaron los de la aldea). El manifiesto lista los 59.
    - Bajar todo a un temporal, verificar y recién ahí mover; si lo bajado no coincide, no se usa.
    - No borra archivos de más, no recrea `_previews/` (las genera `generar.js`) ni `links.txt` (lo reemplaza el manifiesto), y no mueve de commit un generador con cambios locales.
39. **`importar.js` en otra PC:** acá Pozo Profundo está en `../Pozo Profundo` y no en `../pozo-profundo`. Si no encuentra el origen de una fuente o un sonido, usa la copia que ya está en el repo (son los mismos archivos), en vez de cortarse.
40. **Test intermitente: era `boss_test`, y una de las dos causas era un error del juego.** Las tres corridas completas seguidas pasaron, así que corrí 12 veces cada test que depende del azar: `boss_test` falló 4 de 12. Godot cambia la semilla del azar en cada arranque, y en el test había dos problemas:
    - **"Al terminar el aviso, si seguís cerca, pega" (error del test):** el jugador aparece lejos y el jefe, que ya lo ve, a veces elige una embestida (2% por cuadro) antes de que el test lo ponga al lado. La embestida va en línea y pega más tarde, así que al jugador parado a 30 px de costado no le pegaba a tiempo. Ahora el test lo mantiene al lado hasta que empieza el aviso de un ataque de cerca.
    - **"Deja un cofre" y "se abre el portal" (error del juego):** el jugador terminaba en la aldea. Godot avisa `body_entered` un paso de física después de detectar la superposición. Si el jugador tocaba el portal cerrado y el portal se abría antes del paso siguiente, el aviso llegaba con el portal ya abierto y contaba como entrada. En el test pasaba seguido, porque el vaivén lleva al jugador justo encima del portal (está 160 px debajo del jefe). En el juego pasaba al pisar una salida cerrada justo en el cuadro en que moría el último enemigo, aunque el código decía que pararse encima al abrirse no cuenta.
    - **Arreglo:** `RoomExit` ya no usa `body_entered`. En cada paso de física mira si los pies del jugador tocan la salida (`Shape2D.collide` con las posiciones de ese momento), y cuenta solo el paso de afuera a adentro con la salida abierta. Al abrirse anota si el jugador ya estaba encima. `tests/exits_test.gd` reproduce el caso: con el código viejo falla, con el nuevo pasa.
    - Después del arreglo: `boss_test` y `exits_test` 25 veces cada uno y `cycle_test` 6 veces, sin fallas. No agregué reintentos ni esperas.
41. **Creación de personaje:**
    - **Piezas:** la chica usa las mismas que el chico en versión femenina (cuerpo, cabeza, cara, camisa de manga larga, pantalón, botas y espada), con cola de caballo (`hair_ponytail2`). Todas son OGA-BY 3.0 y tienen todas las animaciones de combate. Pantalón y no pollera, porque es para pelear.
    - **No se elige peinado:** el pedido era cuerpo, nombre y colores. Cada cuerpo tiene un peinado.
    - **Colores:**
      - piel: 7 tonos humanos del generador;
      - pelo: 8 (negro, castaño oscuro, castaño, castaño claro, rubio, colorado, blanco y azul);
      - ropa: 8.
      La ropa cambia solo la camisa; pantalón y botas quedan marrones. Al cambiar de chico a chica se conservan los colores.
    - **Pantalla:** antes de la aldea, de fondo oscuro con un halo cálido. A la izquierda, el personaje en un pedestal a escala ×3, caminando en el lugar y girando un cuarto de vuelta cada 0,9 s; tocarlo hace un tajo. A la derecha, una fila por cosa, con botones de 30 px como mínimo y letra de 14 a 18 (unos 9 pt en un celular común). Botón "Al azar" para cuerpo y colores.
    - **Nombre:** hasta 12 letras, sin saltos de línea ni espacios de más. Si queda vacío, "Aventurero" o "Aventurera". En la web el campo abre el cuadro del navegador, porque el teclado del celular no aparece con el de Godot. Se ve en el HUD, antes del lugar ("Agus · Piso 3"), y al confirmar aparece "¡Bienvenida, Agus!".
    - **Partidas de antes del hito 6:** como no tienen personaje, al abrirlas se pide crearlo, una vez. El resto de la partida no cambia.
    - **Tests:** la creación no se abre en los tests headless (`Main.ask_for_hero`, igual que Save no guarda en headless), para no tener que cerrarla en todos; `creation_test.gd` la prende.
