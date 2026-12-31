class_name TowerRooms
extends RefCounted
## The hand-made rooms of the wide building (WidePlan), drawn in letters: one letter is one square metre. Change one, or copy one and draw your own; then run
## godot --headless --path . -s drow/tools/check_rooms.gd, which says what is wrong with a drawing.
##
## The first row is the window side, the last one the corridor. A room is 11 letters wide (23 for one twice as wide) and 10 rows deep. It is also used
## mirrored. What each letter is:
##   .  floor              ^  door, in the last row (of a room in the middle, "core", also in the first); keep the floor before it free
##   -  wall along         |  wall across        +  where the two meet      #  thick metal wall
##   =  glass along        H  glass across
##   d  desks (two rows of letters: back to back)                          t  table           b  bar, counter
##   r  server rack        k  cabinet, shelf     l  laboratory bench       T  glass tank with something in it
##   c  low crate          C  high crate         p  plants                 P  pillar
##   s  sofa               B  bed                a  altar                  S  the cameras' switch
##   O  the computer with the data               e  a camera that looks at it
## Openings in a wall need two metres. The two letters at each end of rows 5 and 6 stay free: there may be a door to the next room.

enum Kind { OFFICES, LABS, FLATS, SERVERS, GUARDS, STORES, BOARD, EMPTY, CORE, SECURITY, VAULT }

const INT_WIDE: int = 11
const INT_WIDER: int = 23
const INT_DEEP: int = 10


class Room:
	extends RefCounted
	var strName: String = ""
	var enmKind: Kind = Kind.OFFICES
	## No wall to the corridor.
	var bolOpen: bool = false
	var arrRows: Array[String] = []

	func wide() -> int:
		return arrRows[0].length()


## What the screen calls a floor full of them, and the colour of its lamps.
const DIC_NAMES: Dictionary[Kind, String] = { Kind.OFFICES: "Offices", Kind.LABS: "Laboratories", Kind.FLATS: "Apartments", Kind.SERVERS: "Servers",
	Kind.GUARDS: "Guards' quarters", Kind.STORES: "Stores", Kind.BOARD: "Executive floor", Kind.EMPTY: "Empty floor", Kind.VAULT: "Vault" }
const DIC_LAMPS: Dictionary[Kind, Color] = { Kind.OFFICES: Color(0.8, 0.9, 1.0), Kind.LABS: Color(0.72, 1.0, 0.86), Kind.FLATS: Color(0.86, 0.62, 1.0),
	Kind.SERVERS: Color(0.45, 0.75, 1.0), Kind.GUARDS: Color(1.0, 0.95, 0.82), Kind.STORES: Color(1.0, 0.85, 0.6), Kind.BOARD: Color(1.0, 0.72, 0.5),
	Kind.EMPTY: Color(0.5, 0.56, 0.72), Kind.VAULT: Color(1.0, 0.45, 0.4) }

static var arrAll: Array[Room] = []


static func all() -> Array[Room]:
	if arrAll.is_empty():
		_draw_all()
	return arrAll


static func of(enmKind: Kind, intWide: int) -> Array[Room]:
	return all().filter(func(objRoom: Room) -> bool: return objRoom.enmKind == enmKind and objRoom.wide() == intWide)


static func _room(enmKind: Kind, strName: String, arrRows: Array[String], bolOpen: bool = false) -> void:
	var objRoom: Room = Room.new()
	objRoom.enmKind = enmKind
	objRoom.strName = strName
	objRoom.arrRows = arrRows
	objRoom.bolOpen = bolOpen
	arrAll.append(objRoom)


