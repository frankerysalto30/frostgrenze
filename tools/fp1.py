exec(open("/home/user/tools/fpv.py").read())
bpy.ops.wm.open_mainfile(filepath="/home/user/tools/human.blend")
RX=-.12; GY=-.34; GZ=1.545
g=rifle(); g.name="Rifle"
sc=.193
g.data.transform(Matrix.Scale(sc,4))
rot=Matrix.Rotation(-math.pi/2,4,'Z')   # +X -> -Y
gun_only=g.copy(); gun_only.data=g.data.copy(); bpy.context.scene.collection.objects.link(gun_only); gun_only.name="RifleWorld"; gun_only.data.transform(rot)
g.data.transform(Matrix.Translation((RX,GY,GZ))@rot)
# right wrist behind/below grip; left wrist under forestock
curlR={"index":(35,45,25),"middle":(55,65,40),"ring":(58,68,42),"pinky":(60,68,42)}
P={'r':((RX-.040,GY+.085,GZ-.035),(.25,-.85,-.10),(.90,.28,.10),curlR,((0,0,25),(0,0,20),(0,0,20)),(-.55,.1,1.1)),
   'l':((RX+.068,GY-.265,GZ-.062),(-.62,-.70,.15),(-.10,.15,.97),(38,48,30),((0,10,55),(0,10,25),(0,10,20)),(.45,-.1,1.05))}
h=hands(P,"R")
objs=[g]+h
export(objs,"/home/user/game/assets/models/fp_rifle.glb"); shot(objs,"/tmp/r/rf_")
bpy.ops.object.select_all(action='DESELECT'); gun_only.select_set(True)
bpy.ops.export_scene.gltf(filepath="/home/user/game/assets/models/rifle.glb",export_format='GLB',use_selection=True,export_animations=False)
