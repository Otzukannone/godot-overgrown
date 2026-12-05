extends Node2D
# Natural edges of the main plow, drawn FLAT on the field plane so they slant exactly
# like the plots: a raised cliff along the left end of the map and a dirt path that runs
# in from the top left, along the back and down the left side of the field.
# level.gd adds this under FieldPlane/Plots and fills in the shapes (flat coordinates).

const ROCK := {
	"green": Color("7a6a58"), "island": Color("8c7a5e"), "desert": Color("b58a58"),
	"winter": Color("9fb2c4"), "battle": Color("4a4240"),
}
const DIRT := {
	"green": Color("b88a52"), "island": Color("dcc48e"), "desert": Color("d6ab72"),
	"winter": Color("c8b9a4"), "battle": Color("6e5846"),
}

var theme_id := "green"
var ground := Color("4caf50")
var cliff := PackedVector2Array()   # the top of the high ground
var path_pts := PackedVector2Array()
var path_width := 46.0

func _draw():
	var dirt: Color = DIRT.get(theme_id, DIRT["green"])
	var rock: Color = ROCK.get(theme_id, ROCK["green"])
	if path_pts.size() > 1:
		draw_polyline(path_pts, dirt.darkened(0.3), path_width + 8.0)
		draw_polyline(path_pts, dirt, path_width)
		draw_polyline(path_pts, dirt.lightened(0.1), path_width * 0.45)
		for p in path_pts:
			draw_circle(p, path_width / 2.0 + 4.0, dirt.darkened(0.3))
		for p in path_pts:
			draw_circle(p, path_width / 2.0, dirt)
	if cliff.size() > 2:
		# the rock face: the same shape pushed right and down, drawn first
		var face := PackedVector2Array()
		for p in cliff:
			face.append(p + Vector2(34, 34))
		draw_colored_polygon(face, rock.darkened(0.2))
		draw_colored_polygon(cliff, ground.lightened(0.14))
		# strata on the face and a lit lip along the edge
		var edge_x := cliff[0].x
		var y0 := cliff[0].y
		var y1 := cliff[1].y
		draw_rect(Rect2(edge_x - 6.0, y0, 6.0, y1 - y0), ground.lightened(0.3))
		draw_rect(Rect2(edge_x, y0 + 34.0, 34.0, y1 - y0), rock.darkened(0.2))
		var y := y0 + 50.0
		var i := 0
		while y < y1 + 34.0:
			draw_rect(Rect2(edge_x + 4.0 + (i % 3) * 3.0, y, 22.0, 4.0), rock.lightened(0.18))
			draw_rect(Rect2(edge_x + 9.0, y + 18.0, 14.0, 3.0), rock.darkened(0.4))
			y += 44.0
			i += 1
