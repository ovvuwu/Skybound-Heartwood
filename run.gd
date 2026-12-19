extends Node2D
var roaming=false

const Atlas=preload('res://bolt.png')
const Book=preload('res://routes.gd')
const NAMES=Book.names
const SKY=Book.colors
var book=Book.new()
var ROUTES=book.routes

var crumbles={}
var landing=0.0
var times={}
var medals={}
var unlocked=0
var ui=0.0
var profile=ConfigFile.new()
func kind(i): return book.kinds[stage][i]
func pad(i): return kind(i)=='c'
func select_route(i):
	stage=posmod(i,10)
	load_route()
	ping(4,1+stage*0.05)
func save_profile():
	if bot: return
	for key in ['times','medals','muted','unlocked','tunes']:
		profile.set_value('relay',key,get(key))
	profile.save('user://fogwood.cfg')
const MINT = Color('75ffe1')
const INK = Color('11172f')
const GOLD = Color('ffe083')
const UP = Vector2.UP
var stage=0
var state='title'
var pos=Vector2.ZERO
var vel=Vector2.ZERO
var floor_id=0
var jumps=0
var grace=0.0
var buffer=0.0
var cam=0.0
var clock=0.0
var elapsed=0.0
var deaths=0
var checkpoint=0
var blocks=[]
var facing=1
var dust=[]
var wait=0.0
var flash=0.0
var best=0.0
var muted=false
var tunes=true
var notes=[]
var beat=0
var next_note=0.0
var bot=false
var target=1
var second=false
var music:AudioStreamPlayer

var touch_mode=OS.has_feature('mobile') or OS.has_feature('android') or OS.has_feature('ios') or DisplayServer.is_touchscreen_available() or OS.has_feature('web') or 'touch' in OS.get_cmdline_user_args()
var eco=false
var fingers={}
func held(code):return fingers.values().has(code) or Input.is_physical_key_pressed(code)
func _ready():
	bot='test' in OS.get_cmdline_user_args()
	if not bot and profile.load('user://fogwood.cfg')==OK:
		for key in ['times','medals','muted','unlocked','tunes']:
			set(key,profile.get_value('relay',key,get(key)))
		stage=unlocked
	for pitch in [440,660,880,110,330,523,587,784,392,294,262,196]:
		var sound=AudioStreamWAV.new()
		sound.mix_rate=22050
		sound.format=AudioStreamWAV.FORMAT_16_BITS
		var data=PackedByteArray()
		data.resize(22050)
		for n in 11025:
			var t=n/22050.0
			var a=TAU*pitch*t
			data.encode_s16(n*2,int((sin(a)+0.24*sin(2*a))*minf(t*95,1.0)*exp(-10*t)*12000))
		sound.data=data
		notes.append(sound)
	music=AudioStreamPlayer.new()
	add_child(music)
	music.volume_db=-19
	load_route()
	bot='test' in OS.get_cmdline_user_args()
	if bot: start()

func ping(id,rate=1.0):
	if muted or bot: return
	var s=AudioStreamPlayer.new()
	add_child(s)
	s.stream=notes[id]
	s.pitch_scale=rate
	s.volume_db=-9
	s.finished.connect(s.queue_free)
	s.play()

func load_route():
	flash=0
	entering=0
	blocks.clear()
	dust.clear()
	clock=0.0
	checkpoint=0
	for r in ROUTES[stage]: blocks.append(Vector2(r[0],r[1]))
	build_walls()
	respawn()

func respawn():
	slide=0
	launch=0
	lock=0
	low=0
	cy=0
	crumbles.clear()
	springs.clear()
	hold=0.
	spring_id=-1
	stamp=-10.0
	kneeling=-1
	rite=0.
	impact=-10.0
	activated.clear()
	pressure.clear()
	boosted=false
	for j in blocks.size(): blocks[j]=Vector2(ROUTES[stage][j][0],ROUTES[stage][j][1])
	landing=0
	pos=blocks[checkpoint]+Vector2(77,0)
	vel=Vector2.ZERO
	floor_id=checkpoint
	jumps=0
	grace=0.1
	buffer=0
	cam=clampf(pos.x-340,0,finish_x()-1000)
	facing=1
	target=checkpoint+1
	second=false
	wait=0

func start():
	if stage>unlocked and not bot: return
	elapsed=0
	deaths=0
	state='run' if bot else 'dock'
	load_route()
	ping(5)

func finish_x(): return ROUTES[stage][-1][0]+320
func width(i): return ROUTES[stage][i][2]
const SLIDE=preload('res://slide.png')
const FLORA=preload('res://forest.png')
const PACK=preload('res://frontier.tres')
const SHEET=preload('res://frontier.png')
const DURATION=0.43
var walls=[]
func biome(): return 0
func cell(n): return Vector2i(n%16,biome()*3+n/16)
func art(at,n): draw_texture_rect_region(SHEET,Rect2(at,Vector2(40,40)),Rect2(Vector2(cell(n))*40,Vector2(40,40)))
func build_walls():
	for w in walls: w.queue_free()
	walls.clear()
	for i in blocks.size():
		var layer=TileMapLayer.new()
		layer.tile_set=PACK
		layer.collision_enabled=false
		layer.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
		layer.show_behind_parent=false
		layer.z_index=0
		add_child(layer)
		walls.append(layer)
		var cols=int(width(i)/40)
		for j in cols:
			for y in 10:
				var n=4+(1 if y>0 else 0)+(8 if j>0 else 0)+(2 if j<cols-1 else 0)
				if n==15: n=16+(j*13+i*17+y*7)%8
				if n==14: n=24+(j*7+i)%8
				
				layer.set_cell(Vector2i(j,y),0,cell(n))
		layer.hide()
var activated={}
var pressure={}
var boosted=false
func kind_at_wind():
	for j in blocks.size():
		if kind(j)=='u' and blocks[j].x<pos.x and pos.x<blocks[j].x+width(j): return true
	return false
func phase(i): return fposmod(clock+i*0.47,3.6)
func ram(i):
	var t=phase(i)
	if t<1.42:return -0.035*smoothstep(1.12,1.42,t)
	if t<1.73:return -0.035+1.035*pow((t-1.42)/0.31,2.6)
	return 1.0-smoothstep(2.65,3.37,t)
func ball(i):
	var a=sin(clock*2.65+i)*0.96
	return center(i)+Vector2(153*sin(a),153*cos(a)-188)
