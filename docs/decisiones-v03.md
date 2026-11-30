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