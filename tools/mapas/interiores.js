// Arma data/rooms/interiores.json: los interiores de la aldea (game/world/interior.gd).
//   node tools/mapas/interiores.js
// Posiciones en tiles: x al centro del mueble, y en su base. La pared de atrás ocupa las filas 0 a 2 (su pie es y = 3).
// m(recorte, pieza, x, y, extras): hit = choque [ancho, fondo]; pared = colgado; piso = chato; luz; cuadros (animado);
// dibujo = hecho por código (Props.drawing); alzado = px que la pieza se dibuja por encima de su punto de orden (lo que
// va apoyado sobre otro mueble: se ordena desde la base del de abajo, así tapa al jugador solo si el de abajo lo tapa).
// Nada de pie usa `z`: rompe el orden por profundidad (lo dibuja encima del jugador aunque esté adelante).
const fs = require('fs'), path = require('path');
const ROOT = path.resolve(__dirname, '../..');
// Choque por defecto de las piezas que siempre van de pie en el piso (se pisa con `hit` en extra).
const HIT = {
  'macetas_int/helecho': [22, 10], 'macetas_int/flores': [22, 10], 'macetas_int/arbolito': [18, 10],
  'canastas/canasta': [20, 10], 'carbon/pila': [100, 18], 'escalera_mano/escalera': [40, 10],
  'herr_carpintero/sierra': [24, 8],
};
const m = (recorte, pieza, x, y, extra = {}) =>
  Object.assign({ recorte, pieza, en: [x, y] }, HIT[`${recorte}/${pieza}`] ? { hit: HIT[`${recorte}/${pieza}`] } : {}, extra);
const dib = (dibujo, x, y, extra = {}) => Object.assign({ dibujo, en: [x, y] }, extra);
const luz = (color, energia, escala, dy) => ({ color, energia, escala, dy });
// Apoyado sobre algo cuya base está en `base`: se ordena 1 px debajo de esa base y se dibuja donde estaba.
const sobre = (y, base) => ({ alzado: Math.round((base - y) * 32) + 1 });
const VELA = luz('#ffb45a', 0.75, 0.9, -18);
const FUEGO = luz('#ff8a3a', 1.2, 2.0, -24);
const fuego = (x, y, base = 3.3) => m('fuego_hogar', 'f0', x, y, Object.assign({ cuadros: ['f0', 'f1', 'f2'], fps: 9, luz: FUEGO }, sobre(y, base)));
const ventana = (x, extra = {}) => m('ventanas', 'encendida', x, 2.95, Object.assign({ pared: true }, extra));
const aplique = (x) => m('antorcha', 'f0', x, 2.55, { pared: true, cuadros: ['f0', 'f1', 'f2'], fps: 8, luz: luz('#ffb060', 0.8, 1.3, -12) });
// Una pieza de data/art/casa.json, en px de la habitación (x al centro, y en la base; en_piso: al centro).
const h = (pieza, x, y, extra = {}) => m('casa', pieza, x / 32, y / 32, extra);
const en_piso = (pieza, x, y) => h(pieza, x, y, { piso: true });
const madera = { recorte: 'piso_madera', piezas: ['m0', 'm1', 'm2'] };

