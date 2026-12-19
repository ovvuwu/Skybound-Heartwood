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
	lefty=settings.get_value('pad','swap',false)
	large=settings.get_value('pad','large',false)
	bold=settings.get_value('pad','bold',false)
	g.eco=settings.get_value('pad','eco',OS.has_feature('mobile') or OS.has_feature('web'))
	perf()
func perf():
	if g.touch_mode and not 'test' in OS.get_cmdline_user_args():Engine.max_fps=30 if g.eco else 60
func store():
	for opt in ['large','bold'] :settings.set_value('pad',opt,get(opt))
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
func layout():
	var keys={KEY_A:Vector2(116,600),KEY_D:Vector2(271,600),KEY_S:Vector2(161,441),KEY_SPACE:Vector2(1157,557),KEY_SHIFT:Vector2(984,607)}
	if g.nearby(g.floor_id) or g.hold>0:keys[KEY_E]=Vector2(1025,432)
	if lefty:
		for k in keys:keys[k]=Vector2(1280-keys[k].x,keys[k].y)
	return keys
func radius(k):return (76 if k==KEY_SPACE else (54 if k==KEY_S else 63))+(11 if large else 0)
func hit(p):
	var keys=layout();var best=0;var dist=INF
	for k in keys:
		var d=p.distance_to(keys[k])
		if d<radius(k)+18 and d<dist:best=k;dist=d
	return best
func drag(i,p):
	if pointer_id==i:g.cursor=p
	if not g.fingers.has(i):return
	var k=g.fingers[i]
	if k in [KEY_A,KEY_D,0]:
		var v=hit(p)
		g.fingers[i]=v if v in [KEY_A,KEY_D] else 0
	elif k in [KEY_S,KEY_E] and hit(p)!=k:g.fingers.erase(i)
func touch(i,p,down,cancel):
	if not down:
		g.fingers.erase(i)
		if pointer_id==i:
			pointer_id=-99
			if cancel:g.pressed_id=-1
			else:click(p,false)
		return
	if g.mode in ['pin','list']:click(p,true);return
	if g.wipe>=0:return
	if g.mode=='lab':
		if p.y<98:
			var ix=clampi(int(p.x/128),0,9)
			send([KEY_ESCAPE,KEY_LEFT,KEY_RIGHT,KEY_R,KEY_H,KEY_T,KEY_F,KEY_N,KEY_K,KEY_C][ix]);return
		if g.state=='clear':send(KEY_R);return
	elif g.state in ['title','menu']:
		if g.state=='menu' and p.x<154 and p.y<110:send(KEY_ESCAPE)
		else:click(p,true)
		return
	elif g.state=='pause':
		if p.y>=505 and p.y<=612 and p.x>=158 and p.x<1122:
			match int((p.x-158)/241):
				0:lefty=not lefty
				1:large=not large
				2:bold=not bold
				3:g.eco=not g.eco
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
	var r=radius(k)-(5 if on else 0)
	var col=SUN if k in [KEY_SPACE,KEY_E] else SEA
	draw_circle(c+Vector2(0,5),r+2,Color(NAVY,0.56))
	draw_circle(c,r,col if on else Color(NAVY,0.86 if bold else 0.48))
	draw_arc(c,r-2,0,TAU,52,Color(col,0.95 if bold else 0.75),4,true)
	var ink=NAVY if on else Color.WHITE
	if k in [KEY_A,KEY_D,KEY_S,KEY_SPACE]:
		var a={KEY_A:PI,KEY_D:0.,KEY_S:PI/2,KEY_SPACE:-PI/2}[k]
		var b=c+Vector2(0,-9 if k==KEY_SPACE else 0)
		draw_polyline(PackedVector2Array([b+Vector2(-11,-21).rotated(a),b+Vector2(10,0).rotated(a),b+Vector2(-11,21).rotated(a)]),ink,9,true)
		if k==KEY_SPACE:
			for j in 2:draw_circle(c+Vector2(j*23-11,28),6,ink if j<2-g.jumps else Color(ink,0.2))
	elif k==KEY_E:
		label('HOLD',c.x-r,c.y+8,23,ink,r*2)
		draw_arc(c,r+5,-PI/2,-PI/2+TAU*g.hold/.48,40,Color.WHITE,6,true)
	else:
		for j in 2:draw_line(c+Vector2(-25+8*j,-18+10*j),c+Vector2(24,-18+10*j),ink,5,true)
		label('SLIDE',c.x-r,c.y+25,20,ink,r*2)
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
		var a=['Lefty' if lefty else 'Righty','Large' if large else 'Standard','Bold' if bold else 'Soft','Eco 30' if g.eco else 'Smooth 60']
		for i in 4:chip(163+241*i,515,231,83,a[i],[lefty,large,bold,g.eco][i])
		for i in 4:label(['Jump side','Button size','Contrast','Frame cap'][i],163+241*i,640,20,Color.WHITE,231)
		return
	elif g.state in ['clear','won']:
		for i in 3:chip(310+i*224,403,212,89,['Map','Retry','Map' if g.state=='won' else 'Next'][i],i==2)
		return
	elif g.state in ['dock','run'] and g.wait<=0:
		chip(1170,19,90,79,'Back' if g.state=='dock' else 'II')
	if g.state=='dock':chip(450,597,380,87,'TAP TO WAKE',true)
	if g.state=='run' and g.wait<=0 and g.kneeling<0:
		var keys=layout()
		for k in keys:pad(k,keys[k])
func label(s,x,y,size,c=Color.WHITE,w=-1):
	draw_string(ThemeDB.fallback_font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_CENTER if w>0 else HORIZONTAL_ALIGNMENT_LEFT,w,size,c)
func panel(r,c,radius=14):
	var style=StyleBoxFlat.new()
	style.bg_color=c
	style.set_corner_radius_all(radius)
	draw_style_box(style,r)