func broken(i):return clock>=crumbles.get(i,INF)
var springs={}
var stamp=-10.0
var impact=-10.0
func fx(stream,volume):
	if muted or bot:return
	var player=AudioStreamPlayer.new()
	player.stream=stream
	player.volume_db=volume
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
func update_devices(dt):
	for j in blocks.size():
		var k=kind(j)
		var base=Vector2(ROUTES[stage][j][0],ROUTES[stage][j][1])
		var prev=blocks[j]
		match k:
			'f':
				if clock>=crumbles.get(j,INF)+1.85:crumbles.erase(j)
			'x':
				if phase(j)>=1.73 and phase(j)-dt<1.73 and absf(center(j).x-pos.x)<760:
					impact=clock
					fx(preload('res://slam.wav'),-2)
					for side in [-1,1]:burst(center(j)+Vector2(60*side,0),Color('d2bb91'),13)
			'h': blocks[j]=base+Vector2(69*sin(clock*1.9+j),0)
			'l': blocks[j]=base+UP*66*sin(clock*2+j)
			't':
				pressure[j]=move_toward(pressure.get(j,0.0),64.0 if floor_id==j else 0.0,dt*76)
				blocks[j]=base+Vector2(0,pressure[j])
			'z':
				if floor_id==j and not activated.has(j): activated[j]=clock
				blocks[j]=base+Vector2(0,clampf(clock-activated.get(j,clock)-0.38,0,1)*470)
		if floor_id==j: pos+=blocks[j]-prev
func danger(i):
	var k=kind(i)
	var p=center(i)
	var dx=absf(pos.x-p.x)
	var hit=pos+UP*(17 if slide>0 else 27)
	match k:
		'x': return dx<69 and pos.y-(33 if slide>0 else 56)<p.y-315+315*ram(i)
		'y': return dx<18*laser_power(i) and laser_power(i)>0.30
		'o': return ball(i).distance_to(hit)<44
		'w': return saw_hit(p,slide)
	return false

var slide=0.0
var lock=0.0
var cy=0.0
var low=0.0
var launch=0.0
func pit(i): return ROUTES[stage][i][3]
func center(i): return blocks[i]+Vector2(mini(230,width(i)/2),0)
func height(i): return 80+40*int(stage>=6) if kind(i)=='p' else 155
func skid():
	if wait>0 or state!='run' or lock>0 or floor_id<0: return
	if held(KEY_A): facing=-1
	if held(KEY_D): facing=1
	slide=DURATION
	lock=0.65
	vel.y=0
	burst(pos,Color('e7c188'),6)
	ping(8,1.4)
func cycle(i): return fposmod(clock+i*0.57,2.1)
func spikes(i): return center(i)+Vector2(46*sin(clock*2.6) if kind(i)=='m' else 0,0)
func travel(dt):
	update_devices(dt)
	lock=maxf(0,lock-dt)
	low=maxf(0,low-dt)
	if slide>0:
		slide=maxf(0,slide-dt)
		if slide<=0: vel.x=facing*395
		if floor_id<0: slide=0
	var axis=int(held(KEY_D))-int(held(KEY_A))
	if bot:
		axis=1
		if floor_id>=0:
			var i=floor_id
			var dist=blocks[i].x+width(i)-pos.x
			var dx=center(i).x-pos.x
			if kind(i)=='r' and dx<122 and dx>80 and lock<=0: skid()
			if kind(i)=='w' and dx<146 and dx>74 and slide<=0:
				if dx>123 or sin((clock+0.21)*2.65)>0.83: 
					if dx<=123: skid()
				else: axis=0
			if kind(i) in ['p','s','v','m','b'] and dx>0 and dx<153: buffer=0.12
			if kind(i) in ['x','y'] and dx<155 and dx>95 and not (0.03<phase(i) and phase(i)<0.32): axis=0
			if kind(i)=='o' and dx<180 and dx>55: buffer=0.12
			if kind(i)=='w' and dx< -90 and dist<96 and dist>35 and i+1<blocks.size() and kind(i+1)=='o' and sin(clock*2.65+i)<0.92:axis=0
			if dist<33 and i<blocks.size()-1 and kind(i)!='B':
				buffer=0.12
				target=i+1
				launch=clock
		elif target<blocks.size() and target>0 and launch>0:
			if jumps==1 and vel.y>0: buffer=0.12
			if pos.x>blocks[target].x+8: axis=0
		if nearby(floor_id):axis=0
	if nearby(floor_id) and held(KEY_E):axis=0
	if axis and slide<=0: facing=axis
	vel.x=move_toward(vel.x,axis*395.0,((390 if kind(floor_id)=='i' else 3100) if floor_id>=0 else 2200)*dt)
	grace-=dt
	buffer-=dt
	if held(KEY_S): low=0.18
	if floor_id<0 and grace<=0 and jumps==0: jumps=1
	if slide<=0 and buffer>0 and (grace>0 or jumps<2):
		jumps=1 if grace>0 else 2
		vel.y=-665 if jumps==1 else -620
		floor_id=-1
		grace=0
		buffer=0
		burst(pos,MINT,6)
		ping(jumps-1)
	var old=pos
	vel.y=minf(vel.y+1740*dt,1080)
	if slide>0: vel.x=facing*(350+490*slide/DURATION)
	if floor_id>=0 and kind(floor_id)=='q': pos.x-=118*dt
	if floor_id>=0 and kind(floor_id)=='g': vel.x=clampf(vel.x,-222,222)
	if kind_at_wind(): pos.x-=74*dt
	pos+=vel*dt
	pos.x=clampf(pos.x,14,finish_x()+50)
	floor_id=-1
	for i in blocks.size():
		var b=blocks[i]
		var k=kind(i)
		if pos.x<b.x-10 or pos.x>b.x+width(i)+10: continue
		if broken(i):continue
		if old.y>b.y+0.5:
			pos.x=old.x
			vel.x=0
			continue
		var surface=b.y
		if k in ['p','b'] and absf(pos.x-center(i).x)<(74 if k=='p' else 175):
			var top=b.y-height(i)
			if old.y<=top+0.5 and (k=='p' or low<=0): surface=top
			elif k=='p': pos.x=old.x
		if danger(i):
			die()
			return
		if k=='r' and tunnel(center(i),old):
			die()
			return
		if k=='B' and absf(pos.x-b.x-width(i)+46)<41 and pos.y>=surface-44 and vel.y>=0 and clock-springs.get(i,-10.)>0.6:
			slide=0
			springs[i]=clock
			spring_id=i
			on_foot=pos.y>surface-8
			approach=pos.x
			vel=Vector2.ZERO
			buffer=0
			return
		if pos.y>=surface and vel.y>=0:
			if vel.y>290:
				landing=0.09
				burst(pos,MINT,5)
			pos.y=surface
			vel.y=0
			floor_id=i
			boosted=false
			launch=0
			grace=0.105
			jumps=0
			if k=='f' and not crumbles.has(i): crumbles[i]=clock+0.82
		if ((k in ['s','m'] or (k=='v' and cycle(i)>1.05)) and absf(pos.x-spikes(i).x)<72 and pos.y>b.y-34):
			die()
			return
	interact(floor_id,dt)
	if floor_id<0: slide=0
	if pos.y>=684:
		die()
		return
	cam=lerpf(cam,clampf(pos.x-(640-150*facing if roaming else 397),0,finish_x()-1000),1-exp(-7*dt))
	cy=lerpf(cy,minf(0,pos.y-145),1-exp(-10*dt))
	if not roaming and pos.x>=finish_x()-110 and floor_id==blocks.size()-1:
		state='portal'
		entering=0
		fx(preload('res://warp.wav'),-6)
		origin=pos
		vel=Vector2.ZERO
		slide=0
		ping(5,0.74)

