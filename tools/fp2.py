exec(open("/home/user/tools/fpv.py").read())
bpy.ops.wm.open_mainfile(filepath="/home/user/tools/human.blend")
a=axe(); w=a.copy(); w.data=a.data.copy(); w.name="AxeWorld"; bpy.context.scene.collection.objects.link(w)
B=Vector((-.25,-.56,1.36)); a.data.transform(Matrix.Scale(.86,4))
a.data.transform(Matrix.Translation(B)@Matrix.Rotation(math.radians(30),4,'X')@Matrix.Rotation(math.radians(12),4,'Y'))
P={'r':((B.x-.040,B.y+.035,B.z+.085),(.30,-.90,.05),(.93,.25,-.05),(62,68,42),((0,0,25),(0,0,20),(0,0,20)),(-.5,.1,1.0))}
h=hands(P,"A"); objs=[a]+h
export(objs,"/home/user/game/assets/models/fp_axe.glb"); shot(objs,"/tmp/r/ax_")
bpy.ops.object.select_all(action='DESELECT'); w.select_set(True)
bpy.ops.export_scene.gltf(filepath="/home/user/game/assets/models/axe.glb",export_format='GLB',use_selection=True,export_animations=False)
