class_name Pet
extends Fighter
## Somebody of yours who takes a mate's orders, not the Squad's: now the dead a necromancer has raised, later perhaps elementals or robots. It is spent, and the team is spared: it takes no cover, walks
## straight at whoever it is sent at, and stands between them and its owner. Where it is to be: PetPack. What keeps it going, and for how long, is up to whoever made it (Necromancy).

## Sent at somebody, it stops this near to them, metres.
const FLT_NEAR: float = 3.5
## Down, it lies there this long, seconds, and is gone.
const FLT_LIES: float = 4.0
## What it glows like: full of what keeps it going, and nearly out of it.
const COL_FULL: Color = Color(0.12, 1.0, 0.4)
const COL_SPENT: Color = Color(0.9, 0.2, 0.1)

## It went down, whatever did it.
signal ended(nodPet: Pet)

static var shdGlow: Shader

var nodPack: PetPack
## What it is called; empty for one of a crowd.
var strCalled: String = ""
## It lives: those who sense life see it. The dead don't.
var bolAlive: bool = false
## Seconds since it was last refreshed: what it costs to keep goes up with them (Necromancy).
var fltTired: float = 0.0
## For how long there hasn't been enough to keep it, seconds.
var fltStarved: float = 0.0
## One of a crowd: it drops after this long, seconds. INF: it lasts as long as it is kept.
var fltLasts: float = INF
var fltLastsAll: float = INF
var fltLain: float = 0.0
var matGlow: ShaderMaterial


## nodLook: what moves, as for any Fighter; it may have been somebody else's until now. Lying at vc3At, it gets up as soon as it is there.
func setup_pet(nodNewPack: PetPack, resNewFighter: FighterSettings, nodLook: Node3D) -> void:
	nodPack = nodNewPack
	setup_fighter(nodPack.nodSquad.nodFight, nodPack.nodSquad.nodNav, resNewFighter, HitBody.Party.TEAM, nodLook)
	matGlow = ShaderMaterial.new()
	matGlow.shader = _glow_shader()
	for nodPart: Node in nodLook.find_children("*", "MeshInstance3D", true, false):
		(nodPart as MeshInstance3D).material_overlay = matGlow
	glow(1.0)


## 1: full of what keeps it going; 0: about to drop.
func glow(fltShare: float) -> void:
	var colNow: Color = COL_SPENT.lerp(COL_FULL, clampf(fltShare, 0.0, 1.0))
	matGlow.set_shader_parameter("glow", Vector3(colNow.r, colNow.g, colNow.b) * lerpf(0.5, 1.3, clampf(fltShare, 0.0, 1.0)))


static func _glow_shader() -> Shader:
	if shdGlow == null:
		shdGlow = Shader.new()
		shdGlow.code = """shader_type spatial;
render_mode unshaded, blend_add, shadows_disabled, depth_draw_never;
uniform vec3 glow = vec3(0.3, 1.0, 0.55);
void fragment() {
	float rim = 1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	ALBEDO = glow * (rim * rim * 0.55 + 0.02);
}
"""
	return shdGlow


## Out of a body that lies at vc3At: it gets up from there.
func get_up_at(vc3At: Vector3, fltYaw: float) -> void:
	put_at(vc3At, fltYaw)
	nodBody.bolDown = true
	fltFallen = 1.0
	nodBody.get_up(1.0)


## What kept it going is gone.
func drop() -> void:
	if nodBody.bolDown:
		return
	var objEnd: ShotHit = ShotHit.new() # Nobody's.
	objEnd.bolInside = true
	objEnd.fltDamage = 1e6
	objEnd.vc3Way = global_basis.z
	objEnd.vc3At = nodBody.chest()
	nodBody.take_hit(objEnd)


## The glow goes first: a mesh that loses its material while it is being taken down makes the renderer complain.
func _exit_tree() -> void:
	super()
	for nodPart: Node in find_children("*", "MeshInstance3D", true, false):
		(nodPart as MeshInstance3D).material_overlay = null


func _on_downed(objHit: ShotHit) -> void:
	super(objHit)
	glow(0.0)
	ended.emit(self)


## As the team: not before the shooting has started.
func alarm() -> void:
	if nodPack.nodSquad.bolLoose:
		super()


func _tick(fltDelta: float) -> void:
	super(fltDelta)
	if nodBody.bolDown:
		fltLain += fltDelta
		if fltLain > FLT_LIES:
			queue_free()


func _idle(_fltDelta: float) -> void:
	_go(false)


## No cover: on, or where it was told to be, and shooting all the while.
func _fight(_fltDelta: float) -> void:
	var vc3Foe: Vector3 = nodFoe.eye() if bolSees else nodFight.last_seen(nodBody.enmSide, nodFoe) + Vector3.UP * 1.5
	var vc3Off: Vector3 = _flat(vc3Foe)
	bolAims = bolSees
	bolCrouch = false
	_go(bolSees)
	if bolSees or not bolGoing:
		fltFace = atan2(-vc3Off.x, -vc3Off.z)


func _go(bolShoots: bool) -> void:
	bolHurry = nodPack.is_urgent(self)
	bolStrolls = bolShoots and not bolHurry # It can't shoot while it runs.
	go_to(nodPack.place_for(self))


func _shoot(fltDelta: float) -> void:
	if not nodPack.bolDeaf:
		super(fltDelta)


func _search(_vc3Foe: Vector3) -> void:
	pass