func _notification(what):
	if wait<=0 and wipe<0 and what==NOTIFICATION_APPLICATION_FOCUS_OUT and state=='run' and not bot: open_pause()

func _input(e):
	if wipe>=0 or wait>0: return
	if state=='pause':
		pause_input(e)
		return
	var click=e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT
	var key=e.keycode if e is InputEventKey and e.pressed and not e.echo else KEY_NONE
	if not click and key==KEY_NONE: return
	if key==KEY_M:
		muted=not muted
		tunes=not muted
		if muted: music.stop()
		save_profile()
		return
	if state=='title':
		if click or key in [KEY_SPACE,KEY_ENTER]: transition('menu')
	elif state=='menu':
		if click:
			for i in 10:
				if card(i).has_point(e.position):
					if i==stage: transition('begin')
					else: select_route(i)
			if Rect2(828,560,270,64).has_point(e.position): transition('begin')
		match key:
			KEY_LEFT,KEY_A: select_route(stage-1)
			KEY_RIGHT,KEY_D: select_route(stage+1)
			KEY_UP,KEY_DOWN,KEY_W,KEY_S: select_route(9-stage)
			KEY_C: select_route(unlocked)
			KEY_ESCAPE: transition('title')
			KEY_SPACE,KEY_ENTER: transition('begin')
	elif state=='dock':
		if key in [KEY_ESCAPE,KEY_Q]: transition('menu')
		if key==KEY_SPACE:
			state='boot'
			age=0
			burst(pos,MINT,14)
			ping(7)
	elif state=='run':
		if (kneeling>=0 or spring_id>=0) and key not in [KEY_ESCAPE,KEY_P]:return
		match key:
			KEY_SHIFT: skid()
			KEY_ESCAPE,KEY_P: open_pause()
			KEY_SPACE: buffer=0.13
			KEY_R: die()
	elif state in ['pause','won','clear']:
		match key:
			KEY_Q: transition('menu')
			KEY_R: transition('begin')
			KEY_ESCAPE,KEY_P:
				if state=='pause': state='run'
			KEY_SPACE,KEY_ENTER:
				if state=='pause': state='run'
				else: transition('menu' if state=='won' else 'next')

func burst(at,c,count):
	for i in (maxi(2,count/3) if eco else count): dust.append([at,Vector2(randf_range(-160,160),randf_range(-230,30)),c,randf_range(0.23,0.5)])

func die():
	slide=0
	deaths+=1
	wait=0.72
	burst(pos+UP*18,Color.SALMON,22)
	ping(3,0.7)
	if bot: print('fail ',stage+1,' ',target,' ',pos,' ',kind(target))

func advance():
	state='won' if stage==9 else 'clear'
	unlocked=maxi(unlocked,mini(9,stage+1))
	times[stage]=minf(times.get(stage,999999.0),elapsed)
	medals[stage]=maxi(medals.get(stage,0),1+int(deaths==0)+int(deaths<=2))
	save_profile()
	ping(7)
	if bot:
		print('PASS ',stage+1,' time ',elapsed,' deaths ',deaths)
		if stage==9: get_tree().quit()
		else:
			stage+=1
			start()

func _physics_process(dt):
	ui+=dt
	queue_redraw()
	if wipe>=0:
		tick_wipe(dt)
		return
	age+=dt
	if state=='boot' and age>=0.65:
		state='run'
		age=0
		ping(6)
	if state=='pause':
		tick_pause(dt)
		return
	if state=='portal':
		entering+=dt
		cam=lerpf(cam,finish_x()-985.,1-exp(-3.8*dt))
		if entering>=1.05 and entering-dt<1.05:ping(6,1.4)
		if entering>=2.05:advance()
		return
	for p in dust:
		p[0]+=p[1]*dt
		p[1].y+=570*dt
		p[3]-=dt
	while dust.size()>0 and dust[0][3]<=0: dust.pop_front()
	if state=='menu': clock+=dt
	if state!='run': return
	if kneeling>=0:
		ceremony(dt)
		return
	elapsed+=dt
	if spring_id>=0:
		compress(dt)
		return
	if bot and elapsed>165: get_tree().quit(1)
	if wait>0:
		wait-=dt
		if wait<=0:
			if bot: respawn()
			else:
				wait=0.001
				transition('reboot')
		return
	clock+=dt
	flash=maxf(0,flash-dt)
	next_note-=dt
	if next_note<=0 and tunes and not bot:
		music.stream=notes[[10,8,5,8,9,0,6,0,11,8,7,8,9,0,5,4][beat%16]]
		music.pitch_scale=[0.75,0.84,1.0,0.94,1.12][stage%5]
		music.play()
		beat+=1
		next_note=0.34
	landing-=dt
	travel(dt)

func box(x,y,w,h,c): draw_rect(Rect2(x,y,w,h),c)
func poly(points,c): draw_colored_polygon(PackedVector2Array(points),c)
func label(s,x,y,size,c=Color.WHITE,w=-1):
	draw_string(ThemeDB.fallback_font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_CENTER if w>0 else HORIZONTAL_ALIGNMENT_LEFT,w,size,c)
func halo(p,r,c):
	for j in range(5,0,-1): draw_circle(p,r*j/5.0,Color(c,0.052))
func diamond(p,r,c): poly([p+UP*r,p+Vector2(r*0.73,0),p-UP*r,p-Vector2(r*0.73,0)],c)
const MOON=preload('res://moon.jpg')
func plant(i,p,w,h,shade=Color.WHITE):
	draw_texture_rect_region(FLORA,Rect2(p.x-w/2,p.y-h*0.976,w,h),Rect2((i%4)*256,(i/4)*256,256,256),shade)
func sky():
	draw_texture_rect(MOON,Rect2(-cam*590/maxf(1,finish_x()),-172-cy*0.22,1930,1086),false,Color(SKY[stage]))
	for i in 9:
		var x=fposmod(i*217-cam*0.26,1920)-260
		plant(4+(i+stage)%4,Vector2(x,738),215,330+95*sin(i*14+stage),Color(0.48,0.77,0.75,0.48))
		if i%2==0: plant(8+(i+stage)%4,Vector2(x,183+52*sin(clock*0.35+i)),245,265)
	for j in 4:
		var x=fposmod(j*467-cam*0.4+clock*11,1820)-250
		for n in (1 if eco else 5): draw_circle(Vector2(x,520+sin(j*11)*80),45+n*39,Color(0.61,0.94,0.86,0.013))
	for i in (20 if eco else 68):
		var p=Vector2(fposmod(i*313-cam*0.68+clock*13,1280),fposmod(i*173-clock*17,700))
		draw_circle(p,1.5+sin(i+clock),Color(GOLD,0.75))
