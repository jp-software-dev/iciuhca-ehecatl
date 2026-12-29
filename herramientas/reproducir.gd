extends SceneTree

# Muestra un video .ogv en una ventana sin bordes sobre el panel "Juego" del editor.
# ESPACIO lo reproduce (las veces que quieras), ESC cierra.
# Uso: godot --path . -s res://herramientas/reproducir.gd -- VIDEO.ogv PRIMERA_IMAGEN.jpg

const VENTANA := Rect2i(486, 177, 956, 538)


func _init() -> void:
	_correr()


func _correr() -> void:
	var argumentos := OS.get_cmdline_user_args()
	var prueba := argumentos.size() > 2   # tercer argumento: foto de control y salir
	await process_frame
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, true)
	DisplayServer.window_set_size(VENTANA.size)
	DisplayServer.window_set_position(DisplayServer.screen_get_position() + VENTANA.position)
	DisplayServer.window_move_to_foreground()

	var video := VideoStreamPlayer.new()
	var flujo := VideoStreamTheora.new()
	flujo.file = argumentos[0]
	video.stream = flujo
	video.expand = true
	root.add_child(video)
	video.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Antes de empezar se ve el primer cuadro, sin ningún texto.
	var inicio := TextureRect.new()
	inicio.texture = ImageTexture.create_from_image(Image.load_from_file(argumentos[1]))
	inicio.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	root.add_child(inicio)
	inicio.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	if prueba:
		inicio.visible = false
		video.play()
		await create_timer(3.0).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(argumentos[2])
		print("reproduciendo ", video.is_playing(), " en ", snappedf(video.stream_position, 0.1), " s")
		quit()
		return

	var antes := false
	while true:
		await process_frame
		var espacio := Input.is_physical_key_pressed(KEY_SPACE)
		if espacio and not antes:
			inicio.visible = false
			video.stop()
			video.play()
		antes = espacio
		if Input.is_physical_key_pressed(KEY_ESCAPE):
			break
	quit()
