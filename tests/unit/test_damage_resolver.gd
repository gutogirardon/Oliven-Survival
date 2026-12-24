extends GutTest

const PHYSICAL = DamageResolver.DamageType.PHYSICAL
const MAGIC = DamageResolver.DamageType.MAGIC

var _attacker: StatBlock


func before_each() -> void:
	_attacker = PlayerDefinition.new().create_stats()


func test_plain_hit() -> void:
	var result: DamageResult = DamageResolver.resolve(10.0, PHYSICAL, _attacker, 0.0, 0.75, 0.99)
	assert_almost_eq(result.amount, 10.0, 0.001)
	assert_false(result.is_critical)


func test_critical_uses_the_roll() -> void:
	_attacker.set_base(StatBlock.Stat.CRIT_CHANCE, 0.3)
	assert_true(DamageResolver.resolve(10.0, PHYSICAL, _attacker, 0.0, 0.75, 0.29).is_critical)
	assert_false(DamageResolver.resolve(10.0, PHYSICAL, _attacker, 0.0, 0.75, 0.3).is_critical)
	assert_almost_eq(DamageResolver.resolve(10.0, PHYSICAL, _attacker, 0.0, 0.75, 0.0).amount, 15.0, 0.001)


func test_each_type_uses_its_own_bonus() -> void:
	_attacker.set_base(StatBlock.Stat.MAGIC_DAMAGE, 2.0)
	assert_almost_eq(DamageResolver.resolve(10.0, MAGIC, _attacker, 0.0, 0.75, 1.0).amount, 20.0, 0.001)
	assert_almost_eq(DamageResolver.resolve(10.0, PHYSICAL, _attacker, 0.0, 0.75, 1.0).amount, 10.0, 0.001)


func test_resistance_is_capped() -> void:
	assert_almost_eq(DamageResolver.resolve(10.0, MAGIC, _attacker, 0.5, 0.75, 1.0).amount, 5.0, 0.001)
	assert_almost_eq(DamageResolver.resolve(10.0, MAGIC, _attacker, 1.0, 0.75, 1.0).amount, 2.5, 0.001)
