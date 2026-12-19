extends RefCounted
const names=['Fern Hollow','Root Tunnels','Willow Ferry','Amber Bog','Lantern Mill','Echo Grove','Bell Ravine','Broken Viaduct','Thorn Cathedral','The Last Lantern']
const hints=['Jump the thorns. Duck under the saw','Stay low under the ancient roots','Ride the ferry and the lifts','Watch your footing on wet moss','Wait for the stone press to rise','Cross the fragile spans','Wait for the swinging bells','Springs launch you across ravines','Read the lights before you move','Link the ten forest trials']
const colors=['95bec3','93b6bd','9acaca','b1c1a2','bdb59b','87b6c9','93b8c9','a5b9ab','8fa5bf','95bec3']
const maps=[
'2a3 2s4 3p3 4b4 3c3 2r4 1s5 2n4 4p3 4c4 3r4 2w5 1s4 2e0',
'3a4 2r3 1p4 2r4 3c3 4w4 3b5 1v4 0r5 2c4 3m4 4p5 3r5 1s5 2e0',
'2a5 2h5 2l5 3b4 4c5 3h5 2s5 2l5 3r4 2c5 1h6 1h5 2l4 3w4 2b5 2e0',
'3a4 2i5 1g4 2q5 3c4 4b5 3i6 2r4 1u4 1g4 2c5 2q6 3w5 2i5 1m5 2e0',
'2a4 2x5 3v5 4p5 3c5 2y4 1q5 1x5 2r5 3c5 4v4 3y5 2m6 1x5 1s5 2e0',
'3a5 3h5 2f5 2t5 3c5 4z5 3h5 2r5 1v6 2c5 3t5 3f5 2h5 2z5 3w6 2f5 1e0',
'2a5 2o4 3n5 4u5 4c5 3o5 2h6 2l5 3n5 2r6 1c5 1u5 2o5 3y6 4n5 3v5 2e0',
'1a5 1B12 4b5 3t5 2c5 1f5 1B13 3v5 2l5 3c5 4z5 3h6 2h5 2B13 4r5 3m6 2o5 2e0',
'2a5 3v6 4y6 3w5 2r5 1c5 1x5 2t6 3o5 4n5 3c6 2v5 2f5 1B13 3m6 3q6 4r5 2y5 1e0',
'2a5 3r6 2h6 2f5 2t6 3y5 3c5 2o6 2x5 1B13 4l5 3m6 2c5 2z5 1h5 1n5 2v5 3r6 4c5 3u5 2v6 1B13 4w6 3o6 2e0']
const widths={'h':240,'l':240,'t':240,'z':240,'f':240,'n':200,'c':360,'B':400,'g':360,'i':400,'u':400,'q':400,'e':600,'a':480,'r':520,'b':520}
# Shared type registry: [display name, optional approach gap, optional exit gap].
# Even uncatalogued map tokens are discovered automatically by the lab.
const devices={
 'a':['Boot & movement'], 'gap':['Double jump',320,0], 'n':['Narrow landing',160,160],
 'p':['Stone pillar'], 'b':['Drop bridge'], 'r':['Slide tunnel'],
 's':['Fixed spikes'], 'v':['Pulse spikes'], 'm':['Moving spikes'], 'w':['Rotary saw'],
 'x':['Stone press'], 'y':['Laser'], 'o':['Pendulum'],
 'h':['Ferry',160,160], 'l':['Lift',120,120], 't':['Weight platform',120,120],
 'f':['Brittle tile',120,120], 'z':['Drop platform',120,120],
 'i':['Ice'], 'g':['Mud'], 'q':['Conveyor'], 'u':['Headwind'], 'B':['Mushroom',0,480],
 'c':['Owl shrine',0,200], 'pit':['Pit & respawn',160,0], 'e':['Portal']}
var routes=[]
var kinds=[]
func _init():
	for m in maps:
		var row=[]
		var types=[]
		var x=0
		for t in m.split(' '):
			var k=t[1]
			var w=widths.get(k,560+40*((row.size()+routes.size())%3))
			var gap=int(t.substr(2))*40
			row.append([x,600-int(t[0])*40,w,gap])
			types.append(k)
			x+=w+gap
		routes.append(row)
		kinds.append(types)
