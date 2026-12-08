extends RefCounted
## Card illustrations are rasterized once per card type, at native UI size.
const PATHS = {
	"sword":"M11 47l9-12-5-5 3-3 5 4L42 6l7-3-2 9-20 23 5 5-3 3-6-5-9 12z",
	"spear":"M9 49l25-30-2-5L49 3l-6 18-6 1-26 30z",
	"hatchet":"M12 49l22-36 4 2-20 37z M26 18l7-13q6 5 18 4l-1 13q-12 5-24-4z",
	"club":"M13 48l13-20q-2-4 1-9L38 5q5-6 11 0t2 11L39 32q-3 4-8 2L18 52z",
	"shield":"M10 9q9 2 18-5 10 7 19 5l-2 23q-4 10-17 18Q14 42 12 32z M28 12v29m-12-18h24",
	"bow":"M13 6q42 14 13 42L13 6z M8 38l37-21m-9-1 10 0-4 9",
	"stone":"M9 32l5-15 16-7 14 6 6 18-11 10-20 1z M15 20l12 6 15-7m-15 7-2 13",
	"pot":"M19 8h19l-4 8q2 7 9 12 8 16-7 21H21Q6 43 15 29q10-8 8-13z M17 30q12 6 24 0",
	"dung":"M8 42q-4-9 6-13-3-7 8-11 5-3 4-12 13 4 11 16 10 1 9 11 9 7-1 13-20 7-37-4z",
	"spike-pit":"M4 41q8-15 24-16 16 1 25 16-22 13-49 0z M12 39l4-20 6 19m1 0 4-27 5 27m3-2 5-17 3 16",
	"bear-trap":"M5 27l9 6-2-12 9 9 2-14 6 12 7-13 1 14 10-7-3 12 8-4q-5 18-24 18T5 27z M23 39h12",
	"lightning":"M34 4L12 31h14l-7 21 27-33H32z",
	"lightning-rain":"M18 20q-8 0-6-7t11-6q8-9 15 2 11-1 11 9z M17 25l-8 13h6l-4 9 13-16h-6l5-6z M35 24l-8 13h6l-5 13 16-21h-9l4-5z",
	"divine-wrath":"M28 3l4 12 9-8-2 12 14-2-10 9 9 6-14 1 5 13-11-7-4 14-4-14-11 7 5-13-14-1 9-6-10-9 14 2-2-12 9 8z",
	"bloodlust":"M10 35L8 20l7 3 2-13 5 2 3 11 4-18 7 2-1 16 8-9 5 4-6 21-12 9-13-3z",
	"growth":"M28 49V18 M27 35Q5 36 8 17q19-2 19 18z M29 26q0-20 20-21 3 20-20 21z M17 49h24",
	"intuition":"M3 28Q28 0 53 28 28 55 3 28z M34 28a6 6 0 1 1-12 0 6 6 0 1 1 12 0 M28 5V1m-13 8-3-5m29 5 3-5",
	"deliberate":"M4 16l13-5 12 30-13 5z M35 10l14 5-10 30-14-5z M20 5h17v36H20z M28 15l4 7-4 7-4-7z"
}
static var icons: Dictionary = {}

static func icon(id: String, color: String) -> Texture2D:
	if not icons.has(id):
		var path: String = PATHS.get(id,"")
		var svg = '<svg xmlns="http://www.w3.org/2000/svg" width="56" height="56" viewBox="0 0 56 56"><path d="%s" fill="%s" fill-opacity=".28" stroke="%s" stroke-width="2.2" stroke-linejoin="round" stroke-linecap="round"/></svg>' % [path,color,color]
		var image = Image.new()
		if image.load_svg_from_string(svg) == OK:
			icons[id] = ImageTexture.create_from_image(image)
	return icons.get(id)