func terrain(i):
	var b=blocks[i]
	var k=kind(i)
	var turf=Color('b2cd79')
	var rock=Color('42344a').lerp(turf,0.14)
	var layer=walls[i]
	var cols=int(width(i)/40)
	var p=center(i)
	var edge=b.x+width(i)
	var moving=k in ['h','l','t','z','f']
	
	
	if k=='f':
		fragile(i,b)
	elif k in ['q','g','i','u']:
		special_floor(i,k,b)
	else:
		if not moving and k not in ['c','e']:
			plant(12+(i+stage)%4,b+Vector2(width(i)-72,6),119,96,Color('a0d3c4'))
			if i%3==0: plant(4+(i+stage)%4,b+Vector2(81,8),140,189,Color('8cbab3'))
			plant((i+stage)%4,b+Vector2(41,5),87,62)
		for j in cols:
			var x=b.x+j*40
			if x<cam-43 or x>cam+1280: continue
			for y in range(1 if moving else 9):
				if b.y+40*y>722: break
				var at=layer.get_cell_atlas_coords(Vector2i(j,y))
				draw_texture_rect_region(SHEET,Rect2(x,b.y+y*40,40,40),Rect2(Vector2(at)*40,Vector2(40,40)),Color.WHITE)
			if k not in ['c','e'] and j%4==1: art(Vector2(x,b.y+9),37)
			if not moving and k not in ['c','e'] and j%4==2: plant((i+j)%4,Vector2(x,b.y+1),55,37)
	if k in ['z','t']:
		for x in [b.x+18,edge-18]:
			draw_line(Vector2(x,b.y+34),Vector2(x,739),INK,10)
			draw_line(Vector2(x,b.y+34),Vector2(x,739),Color('876845'),4)
	if k=='r':
		var a=p+Vector2(-60,-56)
		for j in 3:
			for m in 16: art(a+Vector2(j*40,-40*(m+1)),18+(j+m)%5)
		plant(8+i%4,p+Vector2(0,-56),181,276)
		thorns(a,120,-13,9)
	elif k=='B':
		var t=clock-springs.get(i,-10.0)
		var h=mushroom_h(t)
		var w=92+(49-h)*0.68
		draw_texture_rect(MUSH,Rect2(edge-46-w/2,b.y-h+5,w,h),false)
	elif k=='x':
		var y=p.y-315+315*ram(i)
		for j in range(-1,2):
			for m in 17: art(Vector2(p.x+j*40-20,y-40-m*40),18+(m+j+2)%5)
		for side in [-1,1]:
			draw_line(Vector2(p.x+side*56,y-5),Vector2(p.x+side*56,-400),Color('312b2b'),7)
			draw_circle(Vector2(p.x+side*55,y-13),4,Color('ba925f'))
	elif k=='y':
		var f=int(clock*24)%16
		var power=laser_power(i)
		var violet=Color('c381ff')
		var source=p+UP*38
		var charge=smoothstep(1.18,1.82,phase(i))*(1.-smoothstep(3.,3.59,phase(i)))
		draw_texture_rect(EMITTER,Rect2(p.x-19,p.y-43,38,48),false)
		halo(source,13+charge*33,violet)
		if power>0.002:
			atlas(LASER,f,Rect2(source.x-26*power,source.y-900,52*power,904),Color(1,1,1,power))
			draw_line(source,source+UP*900,Color(1,0.83,1,power),4*power)
		for m in 16:
			var v=fposmod(m*.618+clock*1.1,1.)
			draw_circle(source+Vector2(sin(m*14+clock*4)*(8+20*v),-v*100),1.9,Color(violet,charge*(1-v)))
	elif k=='o':
		var a=ball(i)
		draw_line(p+UP*188,a,INK,7)
		draw_line(p+UP*188,a,GOLD,2)
		diamond(p+UP*188,10,GOLD)
		draw_circle(a,26,INK)
		draw_circle(a,23,Color('ab7e4d'))
		diamond(a,18,INK)
		diamond(a,9,GOLD)
	if k=='b':
		var a=p+UP*155
		for side in [-1,1]:
			var v=a+Vector2(side*155,0)
			box(v.x-10,v.y,20,155,Color('453240'))
			box(v.x-4,v.y,4,155,Color('90634c'))
			draw_line(v+Vector2(0,66),v+Vector2(-side*70,7),INK,13)
		box(a.x-175,a.y,350,23,INK)
		for j in 14: box(a.x-174+j*25,a.y,23,14,Color('ae7851'))
		box(a.x-175,a.y,350,4,GOLD)
	elif k=='p':
		var h=height(i)
		box(p.x-62,p.y-h,124,h,INK)
		for j in 3: box(p.x-58,p.y-h+6+j*(h-6)/3,116,(h-12)/3,rock)
		box(p.x-65,p.y-h,130,9,turf)
		diamond(p+UP*h*0.5,19,GOLD)
		diamond(p+UP*h*0.5,11,INK)
	elif k=='v' and cycle(i)<=1.05:
		box(p.x-65,p.y-7,130,7,INK)
		for n in 5: box(p.x-62+n*26,p.y-6,20,5,Color('796954') if cycle(i)<0.72 else GOLD)
	elif k in ['s','m','v']:
		p=spikes(i)
		thorns(p+Vector2(-60,0),120,34,6)
	elif k=='w':
		var a=saw_center(p)
		draw_texture_rect(RAIL,Rect2(p.x-32,p.y-198,64,202),false)
		box(a.x-18,a.y-22,36,44,INK)
		for j in 16:
			var v=Vector2.from_angle(j*TAU/16+clock*5)
			poly([a+v*60,a+v.rotated(0.43)*44,a+v.rotated(-0.11)*44],Color('e3e8df'))
		draw_circle(a,46,INK)
		draw_circle(a,42,Color('83909c'))
		draw_circle(a,34,Color('434e60'))
		for j in 6:draw_circle(a+Vector2.from_angle(clock*5+j*TAU/6)*25,6,INK)
		draw_circle(a,14,GOLD)
		draw_circle(a,7,INK)
	elif k=='c':shrine(i,b)
func sprite(frame,p,size,side=1):
	draw_set_transform(p,0,Vector2(side,1))
	draw_texture_rect_region(Atlas,Rect2(-size*0.5,-size*0.976,size,size),Rect2(frame%4*256,floori(frame/4.0)*256,256,256))
	draw_set_transform(Vector2.ZERO)
func hero():
	var frame=[0,1,2,3,2,1][int(clock*5)%6]
	if wait>0: frame=12 if wait>0.23 else 13
	elif state in ['clear','won']: frame=14
	elif floor_id<0: frame=10 if vel.y>75 else (9 if jumps==2 else 8)
	elif landing>0: frame=11
	elif absf(vel.x)>30: frame=4+int(clock*13)%4
	var p=pos-Vector2(cam,cy)
	if slide>0:
		var t=1.0-slide/DURATION
		var idx=clampi(int(t*24) if t<0.17 else (12+int((t-0.83)*23) if t>0.83 else 4+int((t-0.17)*12)),0,15)
		cell_draw(SLIDE,idx,p,90,facing)
	else: sprite(frame,p,72,facing)
