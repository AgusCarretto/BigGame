class_name Hearts
## R3.7a: la vida del jugador en corazones partidos en cuartos (docs/decisiones-r3.7.md). Por dentro sigue siendo un
## número (Health): 1 corazón = 20, un cuarto = 5. Todo daño y curación al jugador es múltiplo de un cuarto y nunca
## menos de uno. La coraza resta cuartos enteros y siempre deja pasar al menos un cuarto.
## Los números (corazones al empezar, tope, pedazos por corazón y de dónde sale cada uno) están en
## data/progresion.json → "corazones".

const QUARTER: int = 5
const HEART: int = 20
const PER_HEART: int = 4


static func cfg() -> Dictionary:
	return Progress.prog()["corazones"]


## Corazones con los que se empieza.
static func start() -> int:
	return int(cfg()["inicial"])


## Lo más que se puede tener (dos filas de diez en el HUD).
static func cap() -> int:
	return int(cfg()["maximo"])


## Pedazos que hacen un corazón.
static func pieces_per_heart() -> int:
	return int(cfg()["por_corazon"])


## Vida interna de `n` corazones.
static func hp_of(n: int) -> int:
	return n * HEART


## Cuartos enteros que hay en esa vida.
static func quarters(hp: int) -> int:
	return hp / QUARTER


## Redondea una cantidad de vida al cuarto más cercano, nunca menos de uno (para daño y curación).
static func round_amount(amount: float) -> int:
	return maxi(1, roundi(amount / QUARTER)) * QUARTER


## El daño que recibe el jugador: lo del golpe en cuartos, menos los cuartos de la coraza, con mínimo un cuarto.
static func damage(raw: float, defense_quarters: int = 0) -> int:
	var q: int = maxi(1, roundi(raw / QUARTER))
	return maxi(1, q - maxi(0, defense_quarters)) * QUARTER


## "1/4", "1/2", "3/4", "1", "1 1/2"… (para los números que flotan y los textos).
static func text(hp: int) -> String:
	var q: int = maxi(0, quarters(hp))
	var whole: int = q / PER_HEART
	var part: String = ["", "1/4", "1/2", "3/4"][q % PER_HEART]
	if whole == 0:
		return part if part != "" else "0"
	return str(whole) if part == "" else "%d %s" % [whole, part]

