@tool
class_name TutorialDefinition
extends Resource
## First-level supplies are shared by guided and unguided play.
@export var first_purchase: TutorialCardRecipe
@export var second_purchase: TutorialCardRecipe
@export var supplies: Array[TutorialCardRecipe] = []
@export var guard_cell := Vector2i(6,2)
@export_range(0,100,1) var reserve_gold := 10

func required_budget(reroll_cost: int) -> int:
	return first_purchase.tower.card_price+second_purchase.tower.card_price+reroll_cost+reserve_gold

func configuration_error() -> String:
	if first_purchase == null or second_purchase == null: return "Missing first-level purchases"
	if supplies.size() < 3: return "First level needs three supply cards to reach five towers"
	for recipe in [first_purchase,second_purchase]+supplies:
		if recipe == null or not recipe.configuration_error().is_empty(): return "Invalid first-level card recipe"
	return ""