func panel(r,c,radius=14):
	var style=StyleBoxFlat.new()
	style.bg_color=c
	style.set_corner_radius_all(radius)
	draw_style_box(style,r)
const COVER=preload('res://dawn.jpg')
const LOGO=preload('res://logo.png')
const BOOT=preload('res://boot.png')
var wipe=-1.0
var dest=''
var age=0.0
var changed=false
func transition(where):
	if wipe>=0: return
	if where=='begin' and stage>unlocked:
		ping(3)
		return
	wipe=0
	changed=false
	dest=where
	ping(10,0.82)
func tick_wipe(dt):
	wipe+=dt
	if wipe>=0.78 and not changed:
		changed=true
		age=0
		match dest:
			'begin': start()
			'next':
				stage+=1
				start()
			'reboot':
				dust.clear()
				respawn()
				flash=0
				state='dock'
			_:
				state=dest
				load_route()
	if wipe>1.62: wipe=-1
func curtain():
	if wipe<0: return
	var t=clampf(minf(wipe,1.62-wipe)/0.70,0,1)
	for j in 12:
		for i in 20:
			var p=Vector2(i*64+32,j*64+32)
			var d=(p-Vector2(640,360)).length()/745.0
			var r=clampf((t-0.66*(1-d if not changed else d))/0.34,0,1)*65
			if r<0.3: continue
			var v=Vector2(1 if i<10 else -1,1 if j<6 else -1)
			var a=p-v*32
			var b=p+v*32
			var shade=Color('091422') if r>56 else Color('103242')
			poly([a,a+Vector2(v.x*r,0),a+Vector2(0,v.y*r)],shade)
			poly([b,b-Vector2(v.x*r,0),b-Vector2(0,v.y*r)],shade)
	if t>=0.995:
		box(0,0,1280,720,Color('091422'))
		for i in 3: diamond(Vector2(608+i*32,360),7+4*sin(ui*13+i),MINT)
func boot_sprite(idx,p,size,side=1):
	draw_set_transform(p,0,Vector2(side,1))
	draw_texture_rect_region(BOOT,Rect2(-size/2.0,-size*0.977,size,size),Rect2((idx%4)*256,(idx/4)*256,256,256))
	draw_set_transform(Vector2.ZERO)
func fireflies():
	for i in (16 if eco else 53):
		var p=Vector2(fposmod(i*367+ui*11,1280),fposmod(i*191-ui*13,720))
		var r=1.6+sin(ui*2+i)
		draw_circle(p,4*r,Color(GOLD,0.09))
		draw_circle(p,r,GOLD)
func title_screen():
	var zoom=1.035+0.016*sin(ui*0.67)
	draw_texture_rect(COVER,Rect2(640-640*zoom,360-360*zoom,1280*zoom,720*zoom),false)
	fireflies()
	var f=clampf(age/0.64,0,1)
	var y=59+sin(ui*2)*6-360*pow(1-f,3)
	draw_texture_rect(LOGO,Rect2(203,y,874,246),false)
	sprite([0,1,2,3,2,1][int(ui*5)%6],Vector2(640,534+sin(ui*3)*3),196)
	if age>0.36:
		panel(Rect2(445,568,390,66),Color('092632'),32)
		panel(Rect2(449,564,382,62),GOLD.lerp(Color.WHITE,0.15+0.15*sin(ui*4)),31)
		label('TAP TO START' if touch_mode else 'SPACE    /    START',449,605,26,INK,382)
func card(i):
	var x=220+(i%5 if i<5 else 9-i)*183
	return Rect2(x-54,218+int(i/5)*153+sin(i*1.6)*19,108,100)
func lobby():
	draw_texture_rect(MOON,Rect2(-28+18*sin(ui*0.21),-25,1340,770),false,Color(SKY[stage]))
	box(0,0,1280,720,Color('09292c62'))
	fireflies()
	for j in 2: plant(8+j,Vector2(97+1088*j,249),274,280)
	panel(Rect2(408,32,464,116),Color('08252eee'),34)
	label('C H A P T E R    0 1',408,69,16,GOLD,464)
	label('FOGWOOD',408,124,47,Color('ecffcb'),464)
	for i in 9:
		var a=card(i).get_center()
		var b=card(i+1).get_center()
		draw_line(a,b,Color('102e38'),14,true)
		draw_dashed_line(a,b,GOLD if i<unlocked else Color('9ab5aa'),5,11)
	for i in 10:
		var r=card(i)
		var active=i==stage
		var locked=i>unlocked
		var c=r.get_center()
		if active:
			halo(c,95,GOLD)
			diamond(c+UP*(75+5*sin(ui*5)),12,GOLD)
		if r.has_point(get_viewport().get_mouse_position()): draw_circle(c,62,Color.WHITE)
		panel(Rect2(r.position+Vector2(-5,3),r.size+Vector2(10,9)),Color('071e28'),26)
		panel(r,GOLD if active else (Color('274753') if locked else MINT),23)
		var ink=INK if active or not locked else Color('b5d3cf')
		label('%02d'%(i+1),r.position.x,c.y+5,34,ink,108)
		if locked:
			draw_arc(c+Vector2(0,24),6,PI,TAU,15,ink,3)
			box(c.x-9,c.y+24,18,11,ink)
		else:
			for j in 3: diamond(c+Vector2((j-1)*21,26),7,ink if medals.get(i,0)>j else Color(ink,0.24))
	panel(Rect2(155,539,970,107),Color('092430f5'),28)
	label(NAMES[stage],187,584,29)
	label('FOGWOOD   /   %02d'%(stage+1),187,618,17,MINT)
	label('BEST   '+('%.2f s'%times[stage] if times.has(stage) else '...'),635,582,17,GOLD)
	panel(Rect2(828,560,270,64),GOLD if stage<=unlocked else Color('385560'),21)
	label(('PLAY' if touch_mode else 'SPACE   /   PLAY') if stage<=unlocked else 'LOCKED',828,601,21,INK if stage<=unlocked else Color.WHITE,270)
	if not touch_mode:label('A / D   Select      C   Latest      M   Audio '+('off' if muted else 'on')+'      ESC   Title',0,691,18,Color.WHITE,1280)
func pilot():
	var p=pos-Vector2(cam,cy)
	if wait>0:
		var t=1-wait/0.72
		var v=p+UP*maxf(0,77*sin(t*PI))
		if t<0.2: draw_circle(v+UP*32,64*t*5,Color(1,0.88,0.62,0.35))
		boot_sprite(clampi(8+int(t*8),8,15),v,86+40*t,facing)
		if t>0.51: draw_arc(v+UP*34,90*(t-0.5),0,TAU,32,MINT,2)
	elif state in ['dock','boot']:
		var t=clampf(age/0.65,0,1) if state=='boot' else 0.0
		cell_draw(WAKE,mini(15,int(t*16)),p,90)
		if state=='dock':space_prompt(p)
	elif kneeling>=0:bow_actor(p)
	elif state in ['won','clear']:return
	elif state=='portal':arrival()
	elif state in ['clear','won']:return
	else: hero()
