# Dev-only scene adapter. For release, attach run.gd instead and remove this script.
extends 'res://run.gd'
const SEAL='72ceddb7ad0d78df6cc5a99c50bbb7ed1a68c8f51b9bb166203ac5a354fb8357'
const ENTRY_BTN=Rect2(1044,634,212,60)
const ACC=Color('6df3cd')
const BASE=Color('0b1929')
const DIM=Color('aec5d4')
const RED=Color('ff5977')
var mode=''
var home='title'
var original_stage=0
var original_book
var pin=''
var message=''
var cursor_at=Vector2(-1,-1)
var devices={}
var ids=[]
var selected=0
var frozen=false
var slow=false
var debug_on=false
var single=false
var tick=0
var hit_info=''
var ticks=0
var hit_slide=0.0
var hold_hit=false
var last_copy=-1.
func catalog():
	devices=Book.devices.duplicate(true)
	for row in book.kinds+[Book.widths.keys()]:
		for key in row:
			if not devices.has(key):devices[key]=['Device '+str(key)]
	ids=devices.keys()
func request_access():
	home=state
	original_stage=stage
	original_book=book
	pin=''
	message=''
	mode='pin'
func leave():
	mode=''
	pin=''
	state=home
	stage=original_stage
	book=original_book
	ROUTES=book.routes
	wipe=-1
	age=1
	load_route()
func verify():
	if ('fogwood-lab:'+pin).sha256_text()==SEAL:
		catalog()
		mode='list'
		ping(5)
	else:
		message='Incorrect code. Try again.'
		ping(3)
	pin=''
func lab_case(n):
	selected=posmod(n,ids.size())
	var code=ids[selected]
	var spec=devices[code]
	var first=spec[1] if spec.size()>1 else 0
	var last=spec[2] if spec.size()>2 else 0
	var k='a' if code in ['gap','pit','e'] else code
	var w=Book.widths.get(k,560)
	for i in original_book.kinds.size():
		var j=original_book.kinds[i].find(k)
		if j>=0:
			w=original_book.routes[i][j][2]
			break
	var approach=400 if first else 240
	var start_x=approach+first
	var end_x=start_x+w+last
	book=Book.new()
	stage=0
	book.routes[0]=[[0,520,approach,first],[start_x,520,w,last],[end_x,520,600,0]]
	book.kinds[0]=['a',k,'e']
	ROUTES=book.routes
	mode='lab'
	state='dock' if code=='a' else 'run'
	age=0
	wipe=-1
	elapsed=0
	deaths=0
	frozen=false
	single=false
	tick=0
	ticks=0
	hit_info=''
	last_copy=-1
	load_route()
	if code=='e':pos.x=end_x+22;floor_id=2;cam=finish_x()-1000
func save_profile():
	if mode=='':super.save_profile()
func advance():
	if mode!='lab':super.advance();return
	state='clear'
	ping(7)
func die():
	if mode=='lab':
		hit_slide=slide
		hit_info='%s   %.3fs   (%d, %d)'%['FALL' if pos.y>=684 else 'HIT',clock,pos.x,pos.y]
		if hold_hit:frozen=true
	super.die()
func _notification(what):
	if mode=='lab' and what==NOTIFICATION_APPLICATION_FOCUS_OUT:frozen=true
func open_pause():
	if mode=='lab':frozen=true
	else:super.open_pause()
func _physics_process(dt):
	if mode=='':super._physics_process(dt);return
	queue_redraw()
	if mode!='lab':ui+=dt;return
	if frozen and not single:return
	tick+=1
	if slow and tick%4!=0 and not single:return
	single=false
	ticks+=1
	super._physics_process(dt)
