extends GutTest


func test_dev_auth_returns_the_same_account() -> void:
	var service: AuthService = DevAuthService.new()
	var first: AccountData = await service.sign_in()
	var second: AccountData = await service.sign_in()
	assert_false(first.id.is_empty())
	assert_eq(first.id, second.id)


func test_app_session_emits_signal() -> void:
	watch_signals(App)
	await App.start_session()
	assert_signal_emitted(App, "session_started")
	assert_not_null(App.account)


func test_landscape_on_both_sides() -> void:
	assert_eq(
		int(ProjectSettings.get_setting("display/window/handheld/orientation")),
		DisplayServer.SCREEN_SENSOR_LANDSCAPE
	)


func test_input_actions_have_keyboard_and_gamepad() -> void:
	for action: StringName in [&"move_left", &"move_right", &"move_up", &"move_down", &"pause"]:
		assert_true(InputMap.has_action(action), action)
		var has_key: bool = false
		var has_gamepad: bool = false
		for event: InputEvent in InputMap.action_get_events(action):
			has_key = has_key or event is InputEventKey
			has_gamepad = has_gamepad or event is InputEventJoypadButton
		assert_true(has_key, "%s: teclado" % action)
		assert_true(has_gamepad, "%s: gamepad" % action)
