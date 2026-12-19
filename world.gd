extends 'res://arena.gd'
const W=preload('res://wilds.gd')
const FILE='user://heartwood_v1.cfg'
signal entered_region(id:int,anchors:Dictionary)
signal guardian_lit(id:int)
signal leaving_region(id:int)
var visited=[]
var awake=[]
var anchor=6
var lens=4
var prior='run'
var mist=0.
var latch=false
var journal=ConfigFile.new()
func _ready():
	super._ready()
	if bot:return
	roaming=true;W.apply(book);ROUTES=book.routes
	if journal.load(FILE)==OK:
		visited=journal.get_value('forest','seen',[]);awake=journal.get_value('forest','owls',[])
	enter(journal.get_value('forest','region',4),journal.get_value('forest','slot',6));state='title'
func record():
	if mode!='' or bot or 'qa' in OS.get_cmdline_user_args():return
	for pair in [['region',stage],['slot',anchor],['seen',visited],['owls',awake]]:journal.set_value('forest',pair[0],pair[1])
	journal.save(FILE)
func enter(id,slot):
	leaving_region.emit(stage);stage=id;anchor=slot;age=0;load_route();state='run';mist=1.;latch=true
	if not visited.has(id):visited.append(id)
	entered_region.emit(id,{'west':center(0),'east':center(12),'court':center(6),'arena':center(9)})
func respawn():
	if not roaming or mode!='':super.respawn();return
	checkpoint=0;super.respawn();checkpoint=6 if stage in awake else 0
	floor_id=anchor;pos=blocks[anchor]+Vector2(155 if anchor==6 else 300,0);cam=clampf(pos.x-640,0,finish_x()-1000);fingers.clear()
func lab_case(n):
	roaming=false;super.lab_case(n)
func leave():
	super.leave();roaming=true;respawn()
func songs():
	var n=0
	for i in W.peaks:
		if i in awake:n+=1
	return n
func exit_id():
	if floor_id not in W.sites or absf(pos.x-blocks[floor_id].x-300)>103:return -1
	return W.links[stage][W.sites.find(floor_id)]
func nearby(i):
	if not roaming:return super.nearby(i)
	return super.nearby(i) or exit_id()>=0
func interact(i,dt):
	if not roaming:super.interact(i,dt);return
	if not held(KEY_E):latch=false
	if latch:hold=0;return
	var dst=exit_id()
	if dst<0:super.interact(i,dt);return
	if dst==9 and songs()<3 or not held(KEY_E):hold=0;return
	hold+=dt
	if hold>=.48:
		var slot=W.sites[W.links[dst].find(stage)]
		enter(dst,slot);record();ping(6)
func ceremony(dt):
	super.ceremony(dt)
	if roaming and checkpoint==6 and stage not in awake:
		awake.append(stage);anchor=6;record();guardian_lit.emit(stage)
func _physics_process(dt):
	if roaming:mist=maxf(0,mist-dt*2.8)
	super._physics_process(dt)
func chart():
	if state=='atlas':state=prior
	elif state in ['run','pause'] and wait<=0 and kneeling<0 and spring_id<0:
		prior=state;state='atlas';lens=stage
	fingers.clear();hold=0
func nodepos(i):return Vector2(375,104) if i==9 else Vector2(134+i%3*241,251+(i/3)*164)
func warp():
	if stage in awake and lens in awake and stage!=lens:
		enter(lens,6);record();ping(7)
func _input(e):
	if not roaming or mode!='':super._input(e);return
	if wipe>=0 or wait>0:return
	var k=e.keycode if e is InputEventKey and e.pressed and not e.echo else 0
	var tap=e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT
	var p=e.position if tap else Vector2(-1,-1)
	if state=='title':
		if k==KEY_F2 or ENTRY_BTN.has_point(p):request_access();return
		if k in [KEY_SPACE,KEY_ENTER] or tap:transition('dock')
		return
	if state=='atlas':
		if k in [KEY_ESCAPE,KEY_TAB,KEY_M] or p.x>1110 and p.y<132:chart();return
		if k in [KEY_SPACE,KEY_ENTER] or Rect2(796,500,394,97).has_point(p):warp();return
		if k in [KEY_LEFT,KEY_RIGHT]:lens=posmod(lens+(1 if k==KEY_RIGHT else -1),10)
		for i in 10:
			if nodepos(i).distance_to(p)<82:lens=i
		return
	if k in [KEY_TAB,KEY_M] or state=='run' and p.x>990 and p.x<1144 and p.y<125:chart();return
	if state=='run' and p.x>=1144 and p.y<125:open_pause();return
	super._input(e)
