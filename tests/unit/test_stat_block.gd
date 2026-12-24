extends GutTest

const Stat = StatBlock.Stat
const Op = StatModifier.Operation

var _stats: StatBlock


func before_each() -> void:
	_stats = StatBlock.new()
	_stats.set_base(Stat.MAX_HEALTH, 100.0)
	_stats.set_base(Stat.ATTACK_SPEED, 1.0)


func test_formula_order() -> void:
	_stats.set_source(&"a", [StatModifier.new(Stat.MAX_HEALTH, Op.FLAT, 20.0)])
	_stats.set_source(&"b", [StatModifier.new(Stat.MAX_HEALTH, Op.PERCENT, 0.5)])
	_stats.set_source(&"c", [StatModifier.new(Stat.MAX_HEALTH, Op.MULTIPLIER, 2.0)])
	assert_almost_eq(_stats.get_value(Stat.MAX_HEALTH), 360.0, 0.001)


func test_percentages_add_up_like_the_design_table() -> void:
	for level: int in range(1, 6):
		_stats.set_source(StringName("card_%d" % level), [StatModifier.new(Stat.ATTACK_SPEED, Op.PERCENT, 0.1)])
		assert_almost_eq(_stats.get_value(Stat.ATTACK_SPEED), 1.0 + 0.1 * level, 0.001)


func test_same_source_replaces_instead_of_accumulating() -> void:
	_stats.set_source(&"card", [StatModifier.new(Stat.ATTACK_SPEED, Op.PERCENT, 0.1)])
	_stats.set_source(&"card", [StatModifier.new(Stat.ATTACK_SPEED, Op.PERCENT, 0.2)])
	assert_almost_eq(_stats.get_value(Stat.ATTACK_SPEED), 1.2, 0.001)
	_stats.remove_source(&"card")
	assert_almost_eq(_stats.get_value(Stat.ATTACK_SPEED), 1.0, 0.001)


func test_never_negative_and_unknown_is_zero() -> void:
	_stats.set_source(&"curse", [StatModifier.new(Stat.MAX_HEALTH, Op.FLAT, -500.0)])
	assert_eq(_stats.get_value(Stat.MAX_HEALTH), 0.0)
	assert_eq(_stats.get_value(Stat.CRIT_CHANCE), 0.0)
