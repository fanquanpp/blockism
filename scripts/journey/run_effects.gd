extends RefCounted
## Stable IDs used by seeded routes. A reserve temporarily grants sight without
## consuming or duplicating the permanent pick.
enum Id { WIND, AIR_JUMP, SLOW_TIME, CHARGE, TETHER, INSIGHT, MAGNET, INK, COYOTE, GUARD, RHYTHM, DOUBLE_STAMP, CIRCUIT, DASH_TRAIL, PHASE_TRAIL, FIX_LINE, EXTRA_FLIP, BOUNCE_INK, SHOCK }
const GIFTS := [
	["续风","离开地面后，红可多冲刺一次。"],
	["回折","可跳跃的同伴多一次空中起跳。"],
	["借时","节拍桥亮起更久，巡查灯锁定更慢。"],
	["余温","黄的待命蓄力与恢复时间减半。"],
	["牵丝","橙的系线范围增加两格。"],
	["照夜","隐桥常亮，遗忘幕不再遮住梁面。"],
	["拾光","刻印吸附范围扩大，额外减时两秒。"],
	["余白","白的描边距离增加，持续时间翻倍。"],
	["纸翼","离开边缘后有更长的起跳宽限。"],
	["护页","每段路首次失足免罚时。零失足目标仍会中断。"],
	["长拍","连跳可间隔两秒半。从第三跳起，每跳减时半秒。"],
	["双印","达成目标多减一秒半。同段也取得刻印，再多减一秒。"],
	["合页","第一次打开每组机关减时半秒。每段至多三组，召回不会刷新。"],
	["余迹","红冲刺留下两秒可站立的纸带。"],
	["浮墨","紫隐没时为同行者留下短暂的桥面。"],
	["长线","橙松手后，绳桥继续保持四秒。"],
	["反折","蓝每次离开地面后，可在空中再翻转一次。"],
	["弹墨","在白描出的桥上起跳，获得额外弹力。"],
	["震纸","黄落地反弹时，让身旁站稳的同伴一同跃起。"]
]

const PAIRS := [[Id.DASH_TRAIL,Id.BOUNCE_INK],[Id.FIX_LINE,Id.INK],[Id.SHOCK,Id.WIND],[Id.EXTRA_FLIP,Id.INSIGHT],[Id.PHASE_TRAIL,Id.INK],[Id.WIND,Id.AIR_JUMP]]
enum Link {SPRING_TRAIL,LONG_BRIDGE,LAUNCH,REVERSE,FLOATING_INK,DASH_RESET}
var picked: Array[int] = []
var adjustments := {}
var triggers := {}

func reset() -> void:
	picked.clear()
	adjustments.clear()
	triggers.clear()

func trigger(link: int) -> void:
	triggers[link] = triggers.get(link,0)+1

func adjust(reason: String,ms: int) -> int:
	adjustments[reason] = adjustments.get(reason,0)+ms
	return ms

func paired(link: int) -> bool:
	return PAIRS[link][0] in picked and PAIRS[link][1] in picked

func grant(id: int) -> bool:
	if id<0 or id>=GIFTS.size() or id in picked: return false
	picked.append(id)
	return true

func enabled(id: int, reserves: int) -> bool:
	return (id==Id.INSIGHT and reserves>0) or id in picked

# Numeric modifiers share the same activation rules as binary gifts.
const MODIFIERS := {
	Id.CHARGE: Vector2(2,0), Id.COYOTE: Vector2(1,0.09),
	Id.AIR_JUMP: Vector2(1,1), Id.TETHER: Vector2(1,2)
}

func modify(id: int, base: float, reserves: int) -> float:
	if not enabled(id,reserves) or not MODIFIERS.has(id): return base
	var terms: Vector2 = MODIFIERS[id]
	return base*terms.x+terms.y
