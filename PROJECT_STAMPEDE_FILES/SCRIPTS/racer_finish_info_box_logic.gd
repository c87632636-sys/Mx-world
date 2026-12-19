extends Control
class_name RacerFinishInfoBox
@onready var racer_pos: Label = $RACER_INFO_ELEMENT/RACER_POS
@onready var racer_name: Label = $RACER_INFO_ELEMENT/RACER_NAME
@onready var racer_clan: Label = $RACER_INFO_ELEMENT/RACER_CLAN
@onready var racer_time: Label = $RACER_INFO_ELEMENT/RACER_TIME
func populate_racer_event_finish_info_text(finishing_pos: int, contender_name: String, contender_clan: String, finishing_time: float):
	racer_pos.text = position_to_text(finishing_pos)
	racer_name.text = contender_name
	racer_clan.text = contender_clan
	racer_time.text = GlobalVariables.convert_time_to_string_detailed(finishing_time)
func position_to_text(pos: int) -> String:
	match pos:
		1:
			return "1st"
		2:
			return "2nd"
		3:
			return "3rd"
		0:
			return "DNF"
		-1:
			return "DISQUALIFIED"
		_:
			return str(pos) + "th"
