extends Node2D
@onready var g=get_parent()
var settings=ConfigFile.new()
var lefty=false
var large=false
var bold=false
var mouse=false
var pointer_id=-99
var last=''
var pop={}
const NAVY=Color('09212f')
const SEA=Color('7bffdb')
const SUN=Color('ffdf86')
func _ready():
	settings.load('user://touch.cfg')
	high=settings.get_value('pad','high',false)
	lefty=settings.get_value('pad','swap',false)
	large=settings.get_value('pad','large',false)
	bold=settings.get_value('pad','bold',false)
	g.eco=settings.get_value('pad','eco',OS.has_feature('mobile') or OS.has_feature('web'))
	perf()
func perf():
	if g.touch_mode and not 'test' in OS.get_cmdline_user_args():Engine.max_fps=30 if g.eco else 60
func store():
	for opt in ['large','bold','high'] :settings.set_value('pad',opt,get(opt))
	settings.set_value('pad','swap',lefty)
	settings.set_value('pad','eco',g.eco)
	settings.save('user://touch.cfg')
	perf()
func flush():
	g.fingers.clear()
	pointer_id=-99
	mouse=false
	g.pressed_id=-1
func _notification(what):
	if not is_instance_valid(g):return
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:flush()
	if what==NOTIFICATION_WM_GO_BACK_REQUEST:
		flush()
		if g.mode!='' or g.state!='title':send(KEY_ESCAPE)
func _process(dt):
	if not g.touch_mode:return
	var id=g.state+g.mode+str(g.wipe>=0 or g.wait>0)+str(g.frozen)
	if last!=id:flush();last=id
	for k in pop.keys():
		pop[k]-=dt
		if pop[k]<=0:pop.erase(k)
	queue_redraw()
func send(k):
	var e=InputEventKey.new()
	e.keycode=k
	e.pressed=true
	g._input(e)
func click(p,d):
	var e=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.position=p
	e.pressed=d
	g._input(e)
func _input(e):
	if e is InputEventKey and e.pressed and e.keycode==KEY_F8:
		g.touch_mode=not g.touch_mode
		flush();queue_redraw();return
	if e is InputEventScreenTouch or e is InputEventScreenDrag:
		g.touch_mode=true
		get_viewport().set_input_as_handled()
		if e is InputEventScreenDrag:drag(e.index,e.position)
		else:touch(e.index,e.position,e.pressed and not e.canceled,e.canceled)
	elif g.touch_mode and e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		mouse=e.pressed
		touch(-1,e.position,e.pressed,false)
	elif g.touch_mode and mouse and e is InputEventMouseMotion:drag(-1,e.position)
var high=false
func layout():
	var keys={KEY_A:Vector2(127,566),KEY_D:Vector2(278,566),KEY_SPACE:Vector2(1128,520),KEY_SHIFT:Vector2(952,580)}
	if (g.nearby(g.floor_id) or g.hold>0) and not (g.roaming and g.exit_id()==9 and g.songs()<3):keys[KEY_E]=Vector2(997,377)
	for k in keys:
		if lefty:keys[k].x=1280-keys[k].x
		if high:keys[k].y-=57
	return keys
func radius(k):return (79 if k==KEY_SPACE else 61)+(10 if large else 0)
func hit(p):
	var keys=layout();var best=0;var dist=INF
	for k in keys:
		var d=p.distance_to(keys[k])
		if d<radius(k)+20 and d<dist:best=k;dist=d
	return best
func drag(i,p):
	if pointer_id==i:g.cursor=p
	if not g.fingers.has(i):return
	if g.fingers[i] in [KEY_A,KEY_D,KEY_S,0]:
		var c=(layout()[KEY_A]+layout()[KEY_D])*.5
		var d=p-c
		g.fingers[i]=0 if absf(d.x)>245 else KEY_S if d.y>64 else 0 if absf(d.x)<14 else KEY_A if d.x<0 else KEY_D
	elif g.fingers[i]==KEY_E and hit(p)!=KEY_E:g.fingers.erase(i)
func touch(i,p,down,cancel):
	if not down:
		g.fingers.erase(i)
		if pointer_id==i:
			pointer_id=-99
			if cancel:g.pressed_id=-1
			else:click(p,false)
		return
	if g.state=='atlas' and g.mode=='':click(p,true);return
	if g.mode in ['pin','list']:click(p,true);return
	if g.wipe>=0:return
	if g.mode=='lab':
		if p.y<98:
			var ix=clampi(int(p.x/128),0,9)
			send([KEY_ESCAPE,KEY_LEFT,KEY_RIGHT,KEY_R,KEY_H,KEY_T,KEY_F,KEY_N,KEY_K,KEY_C][ix]);return
		if g.state=='clear':send(KEY_R);return
	elif g.state=='run' and p.y<125 and p.x>990:click(p,true);return
	elif g.state in ['title','menu']:
		if g.state=='menu' and p.x<154 and p.y<110:send(KEY_ESCAPE)
		else:click(p,true)
		return
	elif g.state=='pause':
		if p.y>=505 and p.y<=612 and p.x>=90 and p.x<1190:
			match int((p.x-90)/220):
				0:lefty=not lefty
				1:large=not large
				2:bold=not bold
				3:g.eco=not g.eco
				4:high=not high
			store();return
		if pointer_id==-99:pointer_id=i;click(p,true)
		return
	elif g.state in ['clear','won']:
		if p.y>=395 and p.y<510 and p.x>=305 and p.x<975:send([KEY_Q,KEY_R,KEY_SPACE][int((p.x-305)/224)])
		return
	elif p.x>1150 and p.y<128:
		send(KEY_ESCAPE);return
	if g.wait>0:return
	if g.state=='dock':send(KEY_SPACE);return
	if g.state!='run' or g.kneeling>=0:return
	var k=hit(p)
	if not k:return
	g.fingers[i]=k
	pop[k]=0.12
	if k in [KEY_SHIFT,KEY_SPACE]:send(k)