const I = {
  _comentario: 'Lo genera tools/mapas/interiores.js (no editar a mano). Tamaño en tiles: pared de 3 filas arriba, piso, pared de abajo con la puerta al centro. Cada mueble se apoya en `en` (tiles; x al centro, y en su base): `hit` = choque [ancho, fondo] (sin hit no choca), `piso` = chato debajo de todo, `pared` = colgado en la pared, `cuadros` = animado, `dibujo` = hecho por código.',
  // R3.12b: tu casa, con muebles propios (tools/arte/casa.js). Medidas en px de la habitación (448 × 320; la pared llega
  // a y = 96): cada pieza con su centro en x y su base en y.
  casa: {
    tamano: [14, 10], piso: madera, pared: '#e8d9bf', ambiente: '#f4e2c8', polvo: 18,
    atlas_extra: ['res://data/art/casa.json'], pared_dibujo: { recorte: 'casa', pieza: 'pared' },
    muebles: [
      en_piso('alfombra', 224, 169), en_piso('felpudo', 224, 291),
      // la pared: la ventana muestra la hora
      h('ventana_dia', 134, 78, { pared: true, segun_hora: { dia: 'ventana_dia', tarde: 'ventana_tarde', noche: 'ventana_noche' } }),
      h('estante', 66, 58, { pared: true }), h('perchero', 330, 62, { pared: true }), h('alturas', 283, 92, { pared: true }),
      // el hogar, con el retrato de mamá en la repisa y la leña al lado
      h('hogar', 224, 110, { hit: [102, 18], sombra: 14, llamas: [[-28, -86], [28, -86]], brasas: [0, -18], luz: luz('#ff9a4a', 0.9, 1.7, -20) }), fuego(7, 101 / 32, 110 / 32),
      h('lena', 160, 120, { hit: [40, 20] }),
      // el rincón de dormir: la cama, la mesita con la vela y el cofre a los pies (comparte el contenido con el de la plaza)
      h('cama', 66, 176, { hit: [58, 82], cama: true }),
      h('mesita', 117, 118, { hit: [30, 22] }), h('vela', 117, 96, Object.assign({ luz: VELA, llamas: [[0, -16]] }, sobre(96 / 32, 118 / 32))),
      h('cofre', 66, 224, { hit: [44, 44], abierto: 'cofre_abierto' }),
      // la cocina
      h('aparador', 387, 120, { hit: [54, 26] }), h('comoda', 328, 118, { hit: [60, 24] }),
      h('tazon', 312, 92, sobre(92 / 32, 118 / 32)),
      h('mesa', 336, 240, { hit: [90, 26] }), h('jarra', 346, 212, sobre(212 / 32, 240 / 32)),
      h('pan', 318, 216, sobre(216 / 32, 240 / 32)), h('tazon', 370, 212, sobre(212 / 32, 240 / 32)),
      h('silla', 274, 236, { hit: [24, 10] }), h('silla_atras', 336, 262, { hit: [26, 10] }),
      // el sillón de mamá junto al fuego, con sus lanas
      h('sillon', 140, 186, { hit: [46, 22] }), h('lanas', 106, 186, { hit: [24, 10] }),
      h('planta', 58, 296, { hit: [26, 12] }), h('planta', 389, 294, { hit: [26, 12] }), h('botas', 180, 298, { hit: [20, 8] }),
    ],
    marco: 'vigas',
    // lo que cambia con la hora: [ambiente, fuerza de las luces], la luz de la ventana en el piso y la de la puerta
    hora: { dia: ['#fff6e6', 0.62], tarde: ['#f3d2b0', 0.95], noche: ['#b9a2b4', 1.25] },
    luz_ventana: { en: [186 / 32, 122 / 32], tamano: [54, 58], sesgo: 30, color: { dia: '#ffe2a03c', tarde: '#ff8a4a3c', noche: '#7fa4ff24' } },
    umbral: { recorte: 'casa', pieza: 'umbral', color: { dia: '#ffe9b03c', tarde: '#ff9a5a38', noche: '#6f90ff22' } },
    usar: [{ verbo: 'dormir', en: [106 / 32, 158 / 32], globo: [-40, -60] }],
    despertar: [107 / 32, 156 / 32],
    guardar: [[66 / 32, 238 / 32]],
  },
  tienda: {
    tamano: [14, 10], piso: { recorte: 'plaza', piezas: ['base'] }, pared: '#dfe8d6', ambiente: '#f2ecd8', polvo: 16,
    muebles: [
      m('estante', 'estante', 3.4, 2.1, { pared: true }), m('estante', 'estante', 10.6, 2.1, { pared: true }),
      dib('frascos', 3.4, 2.15, { pared: true }), dib('frascos', 10.6, 2.15, { pared: true }),
      dib('hierbas', 7, 2.6, { pared: true }),
      ventana(1.4), ventana(12.6),
      m('mostrador', 'mostrador', 7, 5.4, { hit: [126, 22], pociones: 3 }),
      m('cocina', 'frascos', 5.4, 4.9), m('velas', 'lampara', 8.6, 4.9, { luz: VELA }),
      m('caldero', 'caldero', 11.6, 4.6, { hit: [26, 12], luz: luz('#9cff7a', 0.6, 1.0, -14) }),
      m('armarios', 'vitrina', 1.6, 3.4, { hit: [30, 12] }),
      m('barriles', 'barril', 1.6, 6.2, { hit: [22, 18] }), m('barriles', 'barril_b', 12.4, 6.6, { hit: [22, 18] }),
      m('canastas', 'canasta', 2.6, 8.7), m('cajas', 'caja_a', 1.7, 8.9, { hit: [28, 18] }),
      m('cajas', 'caja_b', 12.3, 8.9, { hit: [28, 18] }),
      m('macetas_int', 'flores', 4.4, 9.4), m('macetas_int', 'helecho', 9.6, 9.4),
      m('alfombra', 'alfombra', 7, 7.6, { piso: true }),
    ],
    npcs: [{ id: 'tendera', en: [7, 4.4], frente: 46 }],
  },
  herreria: {
    tamano: [14, 10], piso: { recorte: 'terreno', piezas: ['d0', 'd1', 'd2', 'd3', 'd4', 'd5'] }, pared: '#b9aea3', ambiente: '#ecd4c0', polvo: 26,
    muebles: [
      m('fragua', 'hogar', 9.5, 4.6, { hit: [118, 34], luz: luz('#ff7a2a', 1.3, 2.2, -40) }),
      m('fragua', 'campana', 9.5, 2, { z: 1 }),
      m('herramientas', 'soporte', 3.4, 2.9, { pared: true }),
      m('herr_carpintero', 'tablero', 6, 2.3, { pared: true }),
      ventana(1.4),
      m('yunque_lpc', 'yunque', 6.2, 6.6, { hit: [46, 12] }),
      m('mesa_herrero', 'mesa', 2.2, 4.3, { hit: [60, 16] }),
      m('herreria_obj', 'fuelle', 12.4, 4.4, { hit: [44, 10] }),
      m('carbon', 'pila', 11.4, 8.8),
      m('afilar', 'piedra', 2.4, 7.4, { hit: [24, 10] }),
      m('baldes', 'balde', 7.6, 7.6, { hit: [20, 10] }),
      m('barriles', 'barril', 12.6, 6.6, { hit: [22, 18] }), m('cajas', 'caja_a', 1.7, 9.1, { hit: [28, 18] }),
      m('luz_pie', 'candelabro', 4.2, 9.2, { luz: VELA }),
      aplique(7.6),
    ],
    npcs: [{ id: 'herrero', en: [4.8, 6.6], frente: 0, mira: [1, 0] }],
  },
  posada: {
    tamano: [20, 12], piso: madera, pared: '#ead2b0', ambiente: '#f8dfba', polvo: 34,
    muebles: [
      m('alfombra', 'alfombra', 12, 8, { piso: true }),
      m('barra', 'estante_platos', 4.4, 2.5, { pared: true }), m('barra', 'alacena', 4.4, 2.95, { pared: true }),
      m('cocina', 'botellas', 2.6, 2.4, { pared: true }), m('cocina', 'botellas', 6.2, 2.4, { pared: true }),
      m('barra', 'barra', 4.4, 5.3, { hit: [92, 18] }),
      m('cocina', 'bandeja', 3.6, 4.6), m('velas', 'vela', 5.6, 4.6, { luz: VELA }),
      m('barriles', 'barriles', 1.6, 4.0, { hit: [46, 20] }), m('barriles', 'barril', 7.4, 3.7, { hit: [22, 18] }),
      m('taburetes', 'taburete', 3, 6.5, { hit: [18, 8] }), m('taburetes', 'taburete', 4.4, 6.5, { hit: [18, 8] }), m('taburetes', 'taburete', 5.8, 6.5, { hit: [18, 8] }),
      ventana(9), m('cortinas', 'rojas', 9, 2.7, { pared: true }),
      m('cuadros', 'granja', 11.6, 2.2, { pared: true }), m('naturaleza', 'flores', 13.6, 2.4, { pared: true }),
      m('hogares', 'ladrillo', 16, 3.3, { hit: [70, 12], luz: luz('#ff9a4a', 1.1, 2.2, -20) }), fuego(16, 3.05),
      m('atizador', 'atizador', 17.5, 3.6),
      m('reloj', 'reloj', 14.6, 3.4, { hit: [26, 10] }),
      m('escalera_int', 'sube', 18.6, 4.4, { hit: [60, 40] }),
      m('mesa', 'mesa', 11, 6.4, { hit: [92, 20] }), m('velas', 'vela', 11, 5.8, { luz: VELA }), m('platos', 'plato', 10.2, 5.9),
      m('sillas', 'silla', 9.6, 7.4, { hit: [20, 8] }), m('sillas', 'silla', 12.4, 7.4, { hit: [20, 8] }),
      m('mesa', 'mesa', 16, 7.4, { hit: [92, 20] }), m('velas', 'vela', 16, 6.8, { luz: VELA }), m('platos', 'cuenco', 16.8, 6.9),
      m('sillas', 'silla', 17.4, 8.4, { hit: [20, 8] }),
      m('mesa', 'mesa', 7, 9.4, { hit: [92, 20] }), m('velas', 'lampara', 7.6, 8.8, { luz: VELA }),
      m('mesa', 'banqueta', 5.6, 10.4, { hit: [20, 10] }), m('mesa', 'banqueta', 8.4, 10.4, { hit: [20, 10] }),
      m('luz_pie', 'candelabro', 1.6, 10.6, { luz: VELA }), m('luz_pie', 'candelabro', 18.4, 10.6, { luz: VELA }),
      m('macetas_int', 'arbolito', 13.2, 11.2),
      aplique(7.6), aplique(14.6),
    ],
    npcs: [
      { id: 'marga', en: [4.4, 4.2], frente: 36 },
      { id: 'parroquiano', en: [12.4, 6.9], mira: [-1, 0], pose: 'sit' },
      { id: 'viajera', en: [14.6, 8.5], mira: [1, 0], pose: 'sit' },
      { id: 'herrero', en: [15.4, 5.0], mira: [0, 1] },
      { id: 'tendera', en: [9.6, 7.9], mira: [1, 0], pose: 'sit' },
      { id: 'aldeana', en: [17.2, 8.9], mira: [-1, 0], pose: 'sit' },
      { id: 'aldeano', en: [8.4, 10.9], mira: [0, -1], pose: 'sit' },
      { id: 'simon', en: [5.6, 10.9], mira: [0, -1], pose: 'sit' },
    ],
  },
  casa_elias: {
    tamano: [16, 11], piso: { recorte: 'plaza', piezas: ['base'] }, pared: '#d8d0c2', ambiente: '#f2e0c6', polvo: 30,
    muebles: [
      m('alfombra', 'alfombra', 8, 7.4, { piso: true }),
      m('armarios', 'biblioteca', 2.2, 3.3, { hit: [62, 12] }), m('armarios', 'biblioteca_b', 3.8, 3.3, { hit: [30, 12] }),
      m('armarios', 'biblioteca', 5.4, 3.3, { hit: [62, 12] }),
      m('hogares', 'piedra', 9.2, 3.3, { hit: [76, 12], luz: luz('#ff9a4a', 1.0, 2.0, -24) }), fuego(9.2, 3.0),
      m('retratos', 'rey', 11.4, 2.5, { pared: true }),
      ventana(12.6), m('cortinas', 'amarillas', 12.6, 2.7, { pared: true }),
      m('escalera_int', 'sube', 14.6, 4.4, { hit: [60, 40] }),
      dib('libro', 8, 6.6, { hit: [26, 10], luz: luz('#ffd58a', 0.8, 1.2, -40) }),
      m('mesita', 'mesita_b', 4.4, 6.6, { hit: [24, 10] }), m('papeles', 'pila', 4.4, 5.9), m('velas', 'vela', 3.8, 6.0, { luz: VELA }),
      m('sillones', 'sillon', 11.6, 6.6, { hit: [26, 10] }), dib('gato', 11.6, 6.2, sobre(6.2, 6.6)),
      m('reloj', 'reloj', 1.4, 7.2, { hit: [26, 10] }),
      m('armarios', 'biblioteca_baja', 1.8, 10.4, { hit: [60, 12] }),
      m('baul', 'baul_b', 14.4, 10.4, { hit: [28, 12] }),
      m('papeles', 'hoja', 6.4, 8.4, { piso: true }), m('papeles', 'hoja', 9.6, 9.2, { piso: true }),
      m('luz_pie', 'candelabro', 14.8, 7.8, { luz: VELA }),
      m('macetas_int', 'arbolito', 11.8, 10.6),
      aplique(7.2), aplique(11.2),
    ],
    npcs: [{ id: 'anciano', en: [9.2, 7.6], mira: [0, -1] }],
  },
  carpinteria: {
    tamano: [16, 10], piso: madera, pared: '#e2cfae', ambiente: '#f3dec0', polvo: 40,
    muebles: [
      m('herr_carpintero', 'tablero', 3.2, 2.3, { pared: true }), m('herr_carpintero', 'tablero_b', 6.2, 2.3, { pared: true }),
      ventana(9), ventana(12.4),
      m('carpinteria', 'banco', 4.6, 4.6, { hit: [92, 18] }), m('herr_carpintero', 'sierra', 3.6, 3.9),
      m('carpinteria', 'banco_alto', 14.4, 5.2, { hit: [36, 56] }),
      m('caballete', 'caballete', 8.6, 6.6, { hit: [24, 8] }), m('caballete', 'caballete', 11, 6.6, { hit: [24, 8] }),
      m('maderas', 'tablas', 9.8, 6.0, sobre(6.0, 6.6)),
      m('maderas', 'pila', 2.4, 8.8, { hit: [56, 14] }), m('maderas', 'tablas', 6, 9.2, { hit: [56, 12] }),
      m('herr_carpintero', 'caja', 12.6, 8.9, { hit: [56, 12] }),
      m('escalera_mano', 'escalera', 1.4, 4.4),
      m('aserrin', 'aserrin', 5, 6, { piso: true }), m('aserrin', 'aserrin', 9.6, 7.6, { piso: true }), m('aserrin', 'aserrin', 13.4, 6.6, { piso: true }),
      m('barriles', 'barril', 14.6, 9.2, { hit: [22, 18] }),
      m('luz_pie', 'lampara', 7.2, 3.6, { luz: VELA }),
      aplique(10.7), m('velas', 'vela', 5.8, 3.9, { luz: VELA }),
    ],
    npcs: [{ id: 'fermin', en: [5.6, 5.8], mira: [0, -1] }],
  },
  casa_simon: {
    tamano: [14, 10], piso: madera, pared: '#e4d6bc', ambiente: '#f2e0c4', polvo: 18,
    muebles: [
      m('alfombra', 'alfombra', 7, 7, { piso: true }),
      ventana(3.8), m('cuadros', 'cascada', 6, 2.2, { pared: true }), m('cuadros', 'montanas', 10.4, 2.3, { pared: true }),
      m('hogares', 'ladrillo', 8.2, 3.3, { hit: [70, 12], luz: luz('#ff9a4a', 0.9, 1.7, -20) }), fuego(8.2, 3.05),
      dib('canas', 12.6, 3.4),
      m('camas', 'roja', 1.8, 5.9, { hit: [48, 60] }), m('camas', 'azul', 4, 5.9, { hit: [48, 60] }),
      m('baul', 'baul', 1.8, 7.2, { hit: [28, 12] }),
      m('mesa', 'mesa', 10.2, 6.4, { hit: [92, 20] }), dib('mapa', 10, 5.9), m('papeles', 'pila', 11.4, 5.8), m('velas', 'vela', 8.9, 5.8, { luz: VELA }),
      m('mesa', 'banqueta', 10.2, 7.6, { hit: [20, 10] }),
      m('comoda', 'comoda', 12, 9.4, { hit: [60, 14] }),
      m('herr_carpintero', 'caja', 4.4, 9.2, { hit: [56, 12] }),
      m('macetas_int', 'helecho', 1.4, 9.5),
    ],
    npcs: [{ id: 'simon', en: [10.2, 7.9], mira: [0, -1] }, { id: 'fermin', en: [6.4, 8.2], mira: [0, 1] }],
  },
  casa_ines: {
    tamano: [14, 10], piso: madera, pared: '#efdcc6', ambiente: '#f6e3cc', polvo: 16,
    muebles: [
      m('alfombra', 'alfombra', 7.4, 6.8, { piso: true }),
      ventana(2.2), m('cortinas', 'rojas', 2.2, 2.7, { pared: true }),
      m('naturaleza', 'flores', 4.4, 2.4, { pared: true }), m('naturaleza', 'azul', 10.6, 2.3, { pared: true }),
      m('cocina', 'ollas', 12.4, 2.6, { pared: true }),
      m('hogares', 'blanco', 7.4, 3.3, { hit: [86, 12], luz: luz('#ff9a4a', 0.9, 1.8, -24) }), fuego(7.4, 3.0),
      m('telar', 'telar', 2.2, 4.8, { hit: [44, 12] }), m('rueca', 'rueca', 4.2, 4.9, { hit: [30, 10] }),
      m('sillones', 'sillon_verde', 8.8, 6.4, { hit: [26, 10] }),
      m('canastas', 'canasta', 7.6, 7.2),
      m('mesa', 'mesa', 11.4, 5.4, { hit: [92, 20] }), m('platos', 'plato', 10.8, 4.8), m('platos', 'cuenco', 12, 4.8),
      m('cocina', 'verduras', 11.6, 4.9),
      m('mesa', 'banqueta', 10.4, 6.6, { hit: [20, 10] }), m('mesa', 'banqueta', 12.4, 6.6, { hit: [20, 10] }),
      m('camas', 'verde', 12.4, 9.2, { hit: [48, 60] }),
      m('comoda', 'comoda_oscura', 2.4, 9.2, { hit: [60, 14] }),
      m('macetas_int', 'flores', 5.4, 9.5), m('velas', 'lampara', 2.4, 8.4, { luz: VELA }),
    ],
    npcs: [{ id: 'vecina', en: [8.8, 7.2], mira: [0, 1], pose: 'sit' }],
  },
  // Secreto 2: el escondite de Simón y vos de chicos, adentro del árbol hueco. Dibujos de tiza, una caja con
  // chucherías y oro, una vela y unos almohadones. Sin gente.
  arbol_hueco: {
    tamano: [11, 8], piso: { recorte: 'piso', piezas: ['base_0', 'base_1', 'base_2', 'base_3'] }, pared: '#5b3b24', ambiente: '#d8b088', polvo: 10,
    muebles: [
      dib('tiza', 5.5, 2.75, { pared: true }),
      m('baul', 'baul', 8.4, 5.4, { hit: [28, 12] }),
      m('velas', 'vela', 2.2, 4.4, { luz: VELA }),
      m('canastas', 'canasta', 2.4, 6.6),
      m('mesa', 'banqueta', 4.4, 5.8, { hit: [20, 10] }),
    ],
    secretos: [{ tipo: 'caja', en: [8.4, 5.9] }],
  },
  cabana: {
    tamano: [12, 9], piso: madera, pared: '#cfd8de', ambiente: '#eee2cc', polvo: 14,
    muebles: [
      dib('redes', 3, 2.6, { pared: true }), dib('placa_pez', 7, 2.4, { pared: true }),
      ventana(9.4), dib('canas', 10.6, 3.4),
      m('camas', 'marron', 1.8, 5.8, { hit: [48, 60] }),
      m('mesa', 'mesa', 6.4, 5.4, { hit: [92, 20] }), m('platos', 'plato', 6, 4.8), m('velas', 'vela', 7.2, 4.8, { luz: VELA }),
      m('mesa', 'banqueta', 5.4, 6.6, { hit: [20, 10] }),
      m('baldes', 'balde', 9.4, 5, { hit: [20, 10] }), m('canastas', 'canasta', 10.4, 5.4),
      m('barriles', 'barril', 10.6, 7.6, { hit: [22, 18] }), m('baul', 'baul', 1.6, 8.1, { hit: [28, 12] }),
      m('luz_pie', 'lampara', 4, 7.9, { luz: VELA }),
    ],
    npcs: [{ id: 'ramiro', en: [8.2, 6.4], mira: [-1, 0] }],
  },
};
fs.writeFileSync(path.join(ROOT, 'data/rooms/interiores.json'), JSON.stringify(I, null, '\t') + '\n');
console.log('interiores:', Object.keys(I).filter(k => !k.startsWith('_')).join(', '));
