extends Control
# The coin goal, drawn inside the coin plaque of the HUD.
#  - STARS (left): one star at first = the first target. When its coin mark is reached it lights
#    up, and a second star appears next to it as the next target, then a third. A lit star is
#    gold, the star you are working towards is dim.
#  - BAR (inside the plaque, under the number): fills towards the current target. When a target is
#    reached the bar stretches to fit the next one (the earlier mark slides back). After 3 stars
#    it simply stays full.
# Pixel-blocky, like the rest of the HUD.

const EDGE := Color("1f130b")
const TRACK := Color("1b100a")
const FILL := Color("f5b223")
const FILL_LIGHT := Color("ffe27a")
const STRIP := Color("1f130b")
const STAR_ON := Color("ffd23c")
const STAR_ON_LIGHT := Color("fff1a0")
const STAR_OFF := Color("7a6650")
const PX := 3.0

# where things sit, in this control's own coordinates (it is placed over the coin plaque)
const BAR_RECT := Rect2(94, 40, 112, 12)
const STAR_Y := 28.0
const STAR_X0 := 24.0
const STAR_STEP := 28.0
const STAR_R := 11.0

var coins := 0
var target := 1
var marks: Array[int] = [1, 1, 1]   # coins that earn star 1, 2 and 3
var shown_coins := 0.0              # the fill eases towards `coins`
var shown_scale := 1.0              # what a full bar means right now; eases between milestones
var stars := 0
var pop_k := -1                      # the star that just changed, for its little pop
var pop_t := 0.0

func set_progress(new_coins: int, new_target: int):
	if new_target != target:
		target = maxi(1, new_target)
		for k in 3:
			marks[k] = _coins_for_star(k + 1, target)
		shown_scale = float(marks[0])
		shown_coins = 0.0
	coins = new_coins
	var new_stars := Game.stars_for(coins, target)
	if new_stars != stars:
		pop_k = maxi(new_stars - 1, 0)   # the star that just lit (and the next one that appears) pop
		pop_t = 0.0
		stars = new_stars
		queue_redraw()

# The fewest coins that earn `star` stars (asks Game.stars_for so the two never disagree).
func _coins_for_star(star: int, tgt: int) -> int:
	var c := tgt
	while Game.stars_for(c, tgt) < star and c < tgt * 4:
		c += 1
	return c

func _goal_scale() -> float:
	return float(marks[mini(stars, 2)])   # the next star's mark; after 3 stars, the last one

func _process(delta):
	var changed := false
	var goal := _goal_scale()
	var k := 1.0 - pow(0.0005, delta)       # frame-rate independent easing
	var new_scale := lerpf(shown_scale, goal, k)
	var new_coins := lerpf(shown_coins, float(coins), k)
	if absf(new_scale - shown_scale) > 0.01 or absf(new_coins - shown_coins) > 0.01:
		shown_scale = new_scale
		shown_coins = new_coins
		changed = true
	if pop_k >= 0:
		pop_t += delta
		changed = true
		if pop_t > 0.4:
			pop_k = -1
	if changed:
		queue_redraw()

func _draw():
	_draw_bar()
	# a star for every target so far: the lit ones, plus the one being worked towards
	for k in mini(stars + 1, 3):
		var r := STAR_R
		if pop_k >= 0 and (k == pop_k or k == pop_k + 1):
			r *= 1.0 + 0.45 * maxf(0.0, 1.0 - pop_t / 0.3)
		_star(Vector2(STAR_X0 + float(k) * STAR_STEP, STAR_Y), r, k < stars)

func _draw_bar():
	var bar := BAR_RECT
	draw_rect(bar, EDGE)
	var inner := bar.grow(-2.0)
	draw_rect(inner, TRACK)
	var frac := clampf(shown_coins / maxf(shown_scale, 1.0), 0.0, 1.0)
	var w := roundf(inner.size.x * frac / 2.0) * 2.0
	if w > 0.0:
		draw_rect(Rect2(inner.position, Vector2(w, inner.size.y)), FILL)
		draw_rect(Rect2(inner.position, Vector2(w, 2.0)), FILL_LIGHT)
	# a thin strip where each star already earned sat (the bar was stretched past them)
	for k in mini(stars, 2):
		var x := inner.position.x + inner.size.x * float(marks[k]) / maxf(shown_scale, 1.0)
		x = minf(roundf(x / 2.0) * 2.0, inner.end.x - 2.0)
		draw_rect(Rect2(x, inner.position.y, 2.0, inner.size.y), STRIP)

func _star(c: Vector2, r: float, on: bool):
	var outer := _star_points(c, r + 2.5)
	draw_colored_polygon(outer, EDGE)
	draw_colored_polygon(_star_points(c, r), STAR_ON if on else STAR_OFF)
	if on:
		draw_colored_polygon(_star_points(c + Vector2(-1.0, -1.5), r * 0.5), STAR_ON_LIGHT)

func _star_points(c: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI / 2.0 + float(i) * PI / 5.0
		var rr := r if i % 2 == 0 else r * 0.46
		pts.append(Vector2(roundf(c.x + cos(a) * rr), roundf(c.y + sin(a) * rr)))
	return pts
