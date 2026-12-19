extends Panel
class_name PostRaceAwardsBox
@onready var reward_type: Label = $REWARD_TYPE
@onready var reward_qty: Label = $REWARD_QTY
func populate_reward_text(reward_name: String, reward_amount: String):
	reward_type.text = reward_name
	reward_qty.text = reward_amount + "  "
