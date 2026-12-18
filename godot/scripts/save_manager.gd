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
	# Progression: a stage opens only after the previous one is cleared.
	data["all_stages_open"] = false
	for key in data["stars"].keys():
		if int(data["stars"][key]) > 0:
			data["unlocked_stage"] = maxi(int(data["unlocked_stage"]), mini(10, int(key) + 2))

func save_data() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))

func record_clear(stage_index: int, stars: int, score: int, jelly: int) -> void:
	var key := str(stage_index)
	data["stars"][key] = maxi(int(data["stars"].get(key, 0)), stars)
	data["best_score"][key] = maxi(int(data["best_score"].get(key, 0)), score)
	data["best_jelly"][key] = maxi(int(data["best_jelly"].get(key, 0)), jelly)
	data["unlocked_stage"] = maxi(int(data["unlocked_stage"]), mini(10, stage_index + 2))
	save_data()