func _draw():
	page()
	curtain()
func page():
	if state=='title':
		title_screen()
		return
	if blocks.is_empty(): return
	sky()
	if state=="menu":
		lobby()
		return
	var shake=sin((clock-impact)*98)*6*maxf(0,1-(clock-impact)*4.8)
	draw_set_transform(Vector2(-cam,-cy+shake))
	for i in blocks.size():
		var origin=ROUTES[stage][i][0]+width(i)
		if kind(i) in ['h','f','l','z','t'] and origin>cam and origin-width(i)<cam+1280:
			thorns(Vector2(origin-width(i),737),width(i),53,int(width(i)/22))
		if pit(i)>0 and origin<cam+1290 and origin+pit(i)>cam-20:
			thorns(Vector2(origin,737),pit(i),53,maxi(1,roundi(pit(i)/22.)))
	for i in blocks.size():
		if blocks[i].x<cam+1450 and blocks[i].x+width(i)+pit(i)>cam-120: terrain(i)
	portal()
	for p in dust:
		if p[3]>0: draw_circle(p[0],p[3]*9,Color(p[2],minf(1,p[3]*4)))
	draw_set_transform(Vector2.ZERO)
	pilot()
	if kneeling>=0:cinema()
	if sandbox_hud():return
	if kneeling>=0 and state!='pause':return
	if state in ['dock','boot','portal']: return
	box(28,24,1224,68,Color(INK,0.88))
	label('%02d    /    %s'%[stage+1,NAMES[stage]],50,66,23,MINT)
	box(366,55,458,5,Color('42486a'))
	box(366,55,458*pos.x/finish_x(),5,MINT)
	label('RETRIES   %d'%deaths,866,65,18,GOLD)
	label('%.2f s'%elapsed,1075,65,21)
	if state=='pause':
		pause_screen()
		return
	if state!='run':
		box(0,0,1280,720,Color(INK,0.65))
		box(280,189,720,342,INK)
		box(280,189,720,5,MINT)
		var title={'pause':'PAUSED','won':'SIGNAL RESTORED','clear':'STAGE CLEAR'}
		label(title[state],280,298,52,MINT,720)
		label('%.2f s     /     %d retries'%[elapsed,deaths],280,363,24,Color.WHITE,720)
		var prompt={'pause':'SPACE   Resume','won':'SPACE   Lobby','clear':'SPACE   Next stage'}
		if touch_mode:return
		label(prompt[state],280,455,24,GOLD,720)
		label('R   Retry stage       /       Q   Lobby',280,497,18,MINT,720)

const WAKE=preload('res://rise.png')
var sparkle=true
var pressed_id=-1
var focus_id=2
var depths=[0.,0.,0.,0.,0.]
var action_id=-1
var delay=0.
var cursor=Vector2(-1,-1)
var pause_time=0.
var entering=0.
var origin=Vector2.ZERO
func thorns(at,w,h,n):
	var step=w/float(n)
	for i in n:
		var a=at+Vector2(i*step,0)
		var b=a+Vector2(step,0)
		var tip=a+Vector2(step*0.5,-h)
		poly([a,tip,b],Color('401731'))
		var m=a+Vector2(step*0.5,0)
		var v=tip.lerp(m,0.12)
		poly([a+Vector2(1.6,0),v,m],Color('ff9979'))
		poly([m,v,b-Vector2(1.6,0)],Color('e83953'))
		poly([v,m.lerp(a,0.48),m.lerp(v,0.37)],Color('fff3db'))
func cell_draw(tex,i,p,w,side=1):
	draw_set_transform(p,0,Vector2(side,1))
	draw_texture_rect_region(tex,Rect2(-w/2.,-w*250/256.,w,w),Rect2(i%4*256,(i/4)*256,256,256))
	draw_set_transform(Vector2.ZERO)
const DOOR=preload('res://gateway.png')
func portal():
	if state in ['clear','won'] or finish_x()>cam+1450:return
	var base=Vector2(finish_x(),blocks[-1].y)
	var t=clock+entering
	var a=1.-smoothstep(1.09,1.7,entering)
	var fade=1.-smoothstep(1.59,1.98,entering)
	var c=base+UP*55
	if fade<=0:return
	if a>0.002:
		var r=29.*a
		halo(c,75*a,MINT)
		for j in 24:
			var x=(j-11.5)/12.
			var h=78+28*sqrt(1.-x*x)
			var color=Color('142944').lerp(Color('50eecd'),0.22+0.23*sin(t*4+x*4)+0.5*pow(absf(x),4))
			box(base.x+x*r-r/24,base.y-h,r/12+0.6,h,color)
		for j in 36:
			var u=fposmod(j*.618+t*.43,1.)
			draw_circle(base+Vector2(r*sin(t*1.7+j*5+u)*.94,-u*85-6),1.65*sin(PI*u),Color('e2ffff'))
	if entering>1.09 and fade>0.01:
		var close=1.-a
		for side in [-1,1]:
			for strip in 12:
				var frac=(strip+0.5)/12.
				var x=side*28.*fade*(1-frac*close)
				var h=78+27*sqrt(1.-pow(1.-frac*close,2))
				var tone=Color('eac577') if strip in [3,11] else Color('185156').lightened(.10*sin(strip*.63)+.10)
				draw_line(base+Vector2(x,-3),base+Vector2(x,-h),Color(tone,fade),2.6*fade*close+0.1)
		if close>0.96:draw_line(base+UP*6,base+UP*102,Color(1,.94,.63,fade),2.6)
	draw_texture_rect(DOOR,Rect2(base.x-51*fade,base.y-152,102*fade,154),false,Color(1,1,1,fade))
	var light=sin(PI*smoothstep(.64,1.22,entering))
	if light>0.001:draw_circle(c,42*light,Color(.78,1.,.97,light*.65))
	if entering>1.4:
		for j in 24:
			var v=Vector2.from_angle(j*2.4)*(1.-a)*38
			draw_circle(c+v+UP*(1.-fade)*68,2*fade,GOLD)
func arrival():
	if entering>=1.02:return
	var u=smoothstep(.42,1.02,entering)
	var v=origin.lerp(Vector2(finish_x(),blocks[-1].y),smoothstep(0,.67,entering))-Vector2(cam,cy)+UP*40*u
	var s=72.*(1.-.83*u)
	var frame=4+int(entering*11)%4
	draw_texture_rect_region(Atlas,Rect2(v.x-s*.5,v.y-s*.976,s,s),Rect2((frame%4)*256,256,256,256),Color(1.,1.+u,1.+u,1.-u))
func chunk(r,col):
	box(r.position.x+4,r.position.y,r.size.x-8,r.size.y,col)
	box(r.position.x,r.position.y+4,r.size.x,r.size.y-8,col)
