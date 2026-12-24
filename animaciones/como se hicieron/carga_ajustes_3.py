import bpy
from mathutils import Vector
sc=bpy.data.scenes["Carga de ki"]; A=[o for o in sc.objects if o.name.split(".")[0]=="Armature"][0]; mw=A.matrix_world.to_3x3(); a=A.animation_data; n=0
fc=[]
for l in a.action.layers:
    for st in l.strips:
        cb=st.channelbag(a.action_slot)
        if cb: fc+=list(cb.fcurves)
for h,sg in (("RightUpperArm",1),("LeftUpperArm",-1)):
    M=mw@A.data.bones[h].matrix_local.to_3x3(); cs={c.array_index:c for c in fc if c.data_path=='pose.bones["%s"].location'%h}
    ks={i:{round(k.co.x):k for k in c.keyframe_points} for i,c in cs.items()}
    for f in ks[0]:
        o=M@Vector([ks[i][f].co.y for i in range(3)]) # x, atras=-y, arriba=z
        if o.x*sg>0.01:
            v=M.inverted()@Vector((-0.04*sg,max(o.y,-0.16),min(o.z,0)))
            for i in range(3): ks[i][f].co.y=v[i]
            n+=1
    for c in cs.values(): c.update()
print("hombros cerrados",n)