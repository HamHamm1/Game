import bpy,os
# The owner's villager, the base of every other body.
NPC=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../godot/assets/npc/')
SRC=NPC+'villager_walk_fixed.glb'
def load(p):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=p)
    return [o for o in bpy.data.objects if o.type=='MESH' and o.data.shape_keys is None and len(o.data.vertices)>1000][0],[o for o in bpy.data.objects if o.type=='ARMATURE'][0]