const SHAPES={
'P':['11110','10001','10001','11110','10000','10000','10000'],
'A':['01110','10001','10001','11111','10001','10001','10001'],
'U':['10001','10001','10001','10001','10001','10001','01110'],
'S':['01111','10000','10000','01110','00001','00001','11110'],
'E':['11111','10000','10000','11110','10000','10000','11111'],
'D':['11110','10001','10001','10001','10001','10001','11110'],
'C':['01111','10000','10000','10000','10000','10000','01111'],
'0':['000010000','000111000','001111100','011111110','111111111','011111110','011000110','011000110','011000110'],
'1':['000111100','101100110','111000011','111100011','000000011','110000011','011000110','001111100','000000000'],
'2':['010000000','011100000','011111000','011111110','011111111','011111110','011111000','011100000','010000000'],
'3':['000010000','000110010','001110001','111110101','111110101','111110101','001110001','000110010','000010000'],
'4':['000000111','000111111','000110011','000110011','000110011','000110111','011110111','111100110','011000000']}
func pixels(word,c,s,col):
	var off=0
	for ch in word:
		var rows=SHAPES[ch]
		for y in rows.size():
			for x in rows[y].length():
				if rows[y][x]=='1':box(c.x+(x+off)*s,c.y+y*s,s,s,col)
		off+=6
func space_prompt(p):
	var y=round(p.y-113+5*sin(ui*4))
	for j in 2:
		var col=Color('152032') if j==0 else Color.WHITE
		var top=y-j*3
		box(p.x-10,top,20,22,col)
		for i in 6:box(p.x-24+i*4,top+21+4*i,48-i*8,4,col)
	if touch_mode:return
	var r=Rect2(36,617,184,59)
	chunk(r,Color('111322'))
	chunk(r.grow(-4),Color('948e76'))
	var dy=round(3-3*cos(ui*4))
	chunk(Rect2(40,621+dy,176,44),Color('fbf6dc'))
	pixels('SPACE',Vector2(70,629+dy),4,Color('595647'))
func button_rect(i):
	return Rect2(444+138*i,268,116,102) if i<3 else Rect2(552+(i-3)*96,391,80,78)
func hovered(pt):
	for i in 5:
		if button_rect(i).has_point(pt): return i
	return -1
func open_pause():
	state='pause'
	pressed_id=-1
	action_id=-1
	focus_id=2
	pause_time=0
	depths.fill(0.)
func choose(i):
	if i<0:return
	action_id=i
	delay=0.14
	depths[i]=1.
	ping(4,0.85)
func pause_input(e):
	if action_id>=0:return
	if e is InputEventMouseMotion or e is InputEventMouseButton:
		cursor=e.position
		var i=hovered(cursor)
		if i>=0:focus_id=i
		if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
			if e.pressed: pressed_id=i
			else:
				if pressed_id==i:choose(i)
				pressed_id=-1
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_Q:choose(0)
			KEY_R:choose(1)
			KEY_P,KEY_ESCAPE:choose(2)
			KEY_M:choose(3)
			KEY_LEFT,KEY_A:focus_id=posmod(focus_id-1,5)
			KEY_RIGHT,KEY_D:focus_id=posmod(focus_id+1,5)
			KEY_UP,KEY_W:focus_id=mini(2,focus_id-2) if focus_id>=3 else focus_id
			KEY_DOWN,KEY_S:focus_id=3+int(focus_id>0)
			KEY_ENTER,KEY_SPACE:choose(focus_id)
func tick_pause(dt):
	pause_time+=dt
	for i in 5:
		var down=(i==pressed_id and hovered(cursor)==i) or (action_id==i and delay>0.09)
		depths[i]=move_toward(depths[i],1. if down else 0.,dt*17)
	if action_id<0:return
	delay-=dt
	if delay>0:return
	var id=action_id
	action_id=-1
	match id:
		0:transition('menu')
		1:transition('begin')
		2:state='run'
		3:
			muted=not muted
			save_profile()
		4:
			tunes=not tunes
			if not tunes:music.stop()
			save_profile()
func pause_screen():
	box(0,0,1280,720,Color('071839',0.83))
	pixels('PAUSED',Vector2(538,217),6,Color('040c20'))
	pixels('PAUSED',Vector2(535,212),6,Color.WHITE)
	for i in 5:
		var r=button_rect(i)
		var d=round((12 if i<3 else 8)*depths[i])
		var main=i<3
		var hi=i==focus_id
		var col=Color('81db64' if hi else '4f9955') if main else Color('627bc3' if hi else '374c80')
		var face=Rect2(r.position+Vector2(0,d),r.size-Vector2(0,d))
		chunk(face,Color('030c21'))
		chunk(face.grow(-4),Color('176144' if main else '1c2850'))
		face.size.y-=14 if main else 10
		chunk(face.grow(-4),col)
		box(face.position.x+9,face.position.y+5,face.size.x-18,4,Color(1,1,1,0.19))
		var c=r.get_center()+Vector2(0,d-(7 if main else 5))
		var size=5 if main else 4
		pixels(str(i),(c-Vector2.ONE*4.5*size).round(),size,Color.WHITE if hi else Color('d3e2ea'))
		if (i==3 and muted) or (i==4 and not tunes):draw_line(c+Vector2(-21,21),c+Vector2(21,-21),Color.SALMON,5)
	label(['LEVEL MAP','RESTART','RESUME','SFX','MUSIC'][focus_id],0,514,18,Color('e2eeff'),1280)

func sandbox_hud():return false

const LASER=preload('res://laser.png')
const FRAG=preload('res://breakage.png')
func atlas(tex,f,r,tint=Color.WHITE):
	draw_texture_rect_region(tex,r,Rect2(256*(f%4),256*(int(f)/4),256,256),tint)
func fragile(i,b):
	var t=clock-crumbles.get(i,INF)
	var frame=0
	var opacity=1.0
	if t>=0.4 and t<1.45:return
	if t>=1.45:
		frame=clampi(int((1.85-t)*40),0,15)
		opacity=smoothstep(1.45,1.7,t)
	elif t>=0:
		frame=8+mini(7,int(t*20))
		opacity=1-smoothstep(0.19,0.4,t)
	elif t>=-0.82:frame=1+int((0.82+t)*8)
	for m in 2:
		atlas(FRAG,frame,Rect2(b.x+m*120-11,b.y-44+maxf(0,t)*90*int(t<0.4),142,124),Color(1,1,1,opacity))
func saw_height(s):return 33 if s>0.05 and s<DURATION-0.045 else 56
func saw_hit(p,s):
	var a=saw_center(p)
	var nearest=Vector2(clampf(a.x,pos.x-12,pos.x+12),clampf(a.y,pos.y-saw_height(s),pos.y))
	return nearest.distance_squared_to(a)<3600