static func _draw_all() -> void:
	# ------------------------------------------------------------ offices
	_room(Kind.OFFICES, "desks", [
		"...........",
		".dddd.dddd.",
		".dddd.dddd.",
		"...........",
		"...........",
		"...........",
		".dddd.dddd.",
		".dddd.dddd.",
		"...........",
		"..^.....^.."])
	_room(Kind.OFFICES, "team room", [
		"kk.......kk",
		"...dd.dd...",
		"...dd.dd...",
		"...dd.dd...",
		"...dd.dd...",
		"...........",
		"...........",
		"pp.......kk",
		"...........",
		".....^....."])
	_room(Kind.OFFICES, "meeting room", [
		"...........",
		"...........",
		"...ttttt...",
		"...ttttt...",
		"...ttttt...",
		"...........",
		"...........",
		"===....====",
		"...........",
		".^.......^."])
	_room(Kind.OFFICES, "two offices", [
		"k....|....k",
		".ddd.|.ddd.",
		".....|.....",
		".....|.....",
		"...........",
		"...........",
		"-..--+--..-",
		"...........",
		"...........",
		"...^...^..."])
	_room(Kind.OFFICES, "open desks", [
		"...........",
		".dddd..dd..",
		".dddd..dd..",
		".......dd..",
		"...........",
		"...........",
		"..pppp.....",
		"......dddd.",
		"......dddd.",
		"..........."], true)
	_room(Kind.OFFICES, "trading floor", [
		".......................",
		"..ddddddd....ddddddd...",
		"..ddddddd....ddddddd...",
		".......................",
		".......................",
		"..ddddddd....ddddddd...",
		"..ddddddd....ddddddd...",
		".......................",
		"P....pp.........pp....P",
		"......................."], true)
	# ------------------------------------------------------------ laboratories
	_room(Kind.LABS, "benches", [
		"k.........k",
		"..lllllll..",
		"...........",
		"...........",
		"...lllll...",
		"...lllll...",
		"...........",
		"kk.......kk",
		"...........",
		"....^......"])
	_room(Kind.LABS, "tanks", [
		"...........",
		".TT.TT.TT..",
		".TT.TT.TT..",
		"...........",
		"...........",
		"...........",
		".TT..lll...",
		".TT..lll...",
		"...........",
		".......^..."])
	_room(Kind.LABS, "behind glass", [
		"...........",
		"..TT...ll..",
		"..TT...ll..",
		".......ll..",
		"...........",
		"...........",
		"====...====",
		"...........",
		"kk.......kk",
		"....^......"])
	_room(Kind.LABS, "cold store", [
		"kkkk...kkkk",
		"...........",
		"...........",
		".kkk...kkk.",
		"...........",
		"...........",
		".kkk...kkk.",
		"...........",
		"...........",
		".....^....."])
	_room(Kind.LABS, "main laboratory", [
		"k.....................k",
		"..lllll...TTT...lllll..",
		"..lllll...TTT...lllll..",
		"..........TTT..........",
		".......................",
		".......................",
		"...ll...........ll.....",
		"...ll..=======..ll.....",
		".......................",
		"...^...............^..."])
	# ------------------------------------------------------------ apartments
	_room(Kind.FLATS, "apartment", [
		"BB...|..sss",
		"BB...|.....",
		".....|..tt.",
		"k..........",
		"...........",
		"...........",
		"--..-+.....",
		".....|...bb",
		".....|...bb",
		"..^....^..."])
	_room(Kind.FLATS, "two bedrooms", [
		"BB...|...BB",
		"BB...|...BB",
		"k....|....k",
		"-..--+--..-",
		"...........",
		"...........",
		"...sss.....",
		"...........",
		"bb..tt...pp",
		"......^...."])
	_room(Kind.FLATS, "studio", [
		"p........BB",
		"...ss....BB",
		"...........",
		"...tt...|..",
		"........|..",
		"...........",
		"...........",
		"bbbb.....kk",
		"...........",
		".....^....."])
	_room(Kind.FLATS, "common room", [
		"pp.......pp",
		"..sss......",
		".......tt..",
		"..tt...tt..",
		"...........",
		"...........",
		"..sss...ss.",
		"...........",
		"P.........P",
		"..........."], true)
	_room(Kind.FLATS, "penthouse", [
		"BBB...|................",
		"BBB...|...sssss.....pp.",
		"......|................",
		"k.........tttt....tttt.",
		".......................",
		".......................",
		"k.....|...sssss........",
		"--..--+..........bbbbb.",
		".......................",
		"....^.........^........"])
	# ------------------------------------------------------------ servers
	_room(Kind.SERVERS, "racks along", [
		"...........",
		".rrrr.rrrr.",
		"...........",
		"..rrrrrrr..",
		"...........",
		"...........",
		"..rrrrrrr..",
		"...........",
		"...........",
		"..^.....^.."])
	_room(Kind.SERVERS, "racks across", [
		"...........",
		".r..r..r...",
		".r..r..r..r",
		".r..r..r..r",
		"....r......",
		"...........",
		".r..r..r..r",
		".r..r..r..r",
		"...........",
		".....^....."])
	_room(Kind.SERVERS, "control room", [
		"rr.......rr",
		"...........",
		"..ddddddd..",
		"...........",
		"...........",
		"...........",
		"..ddddddd..",
		"...........",
		"...........",
		".^.......^."])
	_room(Kind.SERVERS, "server hall", [
		".......................",
		".rrrrrr..rrrrr..rrrrrr.",
		".......................",
		"..rrrrr..rrrrr..rrrrr..",
		".......................",
		".......................",
		"..rrrrr..rrrrr..rrrrr..",
		".......................",
		".......................",
		"...^.......^.......^..."])
	# ------------------------------------------------------------ guards' quarters
	_room(Kind.GUARDS, "bunks", [
		"BB.BB.BB.BB",
		"BB.BB.BB.BB",
		"...........",
		"...........",
		"...........",
		"...........",
		"BB.......BB",
		"BB..kkk..BB",
		"...........",
		"...^......."])
	_room(Kind.GUARDS, "canteen", [
		"bbbbbbb....",
		"...........",
		"...........",
		"..tttttt...",
		"...........",
		"...........",
		"..tttttt...",
		"...........",
		"...........",
		"........^.."])
	_room(Kind.GUARDS, "armoury", [
		"kkkk...kkkk",
		"...........",
		"..cc...cc..",
		"..cc...cc..",
		"...........",
		"...........",
		"=====..====",
		"...........",
		"bbb........",
		"......^...."])
	_room(Kind.GUARDS, "gym", [
		"kk.......kk",
		"...........",
		"..cc..C....",
		"......C.bb.",
		"...........",
		"...........",
		"..bb..cc...",
		"...........",
		"P.........P",
		"..........."], true)
	# ------------------------------------------------------------ stores
	_room(Kind.STORES, "crates", [
		"CC...cc..CC",
		"CC.......CC",
		"....CC.....",
		"....CC.....",
		"...........",
		"...........",
		".cc....CC..",
		".cc....CC..",
		"...........",
		".....^....."])
	_room(Kind.STORES, "shelves", [
		"...........",
		".kkkk.kkkk.",
		"...........",
		".kkkk.kkkk.",
		"...........",
		"...........",
		".kkkk.kkkk.",
		"...........",
		"...........",
		"..^.....^.."])
	_room(Kind.STORES, "loading bay", [
		"CC..CC...cc",
		"CC..CC...cc",
		"...........",
		"...........",
		"...cc......",
		"...cc......",
		"......CC...",
		".cc...CC...",
		".cc......cc",
		"..........."], true)
	_room(Kind.STORES, "warehouse", [
		"CC...CC..cc....CC...CC.",
		"CC...CC..cc....CC...CC.",
		".......................",
		"...cc......CC....cc....",
		"...cc......CC..........",
		".......................",
		"..CCC...cc.....CC..cc..",
		"..CCC...cc.....CC..cc..",
		".......................",
		"...^...............^..."])
	# ------------------------------------------------------------ the executive floor
	_room(Kind.BOARD, "lounge", [
		"pp.......pp",
		"..sss.sss..",
		"...........",
		"..ttt.ttt..",
		"...........",
		"...........",
		"P..sss....P",
		"...........",
		"pp.......pp",
		"..........."], true)
	_room(Kind.BOARD, "bar", [
		"kkkkkk...pp",
		"...........",
		".bbbbbb....",
		"...........",
		"...........",
		"...........",
		"..tt...tt..",
		"..tt...tt..",
		"...........",
		"....^......"])
	_room(Kind.BOARD, "director", [
		"p.........p",
		"...ddddd...",
		"...........",
		"...........",
		"...........",
		"...........",
		"..ss.tt.ss.",
		"...........",
		"kk.......kk",
		".....^....."])
	_room(Kind.BOARD, "boardroom", [
		"pp...................pp",
		".......................",
		"....ttttttttttttttt....",
		"....ttttttttttttttt....",
		"....ttttttttttttttt....",
		".......................",
		".......................",
		"P...pp....bbb....pp...P",
		".......................",
		".....^...........^....."])
	_room(Kind.BOARD, "shrine", [
		"P...aaa...P",
		"....aaa....",
		"...........",
		"...........",
		"...........",
		"...........",
		"P.........P",
		"...........",
		"--..--..---",
		"..^........"])
	# ------------------------------------------------------------ an empty floor
	_room(Kind.EMPTY, "nothing", [
		"...........",
		"...........",
		"...P...P...",
		"...........",
		"...........",
		"...........",
		"...P...P...",
		"...........",
		"...........",
		"..........."], true)
	_room(Kind.EMPTY, "left behind", [
		".....c.....",
		"...........",
		"..kk.......",
		"........cc.",
		"...........",
		"...........",
		"-----......",
		"....|...dd.",
		"...........",
		".......^..."])
	_room(Kind.EMPTY, "half built", [
		"cc...|.....",
		"cc...|.....",
		".....|...CC",
		".........CC",
		"...........",
		"...........",
		"..--+......",
		"....|..cc..",
		"....|......",
		"..........."], true)
	# ------------------------------------------------------------ in the middle, on any floor
	_room(Kind.CORE, "lobby", [
		"...........",
		"...........",
		"..ppp.ppp..",
		"...........",
		"...........",
		"...........",
		"...........",
		"..ss...ss..",
		"...........",
		"..........."], true)
	_room(Kind.CORE, "pillars", [
		"...........",
		"...........",
		"..P..p..P..",
		".....p.....",
		"...........",
		"...........",
		".....p.....",
		"..P..p..P..",
		"...........",
		"..........."], true)
	_room(Kind.CORE, "kitchen", [
		"..^........",
		"...........",
		"bbbb.....kk",
		"...........",
		"...........",
		"...........",
		"...ttt...bb",
		"...ttt.....",
		"...........",
		"........^.."])
	_room(Kind.CORE, "copy room", [
		"........^..",
		"...........",
		"kkkk...kkkk",
		"...........",
		"...........",
		"...........",
		"kkk..cc..kk",
		"...........",
		"...........",
		"..^........"])
	_room(Kind.CORE, "waiting room", [
		".....^.....",
		"...........",
		"pp.......pp",
		"...sssss...",
		"...........",
		"...........",
		"...sssss...",
		"pp.......pp",
		"...........",
		".....^....."])
	_room(Kind.CORE, "briefing room", [
		".^.........",
		"...........",
		"...bbbbb...",
		"...........",
		"...tt.tt...",
		"...tt.tt...",
		"...........",
		"...tt.tt...",
		"...........",
		".........^."])
	# ------------------------------------------------------------ where the cameras are watched, and the vault
	_room(Kind.SECURITY, "security", [
		"rr..S..rrrr",
		"...........",
		"...........",
		"...........",
		"...........",
		"...........",
		"..ddddddd..",
		"...........",
		"...........",
		"..^........"])
	_room(Kind.VAULT, "vault", [
		".......................",
		".cc..C..#######..C..cc.",
		".cc..C..#..O..#..C..cc.",
		"........#.....#........",
		"..............#........",
		"..............#........",
		".cc..C..#..e..#..C..cc.",
		".cc..C..##...##..C..cc.",
		".......................",
		"...^......^........^..."])


## Beside a way down, on the side away from it: five letters wide; the way down is to the right. Never a wall across.
const ARR_LOBBIES: Array[Array] = [
	["pp...", ".....", "..ss.", ".....", ".....", ".....", ".....", "..ss.", ".....", "....."],
	["kk...", ".....", "..cc.", ".....", ".....", ".....", ".....", ".....", "cc...", "....."],
	["P....", ".....", ".....", "..pp.", ".....", ".....", ".....", "bbb..", ".....", "....."],
	[".....", "..C..", ".....", ".....", ".....", ".....", ".....", "..cc.", ".....", "....."]]
