"""blender -b --factory-startup --python-exit-code 1 -P tools/nature_mesh.py"""
from pathlib import Path
from math import sin,cos,tau
import random
import bpy
import numpy as np
from mathutils import Vector as V

bpy.ops.wm.read_factory_settings(use_empty=True)
root=Path(__file__).resolve().parents[1]
random.seed(17)
rng=np.random.default_rng(17)
rand=random.uniform
Z=V((0,0,1))
def radial(a):
    return V((cos(a),sin(a),0))

# Author one UV atlas with bark ridges, mottled foliage and granite striations.
colors="765037 466331 71933E 95AD4A 234D3D 376948 578953 83904A 625F5B 918D83 B5AD94 9CA674 659239 A4BA4F AB75C7 D8AC68".split()
pixels=np.ones((512,512,4),np.float32)
y,x=np.indices((128,128))/128
for i,h in enumerate(colors):
    rgb=np.array(list(bytes.fromhex(h)))/255
    noise=sum(rng.normal(size=(n,n)).repeat(128//n,0).repeat(128//n,1)*0.049 for n in [8,16,32,64,128])
    light=0.72+y*0.49+noise
    if i==0:
        light+=0.17*np.sin(93*x+2*np.sin(8*y+x*23))
    elif 8<=i<=11:
        light+=0.15*(np.sin(33*y+18*x+noise*4)>0.92)
    else:
        light+=0.09*np.sin(51*x+5*np.sin(y*36))
    row,col=128*(i//4),128*(i%4)
    pixels[row:row+128,col:col+128,:3]=np.clip(light[:,:,None]*rgb,0,1)
img=bpy.data.images.new('Vale',512,512,alpha=False)
img.pixels.foreach_set(pixels.ravel())
img.filepath_raw=str(root.parent/'Vale.png')
img.file_format='PNG'
img.save()
img.pack()
mat=bpy.data.materials.new('Vale')
mat.use_nodes=True
node=mat.node_tree.nodes.new('ShaderNodeTexImage')
node.image=img
bs=mat.node_tree.nodes.get('Principled BSDF')
mat.node_tree.links.new(node.outputs[0],bs.inputs['Base Color'])
bs.inputs['Roughness'].default_value=0.92
verts,faces,uv=[],[],[]
def surface(rings,tile):
    start=len(verts)
    n=len(rings[0])
    last=len(rings)-1
    for ring in rings:
        verts.extend(ring)
    def face(ids,coords):
        faces.append(tuple(start+i for i in ids))
        uv.extend([((tile%4+0.05+u*0.9)/4,(tile//4+0.05+v*0.9)/4) for u,v in coords])
    for j in range(last):
        for i in range(n):
            a=j*n+i
            b=j*n+(i+1)%n
            face([a,b,b+n,a+n],[(i/n,j/last),((i+1)/n,j/last),((i+1)/n,(j+1)/last),(i/n,(j+1)/last)])
    for j in [0,last]:
        ids=list(range(n)) if j else list(reversed(range(n)))
        face([j*n+i for i in ids],[(0.5+0.44*cos(tau*i/n),0.5+0.44*sin(tau*i/n)) for i in ids])

def stem(a,b,r,t,tile=0,n=6):
    axis=(b-a).normalized()
    u=axis.orthogonal().normalized()
    v=axis.cross(u)
    surface([[p+(u*cos(i*tau/n)+v*sin(i*tau/n))*w for i in range(n)] for p,w in [(a,r),(b,t)]],tile)

def crown(p,r,h,tile,kind='leaf',n=8):
    levels={'leaf':[(-0.84,0.42),(-0.23,1),(0.46,0.86),(0.93,0.33)],
            'rock':[(-0.75,0.8),(0.16,1),(0.79,0.64)],
            'pine':[(-0.2,0.35),(0,1),(0.44,0.61),(1,0.04)]}[kind]
    rings=[]
    turn=rand(0,tau)
    for j,(z,w) in enumerate(levels):
        ring=[]
        for i in range(n):
            edge=kind=='pine' and j==1 and i%2==0
            a=turn+tau*i/n+j*0.12
            ring.append(p+radial(a)*r*w*rand(0.8,1.19)*(1.21 if edge else 1)+Z*h*(z+rand(-0.13,0.12)-(0.27 if edge else 0)))
        rings.append(ring)
    surface(rings,tile)

def finish(name,x,y):
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(verts,[],faces)
    assert not mesh.validate()
    layer=mesh.uv_layers.new()
    for loop,pair in zip(layer.data,uv):
        loop.uv=pair
    mesh.materials.append(mat)
    obj=bpy.data.objects.new(name,mesh)
    obj.location=(x,y,0)
    bpy.context.collection.objects.link(obj)
    mesh.calc_loop_triangles()
    print(name,len(mesh.loop_triangles))
    verts.clear()
    faces.clear()
    uv.clear()

for key,x in [('oak',-16),('poplar',-4),('cedar',6)]:
    oak=key=='oak'
    base=Z*4+radial(2)*0.38
    stem(-Z*0.7,base,1 if oak else 0.7,0.58)
    stem(base,Z*14,0.63,0.18)
    for i in range(5):
        stem(Z*1.7,radial(i*1.26)*rand(1.4,2.3)-Z*0.17,0.49,0.18)
    if key=='cedar':
        for i in range(7):
            crown(Z*(5.1+1.91*i),4.6-i*0.47,5.2-i*0.2,4+i//3,'pine',18)
    else:
        for i in range(12):
            a=i*2.4
            d=radial(a)
            p=d*((4.4-i*0.16) if oak else (1.64-i*0.07))+Z*(8+i*(0.57 if oak else 0.86))
            elbow=d*(2 if oak else 0.75)+Z*(p.z-2.3)
            stem(Z*(p.z-4.2),elbow,0.37,0.22)
            stem(elbow,p,0.23,0.12)
            crown(p,rand(2.7,3.5) if oak else 1.97,2.7 if oak else 3.3,(1 if oak else 2)+i//7)
            crown(p+d*(1.99 if oak else 1.25)+Z*0.64,1.4 if oak else 0.9,1.6,2+i//7,n=6)
        crown(Z*(15 if oak else 19),3.46 if oak else 1.66,2.64,3)
    finish(key,x,3)

for i in range(12):
    p=radial(2.4*i)*(0.35*i)+Z*(1.3-0.11*i)
    crown(p,2.72-0.19*i,3.62-0.29*i,8+i%3,'rock',7)
for i in range(8):
    crown(radial(i*2.4)*rand(3.2,4.4)+Z*0.31,0.54,0.42,11,'rock',6)
finish('granite',17,3)
def leaf(p,v,width,tile):
    side=v.cross(Z).normalized()*width
    mid=p+v*0.49+Z*width*0.68
    surface([[p+side*0.05,p+Z*width*0.07,p-side*0.05,p-Z*width*0.07],
             [mid+side,mid+Z*width*0.31,mid-side,mid-Z*width*0.15],
             [p+v+side*0.04,p+v+Z*width*0.04,p+v-side*0.04,p+v-Z*width*0.04]],tile)
for i in range(16):
    d=radial(i*2.4)
    p=d*rand(0,1.21)-Z*0.15
    leaf(p,d*rand(0.31,1.2)+Z*rand(1.62,3.3),0.16,7 if i%2 else 12)
    if i%3==0:
        q=p+Z*rand(2.44,3.55)+d*0.4
        stem(p,q,0.065,0.04,12,4)
        stem(q,q+Z*0.62,0.15,0.11,0)
finish('reeds',-9,-6)
for i in range(7):
    d=radial(i*2.4)
    p=d*rand(0.3,1.26)+Z*rand(0.51,0.99)
    crown(p,0.92,0.84,1+i%2,n=6)
    for j in range(3):
        q=p+radial(j*2.1)*0.39+Z*rand(0.65,0.94)
        crown(q,0.2,0.32,14,n=4)
finish('heather',0,-6)
for i in range(7):
    d=radial(2.4*i)
    p=-Z*0.11
    for j in range(5):
        t=(j+1)/5
        q=d*t*2.2+Z*(3.9*t-2.8*t*t)
        stem(p,q,0.046,0.036,12,4)
        for sign in [-1,1]:
            leaf(q,d*0.44+d.cross(Z)*sign*(0.73-0.53*t)+Z*0.12,0.14-0.063*t,12+i%2)
        p=q
finish('fern',9,-6)
bpy.ops.export_scene.gltf(filepath=str(root/'assets/AON_Nature.glb'),export_format='GLB',export_image_format='AUTO')
