class_name Ombre
extends RefCounted
## Petite ombre ovale douce sous les personnages (texture générée une fois).

static var _tex: ImageTexture


static func texture() -> ImageTexture:
	if _tex == null:
		var img := Image.create(12, 5, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		for y in 5:
			for x in 12:
				var dx := (x - 5.5) / 5.5
				var dy := (y - 2.0) / 2.2
				if dx * dx + dy * dy <= 1.0:
					img.set_pixel(x, y, Color(0, 0, 0, 0.32))
		_tex = ImageTexture.create_from_image(img)
	return _tex