const BOW=preload('res://kneel.png')
const OWL=preload('res://warden.png')
const SURF={'g':preload('res://mud.png'),'i':preload('res://ice.png'),'q':preload('res://belt.png'),'u':preload('res://wind.png')}
var kneeling=-1
var rite=0.0
var approach=0.0
func saw_center(p):return p+UP*(92+22*sin(clock*2.65))
func special_floor(i,k,b):
	var w=width(i)
	draw_texture_rect(SURF[k],Rect2(b.x,b.y,w,340),false)
	if k=='u':
		for m in 14:
			var v=b+Vector2(fposmod(m*57-clock*205,w-38),-12-(m*31)%135)
			draw_line(v,v+Vector2(28,0),Color(1,1,0.95,0.5),2)
	elif k=='q':
		for m in 20:
			var v=b+Vector2(fposmod(m*20-clock*118,w-6),1)
			draw_line(v,v+Vector2(4,8),Color('c79959'),2)
	elif k=='g':
		for m in 6:
			var t=fposmod(clock*0.6+m*0.41,1.)
			draw_arc(b+Vector2(26+m*59,4),6*sin(PI*t),PI,TAU,12,Color('bc7246'),1.4)
func ceremony(dt):
	rite+=dt
	var b=blocks[kneeling]
	if rite>=walk_time and rite-dt<walk_time:fx(preload('res://awaken.wav'),-3)
	pos.x=lerpf(approach,b.x+155,smoothstep(0.,walk_time,rite))
	cam=lerpf(cam,clampf(pos.x-503,0,finish_x()-1000),1-exp(-5*dt))
	if rite>=walk_time+3.18 and checkpoint!=kneeling:
		checkpoint=kneeling
		stamp=clock
	if rite>walk_time+4.29:
		kneeling=-1
		grace=0.1
		buffer=0
func shrine(i,b):
	var c=b+Vector2(213,-276)
	draw_texture_rect(OWL,Rect2(c.x-105,c.y,210,280),false)
	if checkpoint<i:
		if nearby(i) and kneeling<0:
			var prompt=b+Vector2(213,-110)
			draw_circle(prompt,18,INK)
			draw_arc(prompt,18,-PI/2,TAU*hold/.48-PI/2,48,GOLD,3)
			label('✦' if touch_mode else 'E',prompt.x-18,prompt.y+7,20,Color.WHITE,36)
		return
	var t=rite-walk_time-3.18 if i==kneeling else 1.2+clock-stamp
	var open=smoothstep(0,0.23,t)
	var fire=Color('ff162c')
	for side in [-1,1]:
		var eye=c+Vector2(20*side,57)
		var d=Vector2(11,-3.8*side)
		halo(eye,(37+4*sin(t*5))*open,fire)
		if open>0.18:
			poly([eye-d,eye+UP*5*open,eye+d,eye-UP*5*open],fire)
			draw_line(eye-d*0.72,eye+d*0.72,Color('ffdfbb'),2.6*open,true)
			var l=18+125*exp(-4*t)
			draw_line(eye-Vector2(l,0),eye+Vector2(l,0),Color(1,0.08,0.02,0.48*open),1.6)
	if t<1:
		draw_arc(c+Vector2(0,57),176*sqrt(t),0,TAU,96,Color(1,0.66,0.34,1-t),2,true)
	for j in (8 if eco else 21):
		var u=fposmod(t*0.44+j*0.618,1.)
		draw_circle(c+Vector2(113*sin(j*5+t),268-260*u),2*sin(u*PI),Color(1,0.29,0.09,open))
func cinema():
	var f=smoothstep(0,0.33,rite)*(1-smoothstep(3.85,4.29,rite-walk_time))
	box(0,0,1280,48*f,INK)
	box(0,720-48*f,1280,48*f,INK)
	if rite>walk_time+3.18:box(0,0,1280,720,Color(1,0.48,0.21,0.28*exp(-11*(rite-walk_time-3.18))))
const EMITTER=preload('res://emitter.png')
const MUSH=preload('res://shroom.png')
const RAIL=preload('res://track.png')
var on_foot=false
var spring_id=-1
var hold=0.
var walk_time=0.

func laser_power(i):
	return smoothstep(1.75,1.93,phase(i))*(1.-smoothstep(2.90,3.55,phase(i)))
func mushroom_h(t):
	return 49.-22*smoothstep(0.,0.135,t)+42*smoothstep(0.135,0.23,t)-20*smoothstep(0.23,0.42,t)+3*sin(40*(t-0.42))*exp(-9*(t-0.42)) if t>=0.42 else 49.-22*smoothstep(0.,0.135,t)+42*smoothstep(0.135,0.23,t)-20*smoothstep(0.23,0.42,t)
func compress(dt):
	clock+=dt
	var i=spring_id
	var t=clock-springs[i]
	var b=blocks[i]
	pos.x=lerpf(approach,b.x+width(i)-46,smoothstep(0.,0.14,t))
	pos.y=lerpf(b.y, b.y-mushroom_h(t)+5,smoothstep(0.,0.08,t)) if on_foot else b.y-mushroom_h(t)+5
	if t>=0.22:
		spring_id=-1
		vel=Vector2(395*facing,-1140)
		jumps=1
		floor_id=-1
		buffer=0
		boosted=true
		grace=0
		ping(9)
		burst(pos,MINT,12)
		if bot:
			launch=clock
			target=i+1
func thorn_hit(p,feet,body_h):
	# Body probe vs each drawn triangle's sloping edges, not the wall's rectangle.
	var y=feet.y-body_h-(p.y-56)
	if y>13 or feet.y<p.y-56:return false
	for j in 9:
		var x=p.x-60+(j+0.5)*120./9
		if absf(feet.x-x)<10+60./9*(1.-maxf(0,y)/13):return true
	return false
func tunnel(p,old):
	var h=33 if slide>0.048 and slide<DURATION-0.05 else 52
	if absf(pos.x-p.x)<70 and pos.y-h<p.y-56:
		if absf(old.x-p.x)>=69.99:
			pos.x=p.x+signf(old.x-p.x)*70.1
			vel.x=0
			return false
		pos.y=p.y-56+h
		vel.y=maxf(0.,vel.y)
	return thorn_hit(p,pos,h)
func nearby(i):
	return i>=0 and i>checkpoint and pad(i) and absf(pos.x-blocks[i].x-213)<=104 and slide<=0 and floor_id==i
func interact(i,dt):
	if not nearby(i) or not (bot or held(KEY_E)):
		hold=0
		return
	hold+=dt
	if hold>=0.48:
		kneeling=i
		rite=0.
		hold=0
		approach=pos.x
		walk_time=clampf(absf(pos.x-blocks[i].x-155)/156.,0.16,1.05)
		vel=Vector2.ZERO
		buffer=0
		slide=0
func bow_actor(p):
	if rite<walk_time:
		sprite(4+int(rite*10)%4,p,72,1 if approach<blocks[kneeling].x+155 else -1)
		return
	var t=rite-walk_time
	var idx=clampi(int(t*8),0,8) if t<1. else (8+mini(3,int((t-1.)*3.2)) if t<2.2 else mini(15,12+int((t-2.2)*5)))
	var breath=sin(PI*clampf((t-1.)/1.2,0,1))
	cell_draw(BOW,idx,p,72-2*breath)
	for j in 8:
		var q=fposmod(t*0.56+j*0.283,1.)
		draw_circle(p+Vector2(sin(j*13+t)*42,-66*q),1.8*sin(q*PI),Color(GOLD,breath))
