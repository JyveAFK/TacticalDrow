class_name Blast
extends Node3D
## What an explosive grenade or a flashbang looks and sounds like. Made at the start and used again, so nothing is made in the middle of a fight (Grenades).

const FLT_LIGHT_SECONDS: float = 0.4

var bolBright: bool = false
var fltSince: float = 100.0
var nodLight: OmniLight3D
var arrBits: Array[GPUParticles3D] = []
var nodSound: AudioStreamPlayer3D


## bolFlash: a flashbang, or else an explosion.
func make(bolFlash: bool) -> void:
	bolBright = bolFlash
	nodLight = OmniLight3D.new()
	nodLight.light_color = Color(0.9, 0.95, 1.0) if bolFlash else Color(1.0, 0.6, 0.25)
	nodLight.omni_range = 22.0 if bolFlash else 15.0
	nodLight.visible = false
	add_child(nodLight)
	if bolFlash:
		arrBits.append(_bits(8, 0.16, Vector2(0.0, 0.6), Vector2(1.2, 2.4), [Color(4.0, 4.0, 4.4, 1.0), Color(2.0, 2.2, 3.0, 0.0)], true, 0.0))
		arrBits.append(_bits(10, 1.1, Vector2(0.3, 1.2), Vector2(0.5, 1.0), [Color(0.7, 0.7, 0.72, 0.35), Color(0.6, 0.6, 0.62, 0.0)], false, 0.4))
	else:
		arrBits.append(_bits(18, 0.38, Vector2(2.0, 8.0), Vector2(1.0, 2.2), [Color(5.0, 3.0, 1.2, 1.0), Color(2.5, 0.5, 0.05, 0.0)], true, 0.0))
		arrBits.append(_bits(26, 2.4, Vector2(0.8, 4.0), Vector2(1.0, 2.2), [Color(0.09, 0.08, 0.08, 0.75), Color(0.14, 0.13, 0.13, 0.0)], false, 0.5))
		arrBits.append(_bits(36, 0.8, Vector2(6.0, 17.0), Vector2(0.05, 0.12), [Color(5.0, 2.6, 0.8, 1.0), Color(2.0, 0.4, 0.0, 0.0)], true, -9.8))
	for nodBits: GPUParticles3D in arrBits:
		add_child(nodBits)
	nodSound = AudioStreamPlayer3D.new()
	nodSound.stream = load("res://drow/sound/flashbang.wav" if bolFlash else "res://drow/sound/explosion.wav") as AudioStream
	nodSound.bus = &"Effects"
	nodSound.unit_size = 22.0
	nodSound.max_distance = 400.0
	add_child(nodSound)


func go(vc3At: Vector3) -> void:
	global_position = vc3At + Vector3.UP * 0.25
	fltSince = 0.0
	for nodBits: GPUParticles3D in arrBits:
		nodBits.restart()
	nodSound.pitch_scale = randf_range(0.94, 1.06)
	nodSound.play()


## For another go: no smoke or sparks left of it.
func clear() -> void:
	fltSince = FLT_LIGHT_SECONDS
	nodLight.visible = false
	for nodBits: GPUParticles3D in arrBits:
		nodBits.restart()
		nodBits.emitting = false
	nodSound.stop()


func _process(fltDelta: float) -> void:
	fltSince += fltDelta
	nodLight.visible = fltSince < FLT_LIGHT_SECONDS
	nodLight.light_energy = (16.0 if bolBright else 9.0) * pow(maxf(1.0 - fltSince / FLT_LIGHT_SECONDS, 0.0), 2.0)


## Round blots flying apart: how many, for how long, how fast, how big, from which colour to which. fltRise: what pulls them up, or down.
static func _bits(intMany: int, fltLast: float, vc2Fast: Vector2, vc2Big: Vector2, arrColours: Array[Color], bolGlows: bool, fltRise: float) -> GPUParticles3D:
	var matFlow: ParticleProcessMaterial = ParticleProcessMaterial.new()
	matFlow.direction = Vector3.UP
	matFlow.spread = 110.0
	matFlow.initial_velocity_min = vc2Fast.x
	matFlow.initial_velocity_max = vc2Fast.y
	matFlow.damping_min = 0.0 if fltRise < 0.0 else vc2Fast.y * 0.9 / fltLast
	matFlow.damping_max = matFlow.damping_min
	matFlow.gravity = Vector3(0.0, fltRise, 0.0)
	matFlow.scale_min = vc2Big.x
	matFlow.scale_max = vc2Big.y
	matFlow.angle_max = 360.0
	var resFade: Gradient = Gradient.new()
	resFade.colors = PackedColorArray(arrColours)
	var texFade: GradientTexture1D = GradientTexture1D.new()
	texFade.use_hdr = true
	texFade.gradient = resFade
	matFlow.color_ramp = texFade
	var resRound: Gradient = Gradient.new()
	resRound.colors = PackedColorArray([Color.WHITE, Color(1.0, 1.0, 1.0, 0.0)])
	var texRound: GradientTexture2D = GradientTexture2D.new()
	texRound.gradient = resRound
	texRound.fill = GradientTexture2D.FILL_RADIAL
	texRound.fill_from = Vector2(0.5, 0.5)
	texRound.fill_to = Vector2(1.0, 0.5)
	var matBlot: StandardMaterial3D = StandardMaterial3D.new()
	matBlot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	matBlot.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	matBlot.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if bolGlows else BaseMaterial3D.BLEND_MODE_MIX
	matBlot.vertex_color_use_as_albedo = true
	matBlot.albedo_texture = texRound
	matBlot.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	matBlot.billboard_keep_scale = true
	matBlot.proximity_fade_enabled = vc2Big.x > 0.3
	matBlot.proximity_fade_distance = 0.5
	var mshBlot: QuadMesh = QuadMesh.new()
	mshBlot.material = matBlot
	var nodOut: GPUParticles3D = GPUParticles3D.new()
	nodOut.process_material = matFlow
	nodOut.draw_pass_1 = mshBlot
	nodOut.amount = intMany
	nodOut.lifetime = fltLast
	nodOut.explosiveness = 1.0
	nodOut.one_shot = true
	nodOut.emitting = false
	nodOut.local_coords = true
	nodOut.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodOut.visibility_aabb = AABB(Vector3.ONE * -12.0, Vector3.ONE * 24.0)
	return nodOut