func tile(n):return Rect2(57+(n%5)*235,144+int((n%30)/5)*75,224,64)
func key_box(i):return Rect2(480+(i%3)*110,303+int(i/3)*65,100,55)
func _input(e):
	if e is InputEventMouseMotion:cursor_at=e.position
	var click=e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT
	var key=e.keycode if e is InputEventKey and e.pressed and not e.echo else KEY_NONE
	if mode=='':
		if wipe<0 and state in ['title','menu'] and (key==KEY_F2 or (click and ENTRY_BTN.has_point(e.position))):request_access();return
		super._input(e);return
	if not click and not key:return
	if key==KEY_ESCAPE:
		if mode=='lab':mode='list';wipe=-1;wait=0
		else:leave()
		return
	if mode=='pin':
		var digit=-1
		if click:
			if Rect2(759,153,55,55).has_point(e.position):leave();return
			for j in 12:
				if key_box(j).has_point(e.position):
					if j==9:key=KEY_BACKSPACE
					elif j==11:key=KEY_ENTER
					else:digit=(j+1)%11
		elif key>=KEY_0 and key<=KEY_9:digit=key-KEY_0
		elif key>=KEY_KP_0 and key<=KEY_KP_9:digit=key-KEY_KP_0
		if key==KEY_BACKSPACE:pin=pin.left(maxi(0,pin.length()-1))
		if digit>=0 and pin.length()<6:pin+=str(digit);message=''
		if key in [KEY_ENTER,KEY_KP_ENTER] or pin.length()==6:verify()
		return
	if mode=='list':
		if click:
			if ids.size()>30 and Rect2(834,43,196,60).has_point(e.position):selected=((selected/30+1)*30 if (selected/30+1)*30<ids.size() else 0);return
			if Rect2(1050,43,180,60).has_point(e.position):leave();return
			for n in ids.size():
				if n/30==selected/30 and tile(n).has_point(e.position):lab_case(n);return
		match key:
			KEY_LEFT,KEY_A:selected=posmod(selected-1,ids.size())
			KEY_RIGHT,KEY_D:selected=posmod(selected+1,ids.size())
			KEY_DOWN,KEY_S:selected=posmod(selected+5,ids.size())
			KEY_UP,KEY_W:selected=posmod(selected-5,ids.size())
			KEY_ENTER,KEY_SPACE:lab_case(selected)
		return
	match key:
		KEY_LEFT:lab_case(selected-1)
		KEY_RIGHT:lab_case(selected+1)
		KEY_R:lab_case(selected)
		KEY_H:debug_on=not debug_on
		KEY_T:slow=not slow
		KEY_F,KEY_P:frozen=not frozen
		KEY_N:frozen=true;single=true
		KEY_K:hold_hit=not hold_hit
		KEY_C:
			DisplayServer.clipboard_set('Skybound | '+summary_line()+' | '+metrics()+' | '+hit_info+' | tick '+str(ticks)+' | '+state+' | slide '+str(hit_slide if wait>0 else slide)+' | checkpoint '+str(checkpoint))
			last_copy=Time.get_ticks_msec()
		KEY_SPACE,KEY_SHIFT:
			if state=='clear':lab_case(selected)
			else:super._input(e)
func summary_line():return '%02d   %s'%[selected+1,devices[ids[selected]][0]]
func metrics():return 'XY  %d, %d     V  %d, %d     J  %d/2     %.3f s'%[pos.x,pos.y,vel.x,vel.y,jumps,clock]
func button(r,text,active=false):
	var lit=active or r.has_point(cursor_at)
	panel(r,ACC if lit else Color('203951'),12)
	label(text,r.position.x,r.get_center().y+7,19,BASE if lit else Color.WHITE,r.size.x)
func _draw():
	if mode=='':
		super._draw()
		if state in ['title','menu'] and wipe<0:button(ENTRY_BTN,'Test Arena' if touch_mode else 'F2    Test Arena')
		return
	if mode=='lab':super._draw();return
	draw_texture_rect(COVER,Rect2(0,0,1280,720),false)
	box(0,0,1280,720,Color('051727cc'))
	if mode=='pin':
		panel(Rect2(444,146,392,466),BASE,25)
		label('Test Arena',481,197,30,ACC)
		button(Rect2(759,153,55,55),'X')
		for j in 6:draw_circle(Vector2(518+j*49,246),10,ACC if j<pin.length() else Color('315167'))
		label(message if message else 'Enter access code',444,285,16,RED if message else DIM,392)
		for j in 12:button(key_box(j),['1','2','3','4','5','6','7','8','9','DEL','0','OK'][j])
		return
	panel(Rect2(32,23,1216,668),Color('091725ed'),26)
	label('Test Arena',57,88,41,Color.WHITE)
	label('FOGWOOD    /    %02d STATIONS    /    PAGE %d'%[ids.size(),1+selected/30],322,83,17,ACC)
	if ids.size()>30:button(Rect2(834,43,196,60),'Next page')
	button(Rect2(1050,43,180,60),'Esc    Lock & exit')
	for i in ids.size():
		if i/30!=selected/30:continue
		var r=tile(i)
		var lit=i==selected or r.has_point(cursor_at)
		panel(r,ACC if lit else Color('19334a'),12)
		label('%02d'%(i+1),r.position.x+12,r.position.y+39,15,BASE if lit else ACC)
		label(devices[ids[i]][0],r.position.x+44,r.position.y+39,17,BASE if lit else Color.WHITE)
	if not touch_mode:label('Arrows   Select      /      Enter   Play      /      Esc   Lock',57,635,19,ACC)
	label('Isolated sessions    •    Campaign progress is never written',57,666,16,DIM)
