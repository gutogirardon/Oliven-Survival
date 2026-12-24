class_name RunReward
## Quantas olivas uma partida rende.


static func get_coins(
	waves_cleared: int, kills: int, is_victory: bool, difficulty: int, rules: GameRules
) -> int:
	var base: float = waves_cleared * rules.coins_per_wave + floorf(kills / float(rules.kills_per_coin))
	if is_victory:
		base += rules.victory_coins
	return roundi(base * (1.0 + rules.difficulty_coin_bonus * maxi(0, difficulty - 1)))
