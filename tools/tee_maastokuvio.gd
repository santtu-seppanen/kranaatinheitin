extends SceneTree
## Paistaa M91-maastokuvion (looks.gd bake_camo) kuvaksi assets/characters/maastokuvio.png, jotta peli ei paista sitä
## joka käynnistyksessä. Ajo: godot --headless --script res://tools/tee_maastokuvio.gd


func _init() -> void:
	var looks: GDScript = load("res://scripts/looks.gd")
	var img: Image = looks.call("bake_camo")
	img.clear_mipmaps()
	img.save_png("res://assets/characters/maastokuvio.png")
	print("maastokuvio tallennettu")
	quit()
