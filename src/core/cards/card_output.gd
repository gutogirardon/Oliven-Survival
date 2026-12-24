class_name CardOutput
extends RefCounted
## Tudo o que uma carta, em um nível, entrega à partida.

var stats: Array[StatModifier] = []
var attacks: Array[WeaponDefinition] = []
var attack_modifiers: Array[AttackModifier] = []
