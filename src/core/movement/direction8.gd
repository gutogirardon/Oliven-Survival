class_name Direction8
## Converte um vetor em uma das oito direções. A ordem é a das linhas da folha
## de sprites: leste, sudeste, sul, sudoeste, oeste, noroeste, norte, nordeste.

const COUNT: int = 8
const EAST: int = 0
const SOUTH: int = 2


static func from_vector(vector: Vector2) -> int:
	return wrapi(roundi(vector.angle() / (TAU / COUNT)), 0, COUNT)
