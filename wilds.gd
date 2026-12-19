extends RefCounted
# N/E/S/W are physical doors at sites 3, 12, 9, 0. Each path is traversable in reverse.
const names=['Wind Loom','Sun Belfry','Glass Orchard','Willow Lock','Heartwell','Ember Foundry','Silt Archive','Root Choir','Night Lens','First Light']
const colors=['ffbb79','ffe39d','ffd0bc','82efe0','b1ffcc','ffc185','81caff','a4bcff','dcb1ff','fff8bf']
const links=[[-1,1,3,-1],[9,2,4,0],[-1,-1,5,1],[0,4,6,-1],[1,5,7,3],[2,-1,8,4],[3,7,-1,-1],[4,8,-1,6],[5,-1,-1,7],[-1,-1,1,-1]]
const signs=['Rise','East','Descend','West']
const sites=[3,12,9,0]
const peaks=[0,2,6,8]
const lore=['Wind threads the idle sails.','Three songs turn the sky key.','A thaw runs under the ice.','Even the river has gears.','The forest was once a clock.','Furnaces breathe in pairs.','Mud remembers every footstep.','Roots carry the lost music.','The lens collects the last stars.','Dawn returns to the canopy.']
const spans=['auhapsclbaBha','abnaolcafatua','aivarhcnsaiba','ahlahtcbhafla','apnabscrnapha','axqaypcvsaxra','agiaqrcgtamba','atfazhcflaBva','aymawtcivaxsa','alfaovchyawBa']
const levels=['2334322332112','2112343422322','2343211233212','2212344321122','2222332332222','2112321233212','2223211234322','2321123432122','2212343221122','2344332112344']
static func apply(b):
	for i in 10:
		var x=0
		b.routes[i]=[];b.kinds[i]=[]
		for j in 13:
			var k=spans[i][j]
			var w=600 if j in sites else 480 if k=='c' else b.widths.get(k,480)
			var gap=0 if j==12 else 120+40*((i+j)%3)
			if i==4:gap=100 if j!=12 else 0
			b.routes[i].append([x,600-40*int(levels[i][j]),w,gap]);b.kinds[i].append(k);x+=w+gap
