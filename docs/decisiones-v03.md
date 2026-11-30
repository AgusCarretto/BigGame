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