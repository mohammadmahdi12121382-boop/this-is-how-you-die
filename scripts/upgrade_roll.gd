extends RefCounted
class_name UpgradeRoll
## Picks upgrade options. Options that reached the max level are never offered.


## `levels` maps upgrade id -> current level. Returns up to `count` upgrades.
static func roll(upgrade_pool: Array, levels: Dictionary, count: int) -> Array:
	var available := []
	for upgrade in upgrade_pool:
		var id := String(upgrade["id"])
		var current := int(levels.get(id, 0))
		if current < Config.UPGRADE_MAX_LEVEL:
			available.append(upgrade)
	available.shuffle()
	if available.size() > count:
		available.resize(count)
	return available
