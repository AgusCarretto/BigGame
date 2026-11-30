# Packs con licencia comercial (COMERCIAL-VERIFICADA)

Además de CC0, OGA-BY, SIL OFL (fuentes) y arte propio, el juego puede usar **packs comprados o encargados** si su licencia está guardada acá y fue revisada a mano.

## Requisitos de la licencia

Tiene que permitir las tres cosas, y cada una se justifica con una cita textual:

1. **Juegos comerciales:** vender el juego, con compras dentro del juego o anuncios.
2. **Play Store:** publicar en tiendas con DRM. Las licencias con cláusula anti-DRM quedan afuera, como CC-BY 3.0 y CC-BY-SA.
3. **Productos hechos con IA:** que no prohíba usar el arte en un proyecto hecho con ayuda de IA. Mana Seed, por ejemplo, lo prohíbe. "No usar para entrenar IA" no nos afecta.

Si la licencia no dice nada sobre algún punto, se le escribe al autor y se guarda su respuesta junto a la licencia.

## Cómo agregar un pack

1. Guardar la licencia en `docs/licencias/<id>/`: el texto tal cual, el PDF o la página guardada, y el recibo o el contrato si es un encargo. **Nunca un link solo**, porque las páginas cambian.
2. Agregar el pack a [packs.json](packs.json):

```json
"<id>": {
	"nombre": "Nombre del pack",
	"autores": "Autor (y cómo pide que se lo acredite)",
	"url": "https://… (página donde se compró)",
	"comprado_el": "AAAA-MM-DD",
	"licencia": "docs/licencias/<id>/LICENSE.txt",
	"licencia_sha256": "sha256 del archivo de licencia",
	"permite": { "juegos_comerciales": true, "play_store": true, "hecho_con_ia": true },
	"citas": {
		"juegos_comerciales": "texto exacto de la licencia que lo permite",
		"play_store": "…",
		"hecho_con_ia": "… (o: 'no lo menciona; el autor lo confirmó por mail, ver respuesta.txt')"
	},
	"revisado_por": "quién la leyó",
	"revisado_el": "AAAA-MM-DD"
}
```

   El sha256 se saca con `(Get-FileHash docs/licencias/<id>/LICENSE.txt).Hash.ToLower()`.
3. Elegir qué se usa en `data/art/seleccion.json`, con `"pieza": "<id>"` en `hojas` o `recortes`, o con `"licencia": "COMERCIAL-VERIFICADA", "pack": "<id>"` en `externos`. `importar.js` lee el pack directo de este archivo. `tools/arte/registry.js` también le agrega una fila en `docs/arte-licencias.csv` la próxima vez que se regenere.
4. Correr `node tools/arte/importar.js` y `powershell -File tools/run_tests.ps1 -Filter "licenses*"`.

## Qué se controla

- `importar.js` no importa una pieza COMERCIAL-VERIFICADA si su pack falta, si le falta un campo, un permiso o una cita, o si la licencia no está en `docs/licencias/`.
- El sha256 evita que la licencia cambie sin que nadie la vuelva a revisar.
- Lo mismo controlan `importar.js --check` (que corre el export web) y `tests/licenses_test.gd`.
- El protagonista sigue siendo solo CC0 u OGA-BY, porque se arma con piezas del generador LPC.