func transition(where):
	if roaming:
		if where=='menu':where='title'
		if where=='begin':where='reboot'
	super.transition(where)
func title_screen():
	draw_texture_rect(COVER,Rect2(-15,-12,1310,748),false)
	fireflies();draw_texture_rect(LOGO,Rect2(266,47+4*sin(ui),748,212),false)
	panel(Rect2(453,260,374,45),BASE,20);label('H E A R T W O O D',453,291,22,GOLD,374)
	sprite(int(ui*4)%4,Vector2(640,515+5*sin(ui*2)),174)
	panel(Rect2(432,550,416,95),BASE,43);panel(Rect2(437,552,406,80),MINT,41)
	label('Continue' if journal.has_section('forest') else 'Enter the forest',437,602,30,BASE,406)
func sky():
	if not roaming:super.sky();return
	var bg=COVER if stage<3 or stage==9 else MOON
	var tint=Color(W.colors[stage]).lerp(Color.WHITE,.36)
	draw_texture_rect(bg,Rect2(-380*cam/maxf(1,finish_x()-1000),-96-cy*.17,1660,950),false,tint)
	box(0,0,1280,720,Color('0d162840') if stage<6 else Color('12103d75'))
	instrument()
	for j in (17 if eco else 44):
		var p=Vector2(fposmod(j*172.7-cam*.35+clock*18,1300),fposmod(j*94-clock*14,730))
		draw_circle(p,1.8+sin(j+clock),Color(W.colors[stage]))
func portal():
	if not roaming:super.portal();return
	for d in 4:
		var dst=W.links[stage][d];var v=blocks[W.sites[d]]+Vector2(300,0)
		if v.x<cam-120 or v.x>cam+1400:continue
		if dst<0:
			draw_texture_rect(OWL,Rect2(v.x-44,v.y-117,88,118),false,Color('719389'));continue
		var locksky=dst==9 and songs()<3
		var hue=Color('ff916c') if locksky else Color(W.colors[dst]);var q=v+UP*75
		halo(q,92,hue);draw_circle(q,49,Color('102037dc'))
		if not locksky:
			draw_set_transform(q,clock*.56,Vector2(.94,1.))
			draw_texture_rect(preload("res://abyss.png"),Rect2(-47,-47,94,94),false,hue)
			draw_set_transform(Vector2(-cam,-cy))
		draw_texture_rect(DOOR,Rect2(v.x-61,v.y-157,122,159),false,hue)
		var title="Need 3 songs" if locksky else W.signs[d]+"  ·  "+W.names[dst]
		panel(Rect2(v.x-157,v.y-211,314,43),BASE,20);label(title,v.x-157,v.y-181,21,hue,314)
		if exit_id()==dst and not touch_mode and not locksky:label('Hold E',v.x-80,v.y-224,20,Color.WHITE,160)
func sandbox_hud():
	if not roaming:return super.sandbox_hud()
	if state=='atlas':draw_chart();return true
	if state=='pause':pause_screen();return true
	if state=='run' and kneeling<0:
		panel(Rect2(43,30,310,77),Color('071c2ad9'),30)
		label(W.names[stage],69,63,23,Color.WHITE);label('Dawn restored' if 9 in awake else 'Wind songs   %d / 3'%mini(3,songs()),69,89,17,GOLD)
		for j in 2:
			var c=Vector2(1082+110*j,69);draw_circle(c,41,BASE)
			if j==1:
				for h in [-1,1]:box(c.x+7*h-3,c.y-12,6,24,MINT)
			else:
				draw_arc(c,17,0,TAU,36,MINT,2,true);poly([c+Vector2(9,-14),c+Vector2(-3,-2),c+Vector2(-9,14),c+Vector2(4,2)],GOLD)
		if age<3.8:label(W.lore[stage],355,80,23,Color.WHITE,662)
	if mist>0:box(0,0,1280,720,Color(.035,.11,.16,mist))
	return true
