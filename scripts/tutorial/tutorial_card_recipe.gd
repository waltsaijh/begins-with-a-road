@tool
class_name TutorialCardRecipe
extends Resource
## Geometry only. All cards obtain their price from the real tower definition.
@export var tower: TowerDefinition
@export var tile_preset: TilePreset

func make_card() -> BuildCard:
	return BuildCard.from_parts(tower,tile_preset)

func configuration_error() -> String:
	return "Missing tutorial tower" if tower == null else make_card().configuration_error()
