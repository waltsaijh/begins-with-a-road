extends Node
# Only runs in the private capture project. Frames are indexed from zero.
var level
var cp
var tm
var cam
var wave
var take: String
var f := -1
var look := false
var deck := {}
var pick := Vector3i.ZERO
var first := ["直線哨塔",10,0,0]
var second := ["直路空艇舷炮",14,0,2]
var third := ["L型迫擊砲",12,1,0]
var units := []
var marks := []
var limit := 1

func _ready():
	process_mode = PROCESS_MODE_ALWAYS
	take = OS.get_cmdline_user_args()[0]
	look = take.begins_with("look")
	take = take.trim_prefix("look")
	TranslationServer.set_locale("zh_TW")
	seed(23)
	AudioServer.set_bus_mute(AudioServer.get_bus_index("BGM"), true)
	level = load("res://scenes/levels/first_campaign.tscn" if take=="dawn" else "res://scenes/level.tscn").instantiate()
	cp = level.get_node("CardPlacement")
	cp.initial_card_count = 0
	add_child(level)
	tm = level.get_node("TowerMap")
	cam = level.get_node("Camera3D")
	wave = level.get_node("EnemyWave")
	cam.set_process(false)
	cam.set_process_unhandled_input(false)
	for c in cp.get_node("Shop").roll_cards(120):
		deck[c.localized_name()] = c
	if take!="dawn":
		for spec in [first, second, third]: cp.add_card(deck[spec[0]])
	print("STAGE ",get_window().size," ",deck.keys())
	wave.enemy_spawned.connect(func(e):
		units.append(e)
		print("SPAWN ",f," ",e.troop.troop_name," ",e.position))
	for layer in level.find_children("*","CanvasLayer",true,false): layer.hide()
	match take:
		"road":
			limit = 1450
			marks = [140,350,485,558,608,656,704,760,820,891,960,1030,1100,1190,1280,1380,1500]
		"scout":
			limit = 365
		_:
			extras_setup()

func shot(x,z,h,s,az,el):
	cam.focus = Vector3(x,h,z)
	cam.size = s
	cam.azimuth = deg_to_rad(az)
	cam.elevation = deg_to_rad(el)
	cam.update_pose()

func ramp(a,b):
	return smoothstep(float(a),float(b),float(f))

func show_card(spec,rot):
	var i = cp.cards.find(deck[spec[0]])
	if i < 0:
		cp.add_card(deck[spec[0]])
		i = cp.cards.size()-1
	cp.select_card(i,false)
	cp.set_process(false)
	for j in 4:
		if cp.turns == rot: break
		cp.rotate_card(1)
	var cell = Vector3i(spec[1],0,spec[2])
	var err = tm.validate_card(cp.cards[i],cell,cp.turns)
	print("PREVIEW ",f," ",spec," ",cp.turns," ",err)
	if err.is_empty():
		cp.preview.show_at(tm.map,cp.cards[i],cell,cp.turns,true)
		cp.preview_traffic_at(cp.cards[i],cell,cp.turns,true)

func land(spec):
	var cell = Vector3i(spec[1],0,spec[2])
	var result = cp.place_selected(cell)
	print("BUILD ",f," ",spec," ",result," ",tm.last_error)
	if result == null:
		cp.select_card(-1)
		print("REJECT ",spec)
		if take!="scout": get_tree().quit(2)

func build(spec):
	show_card(spec,spec[3])
	land(spec)

func ready_wave(index):
	level.current_wave = index-1
	level._prepare_wave()
	print("WAVE ",index," ",wave.definition.total_count()," ",wave.additional_start_indices)

func road():
	var t = ramp(300,573)
	shot(19.25-8.55*t,1.3-0.8*t,0.6,6.1+0.1*t+2.0*sin(t*PI),-23+46*t,29+19*t)
	if f == 525: show_card(first,0)
	if f == 595: land(first)
	if f >= 680:
		var u = ramp(690,960)
		shot(13.85,0.45,0.1,13.6-1.25*u,22-9*u,48)
		if f == 680:
			cp.hand.show()
			level.get_node("LevelHUD").show()
			level.run_status.show()
		if f == 747: show_card(second,0)
		if f == 788: show_card(second,2)
		if f == 833: land(second)
		if f == 896: show_card(third,0)
		if f == 940: land(third)
		if f == 1015: level._on_start_requested()
		if f == 1100:
			for layer in level.find_children("*","CanvasLayer",true,false): layer.hide()
	if f >= 1100:
		var v = clampf((f-1100.0)/440.0,0,1)
		shot(5.25+5.1*ramp(1140,1350),0.35,0.45,3.2+1.35*v,29-59*v,22+40*v)

func _process(_delta):
	f+=1
	if f%60==0:
		var at := []
		for e in units:
			if is_instance_valid(e) and at.size()<3: at.append(e.position)
		print("FRAME ",f," ",at," hp ",level.base_health)
	if take == "road": road()
	elif take == "home":
		var u=ramp(60,420)
		var t=ramp(378,645)
		shot(18.2+0.55*u-8.05*t,0.25+t*0.25,1.34-0.84*t,7.65-u*0.42-1.03*t+1.8*sin(t*PI),-34+15*u+42*t,27+6*u+15*t)
		if f == 612: show_card(first,0)
		if f == 681: land(first)
	elif take == "dawn": dawn()
	else: extras()
	if look and f in marks:
		RenderingServer.frame_post_draw.connect(snap.bind(f), CONNECT_ONE_SHOT)
	if f>=limit:
		Engine.time_scale = 1
		get_tree().quit()

