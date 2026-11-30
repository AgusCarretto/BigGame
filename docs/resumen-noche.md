# Resumen: v0.2.1 y v0.3 (progresión)

Publicado en https://aguscarretto.itch.io/biggame (canal `html5`, versión 0.3.5). Las decisiones que tomé sin consultarte (33) están en [decisiones-v03.md](decisiones-v03.md). Las capturas, en [capturas-v03/](capturas-v03/). El resumen anterior de v0.2 está en el historial de git.

## Qué quedó hecho

### v0.2.1: los 5 pendientes de v0.2

- **Carteles:** cada lugar de la aldea tiene un cartel flotante ("Casa: descansar", "Pociones", "Mazmorra", "Coleccionista", "Herrería").
- **Escalera de los pisos:** redibujada, con marco de piedra y escalones que se angostan y oscurecen.
- **Música propia,** compuesta y sintetizada por código (`tools/arte/musica.js`):
  - aldea tranquila;
  - mazmorra oscura.

  Las dos son loops exactos.
- **Tienda:** dice cuánto oro falta ("Te faltan 12 de oro").
- **Bajada:** si ya volviste por un portal, la entrada te deja elegir entre el piso 1 y el siguiente al del último portal.

### v0.3: 5 de los 6 hitos

1. **Materiales y anciano:**
   - Los enemigos sueltan huesos, alas y gelatina, que trae el mismo imán que a las monedas.
   - El anciano coleccionista de la plaza los compra y paga hazañas: primer esqueleto, 10 murciélagos, 10 babas, 25 esqueletos, llegar a los pisos 2 y 4 y vencer al jefe.
2. **Inventario y equipo:**
   - Botón "Bolsa" con ranuras de arma y armadura, objetos con sus números, materiales, pociones y oro. Tocar un objeto lo equipa.
   - El daño del arma se suma a cada tajo; la defensa de la armadura se resta a cada golpe.
3. **Herrero:**
   - Herrería nueva con luz de fragua, humo, yunque y el herrero.
   - Mejora arma y armadura de +1 a +5 con oro y materiales, y dice qué falta.
   - La espada mejorada toma un tinte dorado que late y un destello que la recorre, y el jugador lleva una luz suave.
4. **Nivel de cuenta:**
   - Experiencia por enemigo vencido y barra celeste en el HUD.
   - Cada nivel da 2 puntos para vida, fuerza o velocidad, que se reparten en la Bolsa.
   - Al subir hay festejo: columna de luz, anillos, chispas, campana, cartel y vida llena.
5. **Mini-jefe en el piso 5:** el Rey Esqueleto.
   - Es el doble de grande y tiene barra de vida propia arriba.
   - Tres ataques con aviso rojo en el piso: tajo amplio, golpe al piso y embestida.
   - Se enoja con poca vida.
   - Al vencerlo suelta un cofre con la espada ósea.

**Tests:** 21, todos verdes en la última corrida completa. `tests/cycle_test.gd` recorre el juego entero en 64 checks:
- aldea;
- 5 pisos, con el jefe y su cofre en el 5;
- portal;
- anciano;
- herrero;
- tienda;
- casa;
- morir;
- guardado.

## Qué no quedó o quedó a medias

- **Hito 6, creación de personaje:** hecho después, en la otra PC (ver abajo).
- **Probado en un celular real:** no. Solo con tests y capturas en la PC.
- **Armadura:** mejorarla no cambia la ropa del personaje; solo el número.
- **Brillo de la espada:** con el personaje quieto se nota poco, porque casi no se ve la hoja. En los tajos sí se ve.
- **Tests inestables:** resuelto en la otra PC. Era `boss_test`, por una suposición del test y por un error real de las salidas (decisión 40 de [decisiones-v03.md](decisiones-v03.md)). Tres corridas seguidas de `run_tests.ps1 -All` dentro de un mismo comando anduvieron bien.
- **Herramienta de capturas:** `tools/screenshot.gd`, con los modos de ejemplo (`bolsa`, `anciano`, `herrero`, `brillo`, `nivel`), guarda en la partida local. En esta PC la partida quedó con objetos de prueba, por ejemplo dos espadas óseas. En el celu no pasa.

## Qué probar primero en el celu

1. **La aldea:** música, carteles, la herrería con su humo y el anciano. ¿Se lee todo en pantalla chica?
2. **Una bajada:**
   - ¿se ven y se juntan bien los materiales?
   - ¿la barra de experiencia y el festejo al subir de nivel se sienten bien?
3. **Volver y gastar:** vender al anciano y cobrar hazañas, mejorar la espada con el herrero (¿se nota el brillo en los tajos?) y repartir puntos en la Bolsa.
4. **El Rey Esqueleto (piso 5, o desde Menú → 5):**
   - ¿los avisos se entienden a tiempo y se pueden esquivar con el dash?
   - ¿es demasiado difícil o demasiado fácil?
5. **La Bolsa en el celu:** ¿los botones son cómodos para el dedo?

## Para seguir en la otra PC

1. `git clone https://github.com/AgusCarretto/BigGame` y abrir con **Godot 4.7.2**. La primera vez importa todo solo.
   - `tools/find_godot.ps1` busca el ejecutable de Godot. Si en esa PC está en otro lado, hay que ajustarlo.
2. **`assets_src/` no está en GitHub:**
   - **Para jugar, testear y publicar no hace falta:** todo lo importado está en `assets/`.
   - **Para importar arte LPC nuevo sí hace falta,** por ejemplo para la creación de personaje, que necesita piezas nuevas del generador. Copiá `assets_src/` de esta PC o volvé a bajar las fuentes.
   - `importar.js` además lee algunos sonidos de `../pozo-profundo`.
3. **Comandos:**
   - **Tests:** `powershell -File tools/run_tests.ps1 -All`
   - **Arte propio:** se regenera con `node tools/arte/propio.js`, `node tools/arte/iconos.js` y `node tools/arte/musica.js`.
   - **Publicar:** instalar butler, hacer `butler login` una vez y después `powershell -File tools/publish_itch.ps1`.
4. **Dónde está cada cosa:**
   - **Balance:**
     - `data/progresion.json`: materiales, hazañas, objetos, herrería y experiencia;
     - `data/enemies.json`: incluye al jefe (`boss`);
     - `data/economia.json`: precios, oro y pisos.
   - **Textos:** `i18n/textos.csv`.
   - **Lógica de la partida:** `game/progress.gd`.

## Hito 6, creación de personaje (hecho en la otra PC)

- Al empezar sin personaje, antes de la aldea: chico o chica, nombre y color de piel, pelo y ropa, con el personaje girando en un pedestal. Tocarlo prueba la espada, y hay un botón "Al azar". Las partidas viejas también la ven una vez.
- Solo piezas OGA-BY 3.0; la chica tiene todas las animaciones de combate.
- Se guarda en la partida (`personaje`), y el nombre aparece en el HUD.
- Capturas: [creacion-chica.png](capturas-v03/creacion-chica.png) y [creacion-chico.png](capturas-v03/creacion-chico.png).
- Decisiones: 41 en [decisiones-v03.md](decisiones-v03.md).
- **Para probar en el celu:**
  - ¿se leen los textos y se tocan bien las muestras de color?
  - ¿el campo de nombre abre el teclado (en la web, con el cuadro del navegador)?