func chip(x,y,w,h,s,lit=false):
	var rect=Rect2(x,y,w,h)
	panel(rect,SEA if lit else Color('0c2235ec'),16)
	label(s,x,y+h/2+8,21,NAVY if lit else Color.WHITE,w)
func pad(k,c):
	var on=g.fingers.values().has(k) or pop.has(k)
	var r=radius(k)-(6 if on else 0)
	var col=SUN if k in [KEY_SPACE,KEY_E] else SEA
	var ink=NAVY if on else Color.WHITE
	if k in [KEY_A,KEY_D]:
		if on:draw_circle(c,53,col)
		var signx=1 if k==KEY_D else -1
		draw_polyline(PackedVector2Array([c+Vector2(-10*signx,-20),c+Vector2(12*signx,0),c+Vector2(-10*signx,20)]),ink,8,true)
		return
	draw_circle(c,r+4,Color(NAVY,.90 if bold else .58))
	draw_circle(c,r-6,col if on else Color(col,.11))
	draw_arc(c,r,0,TAU,64,Color(col,.87),2.6,true)
	if k==KEY_SPACE:
		for j in 2:
			var b=c+Vector2(0,17*j-12)
			draw_polyline(PackedVector2Array([b+Vector2(-23,9),b+Vector2(0,-9),b+Vector2(23,9)]),Color(ink,1. if g.jumps<2-j else .25),7,true)
	elif k==KEY_E:
		label('GO' if g.exit_id()>=0 and g.roaming else 'OWL',c.x-r,c.y+7,22,ink,r*2)
		draw_arc(c,r+3,-PI/2,-PI/2+TAU*g.hold/.48,42,SUN,6,true)
	else:
		draw_polyline(PackedVector2Array([c+Vector2(-23,-16),c+Vector2(-7,6),c+Vector2(24,6)]),ink,6,true)
		draw_line(c+Vector2(-25,17),c+Vector2(24,17),ink,3,true)
		draw_circle(c+Vector2(-5,-16),7,ink)
func _draw():
	if not g.touch_mode or g.wipe>=0 or g.mode in ['list','pin']:return
	if g.mode=='lab':
		var titles=['Exit','Prev','Next','Reset','Zones','Slow','Run' if g.frozen else 'Hold','Step','On hit','Copy']
		for i in 10:chip(128*i+3,10,122,74,titles[i],(i==4 and g.debug_on) or (i==5 and g.slow) or (i==6 and g.frozen) or (i==8 and g.hold_hit))
		panel(Rect2(20,91,1240,46),Color('061829d9'),14)
		label(g.summary_line(),38,121,20,SEA)
		label(g.metrics() if not g.hit_info else g.hit_info,346,121,18)
		if g.state=='clear':chip(450,319,380,85,'Complete  /  Tap to retry',true);return
	elif g.state=='menu':chip(32,28,120,74,'Back');return
	elif g.state=='pause':
		var a=['Lefty' if lefty else 'Righty','Large' if large else 'Standard','Bold' if bold else 'Soft','Eco 30' if g.eco else 'Smooth 60','Raised' if high else 'Low']
		for i in 5:chip(94+220*i,515,211,83,a[i],[lefty,large,bold,g.eco,high][i])
		for i in 5:label(['Jump side','Button size','Contrast','Frame cap','Reach'][i],94+220*i,640,20,Color.WHITE,211)
		return
	elif g.state in ['clear','won']:
		for i in 3:chip(310+i*224,403,212,89,['Map','Retry','Map' if g.state=='won' else 'Next'][i],i==2)
		return
	elif g.state=='dock' and g.wait<=0:
		chip(1170,19,90,79,'Back' if g.state=='dock' else 'II')
	if g.state=='dock':chip(450,597,380,87,'TAP TO WAKE',true)
	if g.state=='run' and g.wait<=0 and g.kneeling<0:
		var keys=layout()
		var c=(keys[KEY_A]+keys[KEY_D])*.5
		var r=radius(KEY_A)
		panel(Rect2(c.x-76-r,c.y-r,152+2*r,r*2),Color(NAVY,.88 if bold else .58),int(r))
		draw_line(c+Vector2(0,-22),c+Vector2(0,20),Color(SEA,.4),2)
		draw_polyline(PackedVector2Array([c+Vector2(-10,31),c+Vector2(0,40),c+Vector2(10,31)]),SUN if g.held(KEY_S) else SEA,3,true)
		for k in keys:pad(k,keys[k])
func label(s,x,y,size,c=Color.WHITE,w=-1):
	draw_string(ThemeDB.fallback_font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_CENTER if w>0 else HORIZONTAL_ALIGNMENT_LEFT,w,size,c)
func panel(r,c,radius=14):
	var style=StyleBoxFlat.new()
	style.bg_color=c
	style.set_corner_radius_all(radius)
	draw_style_box(style,r)
