extends SceneTree
# v0.31: każda osoba w ekipie przyspiesza pracę; przy malowaniu można pomagać.
const S = preload("res://state.gd")
var failed := 0

func _initialize() -> void: call_deferred("run")
func ck(ok: bool, label: String) -> void:
	if not ok:
		failed += 1
		push_error(label)

func paint_state(people: int) -> S:
	var s := S.new()
	s.firm_level = 3
	s.cash = 50000
	s.reputation = 30
	for n in range(people): ck(s.hire(),"hire %d" % (n+1))
	for w in s.workers: w["speed"] = 3
	s.open_job(S.LOT_START)
	return s

func run() -> void:
	var bare := paint_state(1)
	ck(bare.task_tool(1) <= 0,"lot job paints by hand")
	ck(bare.can_team_up(1),"helper can join painting even without a kit")
	var solo := {}
	var together := {}
	for people in [1,2,3]:
		var s := paint_state(people)
		ck(s.main_crew_size() == people,"crew of %d" % people)
		ck(s.equip_crew(),"kit")
		s.step(1.0,-1,0)
		solo[people] = s.progress[0]
		s.progress[0] = 0.0
		s.step(1.0,0,0)
		together[people] = s.progress[0]
	ck(solo[2] > solo[1] and solo[3] > solo[2],"more people = faster crew alone %s" % str(solo))
	ck(together[2] > together[1] and together[3] > together[2],"more people = faster together %s" % str(together))
	print("solo ",solo," together ",together)
	print("FAILED %d" % failed if failed else "OK")
	quit(1 if failed else 0)
