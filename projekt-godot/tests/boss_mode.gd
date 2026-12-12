extends SceneTree
# v0.34: tryb prezesa wymaga maksymalnego automatu w każdej bazie; widok dzielnic.
const S = preload("res://state.gd")
var failed := 0
func _initialize() -> void: call_deferred("run")
func ck(ok: bool, label: String) -> void:
	if not ok:
		failed += 1
		push_error(label)
func run() -> void:
	var s := S.new()
	s.firm_level = 5
	ck(not s.boss_ready(),"level 5 is not enough")
	s.firm_level = 6
	ck(not s.boss_ready(),"automat 0/6 blocks boss mode")
	s.auto_level = S.AUTO_MAX_LEVEL
	ck(s.boss_ready(),"level 6 + max automat in every base")
	s.district_points = {"0":200}
	var top: Array = s.district_top(0)
	ck(int(top[0]) == -1 and int(top[1]) == 200,"player leads where they have most reputation")
	print("FAILED %d" % failed if failed else "OK")
	quit(1 if failed else 0)
