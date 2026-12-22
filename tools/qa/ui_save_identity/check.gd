extends SceneTree
## Read-only build comparison. Does not open a Career or require a save.

const GAMEPLAY_PATH: String = "res://src/gameplay/season/successor_league_general_v2/catalog_context.gd"
const PLAYERS_PATH: String = "res://src/gameplay/season/season_player_catalog.gd"


func _valid_digest(value: String) -> bool:
	return value.length() == 64 and value.is_valid_hex_number(false)


func _initialize() -> void:
	# Engine autoloads are not registered during early script compilation.
	_run.call_deferred()


func _run() -> void:
	if OS.get_environment("WIFFALTRO_ISOLATED_TEST") != "1" \
			or not OS.get_user_data_dir().contains("/wiffaltro-ui-identity."):
		printerr("Refusing identity QA outside an isolated test profile.")
		quit(2)
		return
	var args := OS.get_cmdline_user_args()
	if not args.is_empty() and (args.size() != 2 or not _valid_digest(args[0]) or not _valid_digest(args[1])):
		printerr("Pass no arguments to record a baseline, or gameplay and player digests to compare.")
		quit(2)
		return
	var game_source := load(GAMEPLAY_PATH) as Script
	var player_source := load(PLAYERS_PATH) as Script
	if game_source == null or player_source == null:
		printerr("Could not open the mounted catalog scripts.")
		quit(3)
		return
	var gameplay: String = game_source.signature()
	var players: String = player_source.signature()
	if not _valid_digest(gameplay) or not _valid_digest(players):
		printerr("Could not establish the mounted build's identities.")
		quit(3)
		return
	print("WIFFALTRO_PRESENTATION_SAVE_IDENTITY ", JSON.stringify({
		"gameplay": gameplay, "players": players, "comparison": not args.is_empty()
	}))
	if not args.is_empty() and (gameplay != args[0] or players != args[1]):
		printerr("Gameplay or roster identity changed; do not ship this as presentation-only.")
		quit(4)
		return
	quit(0)