func snap(idx):
	var img = get_viewport().get_texture().get_image()
	img.resize(768,432,Image.INTERPOLATE_LANCZOS)
	img.save_jpg(ProjectSettings.globalize_path("res://../review/%s%04d.jpg"%[take,idx]),0.94)

func expand(index):
	level.current_wave=index
	level._continue_after_reward()
	var expan=level.expansion
	pick = Vector3i(11,0,-8) if index==4 else Vector3i(16,0,8)
	if expan.candidate(pick).is_empty():
		print("NO ENTRANCE ",pick)
		get_tree().quit(3)
		return
	print("PATH ",pick," ",expan.candidate(pick).proposal.path)
	expan.set_process(false)
	expan.set_process_input(false)
	expan.get_node("Interface").hide()

func confirm():
	if not level.expansion.commit(pick): get_tree().quit(4)
	level.expansion.set_process(true)

var pickup: Vector3
var lens := 6.5
var more = [
	["直線哨塔",13,-6,2],["廣場迫擊砲",13,-4,0],
	["直路交叉火力",17,-2,1],["直路空艇舷炮",19,5,1],
	["直線哨塔",8,0,2],["直線哨塔",19,3,3],
	["L型迫擊砲",17,4,1],["直線哨塔",17,0,2]
]
func extras_setup():
	limit = {"home":795,"dawn":725,"charge":1060,"fork":1080,"siege":1220,"army":1260}.get(take,800)
	for i in range(120,limit,60): marks.append(i)
	if take=="siege": marks.append_array([866,891,932,968,999])
	if take=="charge": marks.append_array([390,450,510,570,630])

func extras():
	if f==75: build(first)
	if f==89: build(second)
	if f==102: build(third)
	if take=="charge":
		if f==130: ready_wave(2)
		if f==150: level._on_start_requested()
		var t = ramp(231,580)
		shot(5.65+5.0*t,0.15,0.53,3.55+1.05*t,-148-62*t,19+18*t)
		if f>=580:
			var u = ramp(560,1060)
			shot(10.35+1.7*u,0.22,0.4,5.45-1.3*u,37-60*u,62-34*u)
		if f==620: Engine.time_scale=0.55
		if f==850: Engine.time_scale=1.0
		return
	var staged = take!="fork"
	if f==(130 if staged else 199): expand(4)
	if not staged and f==247: level.expansion.show_hover(pick)
	if f==(136 if staged else 320): confirm()
	if f==(154 if staged else 438):
		print("ADD ",wave.additional_start_indices)
		build(more[0])
	if f==(172 if staged else 496): build(more[1])
	if f==(188 if staged else 558): build(more[2])
	if not staged:
		var t=ramp(158,567)
		shot(13.7,-2.8,0.3,15.8-3.1*t,-19+51*t,56-11*t)
		if f==624: expand(9)
		if f==660: level.expansion.show_hover(pick)
		if f==722: confirm()
		if f>=615:
			var u=ramp(615,1020)
			shot(14.0,0.3,0.55,17.4-2*u,41+20*u,46-5*u)
		for i in range(3,8):
			if f==805+(i-3)*44: build(more[i])
		return
	if f==210: expand(9)
	if f==221: confirm()
	for i in range(3,8):
		if f==240+(i-3)*13: build(more[i])
	if f==315: ready_wave(13 if take=="siege" else 11)
	if f==330:
		CombatClock.set_speed(get_viewport(),2.0)
		level._on_start_requested()
	if take=="siege":
		if f<758:
			var t = ramp(405,755)
			shot(13,0.4,0.4,14.4-3*t,48-36*t,44-10*t)
		if f==758: CombatClock.set_speed(get_viewport(),1.0)
		if f==1010:
			cam._take_over_boss_frame()
			pickup=cam.focus
			lens=cam.size
		if f>=1010:
			for e in units:
				if is_instance_valid(e) and e.troop.has_tag(&"boss"):
					var u=ramp(1010,1130)
					var pos=pickup.lerp(e.position+Vector3.UP*1.4,u)
					shot(pos.x,pos.z,pos.y,lerp(lens,4.75,u),12-42*ramp(1010,1190),34-14*u)
	else:
		var t=ramp(398,850)
		shot(13,0.1,0.4,15.6-4*t,46+41*t,44-12*t)
		if f>=850:
			var u=ramp(850,1260)
			shot(14.4+2.5*u,0.25,0.5,7.5-2*u,12-37*u,42-18*u)

func dawn():
	if f==30: level.tutorial._on_action(&"skip")
	if f==85: level._on_start_requested()
	var t=ramp(167,614)
	shot(-4.35+5.1*t,-2.5+1.25*t,0.35,4.2-0.65*t,-34+60*t,26+22*t)
	if f==430:
		cp.hand.show()
	if f==495:
		cp.select_card(0,false)
		cp.set_process(false)
		print("AIM ",cp.selected)
	if f>=495 and f<586 and cp.selected>=0:
		var cell=Vector3i(6,0,0)
		cp._spell_ring.show()
		cp._spell_ring.aim(cp.cards[cp.selected].spell,tm.combat,cell,true)
	if f==586 and cp.selected>=0:
		print("TARGETS ",cp.cards[cp.selected].spell.targets_in(tm.combat,Vector3i(6,0,0)).size())
		cp.place_selected(Vector3i(6,0,0))