func draw_chart():
	box(0,0,1280,720,Color('061620f5'))
	label('F O G W O O D',52,63,18,MINT);label('Close',1110,78,25,Color.WHITE,134)
	for i in 10:
		for j in W.links[i]:
			if j>i:draw_dashed_line(nodepos(i),nodepos(j),MINT if i in visited and j in visited else Color('38505b'),3,9)
	for i in 10:
		var v=nodepos(i);var col=GOLD if i in awake else MINT if i in visited else DIM
		draw_circle(v,33,BASE);draw_arc(v,26,0,TAU,40,col,3,true)
		if i==lens:draw_arc(v,37,0,TAU,48,Color.WHITE,2,true)
		if i==stage:draw_circle(v,11,Color.WHITE)
		elif i in awake:diamond(v,13,GOLD)
		else:draw_circle(v,5,col)
		panel(Rect2(v.x-106,v.y+40,212,36),BASE,15);label(W.names[i] if i in visited or i==9 else 'Uncharted',v.x-106,v.y+65,20,col,212)
	panel(Rect2(780,135,432,487),Color('153447'),30)
	label('ATLAS     /     %d OF 10'%visited.size(),817,189,19,MINT)
	label(W.names[lens],817,249,34,Color.WHITE)
	label(W.lore[lens] if lens in visited else 'Follow a connecting gate.',817,297,20,DIM)
	label('Wake owls at any 3 corners.',817,363,22,GOLD);label('Then climb from Sun Belfry.',817,398,21,Color.WHITE)
	label('Gold rings allow owl travel.',817,463,19,DIM)
	var live=stage in awake and lens in awake and lens!=stage
	button(Rect2(808,509,374,80),'Travel to owl' if live else 'You are here' if lens==stage else 'Both owls must be awake',live)
# Distant instruments. Their movement follows local time, never player speed.
func instrument():
	var pt=Vector2(644+sin(stage*4)*85-(cam/(finish_x()-1000)-.5)*385,229)
	var ink=Color('0a203884');var light=Color(W.colors[stage],.78)
	if stage in [0,3,5]:
		var n=[6,12,18][[0,3,5].find(stage)]
		draw_line(pt,pt+Vector2(0,565),ink,29)
		draw_arc(pt,159,0,TAU,90,ink,8,true)
		for j in n:
			var v=Vector2.from_angle(j*TAU/n+clock*(.17 if stage==0 else -.1))
			draw_line(pt+v*20,pt+v*162,ink,6,true)
			poly([pt+v*59,pt+v*154,pt+v.rotated(.19)*148],light)
		draw_circle(pt,24,ink);diamond(pt,15,light)
	elif stage in [1,6,7]:
		for j in (3 if stage==1 else 7):
			var q=pt+Vector2((j-(1 if stage==1 else 3))*112,63*sin(j*4+stage)+10*sin(clock+j))
			draw_line(q,Vector2(q.x,0),ink,5)
			if stage==1:
				draw_circle(q,33,ink);box(q.x-36,q.y,72,41,ink);box(q.x-43,q.y+40,86,6,light);draw_circle(q+Vector2(0,55),8,light)
			else:
				box(q.x-14,q.y,28,530,ink);box(q.x-18,q.y,36,6,light);draw_line(q,q+Vector2(0,128),light,2)
	else:
		for j in 3:
			draw_arc(pt,80+j*42,0,TAU,90,ink,8,true)
			draw_arc(pt,80+j*42,j+clock*.21,j+clock*.21+2,38,light,3,true)
		for j in 12:
			var p=pt+Vector2.from_angle(TAU*j/12+clock*.06)*123
			diamond(p,7,light)
		if stage==4:
			for j in 2:draw_line(pt,pt+Vector2.from_angle(clock*(.3+j*.5))*float(66+j*36),ink,7,true)
		elif stage==2:
			for j in 7:diamond(pt+Vector2(sin(j*7)*55,cos(j)*72),12,light)
		else:
			draw_circle(pt,51,light);halo(pt,110,light)
			if stage==8:draw_circle(pt+Vector2(22,-12),44,ink)
func button_rect(i):
	return Rect2(393+171*i,241,152,113) if i<3 else Rect2(503+(i-3)*142,374,131,100)
func pause_screen():
	box(0,0,1280,720,Color('05172ae6'))
	pixels('PAUSED',Vector2(532,154),6,Color.WHITE)
	for j in 5:
		var r=button_rect(j);var q=r.get_center();var col=Color('69ca73') if j<3 else Color('47608b')
		if j==focus_id:col=col.lightened(.16)
		panel(r,Color('112636'),21);r.size.y-=10;r.position.y+=depths[j]*9;panel(r,col,20)
		label(['Home','Return','Resume','SFX off' if muted else 'SFX on','Music off' if not tunes else 'Music on'][j],r.position.x,r.position.y+r.size.y/2+8,23,Color.WHITE,r.size.x)
	if not touch_mode:label('Tab   Atlas       /       Esc   Resume',0,563,23,MINT,1280)
func _exit_tree():
	for player in get_children():
		if player is AudioStreamPlayer:
			player.stop();player.stream=null
	notes.clear()
