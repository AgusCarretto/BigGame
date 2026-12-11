# Luz 2D en la mazmorra, ronda 1 (R3.4a)

Antes del arreglo: `antes_lado_piso1..5.png`. Después: `despues_lado_piso1..5.png`. En cada imagen, a la izquierda el juego sin luz 2D y a la derecha con luz 2D.

| # | Defecto | Estado |
|---|---|---|
| 1 | Gruta (piso 2): el centro de la sala quedaba casi negro y azulado; se perdía el verde de los hongos. | arreglado: ambiente con el mismo tono que sin luz 2D, apenas más oscuro |
| 2 | Osario (piso 4): el piso se veía violeta azulado, frío, sin la calidez de las velas. | arreglado (mismo arreglo) |
| 3 | Minas (piso 3): la sala perdía el naranja de la tierra y el centro quedaba apagado. | mejorado: el centro sigue más oscuro que antes, a propósito, para que se vean los charcos de luz |
| 4 | Cámara (piso 5): el oro de las baldosas se volvía marrón grisáceo. | arreglado |
| 5 | Galerías (piso 1): el centro se veía frío y gris violeta entre las antorchas. | mejorado |
| 6 | Las antorchas iluminaban un círculo chico: con el mapa de normales la luz cae rápido con la distancia. | arreglado: alcance igual al de antes y altura 56 (más pareja, conserva el relieve en las juntas) |
| 7 | Los muros laterales se veían planos junto a las antorchas de pared. | arreglado: luz chica propia en cada antorcha lateral (`SideTorchLight`) |
| 8 | Las puertas de madera junto a una antorcha se queman (naranja saturado con bordes amarillos). | mejorado: antorchas del osario y las minas más suaves; en las minas queda algo caliente |
| 9 | La luz de la sala vecina se colaba en la actual y costaba FPS (piso 4 midió 31 % de caída). | arreglado: cada luz se prende solo si su sala está a la vista (`Lighting.show_lights_in`), margen 16 px |
| 10 | Las columnas del osario y las galerías se ven verdosas y más oscuras que sin luz 2D (el frente mira hacia abajo y las luces vienen de la pared). | pendiente: pedir un mapa de normales más plano para las columnas o una luz de relleno baja |
| 11 | El piso del centro queda más oscuro que antes en todas las salas grandes. | pendiente (decisión de estilo): da profundidad, pero hay que confirmarlo jugando en el celular |
| 12 | Las vasijas toman un brillo amarillo fuerte del lado de la luz. | mejorado: se ven con volumen; queda así |