func zone(r,c):
	draw_rect(r,Color(c,0.16))
	draw_rect(r,c,false,2)
func probes():
	var slide_time=hit_slide if wait>0 else slide
	draw_set_transform(Vector2(-cam,-cy))
	for i in blocks.size():
		var p=center(i)
		var k=kind(i)
		var b=blocks[i]
		if broken(i):continue
		draw_line(b-Vector2(10,0),b+Vector2(width(i)+10,0),ACC,3)
		match k:
			'p','b':
				var w=74 if k=='p' else 175
				zone(Rect2(p.x-w,p.y-height(i),w*2,height(i) if k=='p' else 3),ACC)
			's','m','v':zone(Rect2(spikes(i).x-72,p.y-34,144,34),GOLD if k=='v' and cycle(i)<=1.05 else RED)
			'r':
				zone(Rect2(p.x-60,0,120,p.y-56),ACC)
				for j in 9:
					var v=p+Vector2(-60+j*120./9,-56)
					poly([v,v+Vector2(60./9,13),v+Vector2(120./9,0)],RED)
			'B':zone(Rect2(b.x+width(i)-87,p.y-44,82,44),GOLD)
			'x':zone(Rect2(p.x-69,0,138,p.y-315+315*ram(i)+(33 if slide_time>0 else 56)),RED)
			'y':zone(Rect2(p.x-18*laser_power(i),0,36*laser_power(i),p.y),RED if laser_power(i)>0.3 else GOLD)
			'c':zone(Rect2(b.x+109,p.y-3,208,6),GOLD)
			'w':
				var pts=PackedVector2Array()
				for j in 4:
					var corner=saw_center(p)+Vector2(12 if j in [0,3] else -12,saw_height(slide_time) if j<2 else 0)
					for m in 17:pts.append(corner+Vector2.from_angle((j+m/16.0)*PI/2)*60)
				pts.append(pts[0])
				draw_polyline(pts,RED,2)
			'o':
				var at=ball(i)-UP*(17 if slide_time>0 else 27)
				draw_arc(at,44,0,TAU,60,RED,2)
			'e':draw_line(Vector2(finish_x()-50,p.y),Vector2(finish_x()-50,p.y-180),ACC,3)
	draw_line(Vector2(cam,684),Vector2(cam+1280,684),RED,2)
	draw_circle(pos,6,Color.WHITE)
	draw_line(pos,pos+vel*0.12,GOLD,3)
	draw_set_transform(Vector2.ZERO)
func sandbox_hud():
	if mode!='lab':return false
	if debug_on:probes()
	if touch_mode:return true
	panel(Rect2(18,12,1244,102),Color('081827f5'),15)
	label(summary_line(),38,48,23,ACC)
	label(metrics(),355,47,17,Color.WHITE)
	label(('HOLD' if frozen else '0.25x' if slow else '1.00x')+'   /   '+state.to_upper(),858,47,17,GOLD)
	label('Esc   Stations',1116,47,17,DIM)
	label('R  Reset     Left / Right  Switch     H  Zones     T  Slow     F  Freeze     N  Step     K  Stop on hit: '+('ON' if hold_hit else 'OFF')+'     C  Copy',38,87,17,DIM)
	if hit_info or debug_on or last_copy>=0:
		var text=hit_info if hit_info else 'FOOT PROBE    /    Red: hazard     Mint: solid     Gold: trigger or velocity'
		if last_copy>=0 and Time.get_ticks_msec()-last_copy<1400:text='Test details copied'
		label(text,30,141,16,GOLD)
	if state=='clear':
		panel(Rect2(384,264,512,128),BASE,18)
		label('Test complete',384,318,31,ACC,512)
		label('R   Replay       /       Esc   Stations',384,360,19,Color.WHITE,512)
	return true
