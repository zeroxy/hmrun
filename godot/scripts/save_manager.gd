extends RefCounted

const PATH := "user://hyeonmyeong_run_save.json"

var data := {
	"swap_buttons": false,
	"sound": true,
	"all_stages_open": false,
	"unlocked_stage": 1,
	"stars": {},
	"best_score": {},
	"best_jelly": {},
}

func load_data() -> void:
	if FileAccess.file_exists(PATH):
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f:
			var parsed = JSON.parse_string(f.get_as_text())
			if typeof(parsed) == TYPE_DICTIONARY:
				for k in parsed.keys():
					data[k] = parsed[k]
	# Progression: stages open in order from stage 1. Clears recorded
	# during the all-open test era do not skip the sequence.
	data["all_stages_open"] = false
	_recalc_unlocked()

func _recalc_unlocked() -> void:
	var unlocked := 1
	while unlocked < 10 and int(data["stars"].get(str(unlocked - 1), 0)) > 0:
		unlocked += 1
	data["unlocked_stage"] = unlocked

func save_data() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))

func record_clear(stage_index: int, stars: int, score: int, jelly: int) -> void:
	var key := str(stage_index)
	data["stars"][key] = maxi(int(data["stars"].get(key, 0)), stars)
	data["best_score"][key] = maxi(int(data["best_score"].get(key, 0)), score)
	data["best_jelly"][key] = maxi(int(data["best_jelly"].get(key, 0)), jelly)
	_recalc_unlocked()
	save_data()
