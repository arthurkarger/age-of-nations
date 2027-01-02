"""Blender 4.3: blender -b --factory-startup --python-exit-code 1 -P tools/nature_mesh.py"""
import random
import tempfile
from math import sin, cos, tau
from pathlib import Path

import bpy
import numpy as np
from mathutils import Vector as V

bpy.ops.wm.read_factory_settings(use_empty=True)
root = Path(__file__).resolve().parents[1]
rng = random.Random(283)
rand = rng.uniform
Z = V((0, 0, 1))


def radial(a):
    return V((cos(a), sin(a), 0))


# Author directly in sRGB. Leaves get radial UVs, with a dark skirt and a
# broad, warm sunlit centre. The perimeter guard leaves room for mipmaps.
N = 256
y, x = np.indices((N, N)) / (N - 1)
noise_rng = np.random.default_rng(827)


def noise(n):
    grid = noise_rng.normal(size=(n + 1, n + 1))
    u, v = x * (n - .01), y * (n - .01)
    i, j = u.astype(int), v.astype(int)
    a, b = u - i, v - j
    return ((1-a) * ((1-b)*grid[j,i] + b*grid[j+1,i])
            + a * ((1-b)*grid[j,i+1] + b*grid[j+1,i+1]))


def rgb(h):
    return np.array(list(bytes.fromhex(h)), dtype=float)


def mix(a, b, amount):
    return rgb(a) + np.clip(amount, 0, 1)[:, :, None] * (rgb(b)-rgb(a))


def stroke(tile, u, v, angle, length, width, ink):
    """Two-tone tapered leaf stroke with a midrib."""
    i, j = int(N*u), int(N*v)
    r = int(length*N) + 2
    region = np.s_[max(j-r, 0):j+r+1, max(i-r, 0):i+r+1]
    dx, dy = x[region]-u, y[region]-v
    along = (dx*cos(angle) + dy*sin(angle))/length
    across = (dy*cos(angle) - dx*sin(angle))/width - .23*along**2
    mask = np.maximum(0, np.minimum(1, (1-np.abs(across)-along**2)*6))
    tile[region] += (ink*mask*np.where(across > 0, 1, .56))[:, :, None] * [1, .95, .54]


def foliage(shade, sun, needles=False):
    dist = np.hypot(x-.5, y-.5)
    mixval = .91-dist*1.5 + .19*noise(7) + .092*noise(17)
    tile = mix(shade, sun, mixval)
    base = tile.copy()
    for _ in range(175):
        u, v = rand(.04,.96), rand(.04,.96)
        direction = np.arctan2(v-.5,u-.5) + rand(-.65,.65)
        ink = rand(-33, 31)
        for wing in [-1, 0, 1]:
            a = direction + wing*.82
            stroke(tile, u+.036*cos(a), v+.036*sin(a), a, rand(.041,.067),
                   .008 if needles else rand(.016,.03), ink+rand(-6,7))
    # Multiple brush marks often share a stem. Roll off both ends so the
    # centre of a spray cannot burn white or turn black in distant mip levels.
    return base + 19*np.tanh((tile-base)/22)


def bark():
    warp = 15*x + .42*noise(4) + .095*noise(10)
    furrows = np.abs(np.sin(warp*3.14159))
    return mix('422D24', '98643B', .44*furrows+.15*noise(6)+.21*y +
               .13*np.sin(warp*6.28)-.21*(furrows < .12))


def stone(basal, cap):
    band = 2.6*y + 1.43*x + .23*noise(5) + .11*noise(13)
    edge = np.mod(band, 1)
    tile = mix(basal, cap, .1 + .83*y + .11*noise(6) + .068*noise(20) + .042*noise(54)
               + .075*(edge < .06) - .058*(edge > .96))
    patina = np.clip((.31+.095*noise(5)+.06*noise(24)-y)*5,0,.75)[:,:,None]
    fissures = np.mod(2*x+1.4+.42*y+.115*noise(4)+.045*noise(15),1)
    tile -= (np.clip(1-fissures*49,0,1)*np.clip(.9+noise(5),0,1))[:,:,None]*32
    return tile*(1-patina) + rgb('63683C')*patina


def blade(shade, tip):
    return mix(shade, tip, .86*y+.14*(1-abs(2*x-1))+.15*(abs(x-.5)<.035))


tiles = [
    bark(), foliage('314628','637E3F'), foliage('394E30','6E8449'), foliage('526437','879A5B'),
    foliage('324C33','567A4A'), foliage('415D3A','7A9458'),
    foliage('213E2C','44653D',True), foliage('2D5035','5C804B',True),
    stone('585451','B8B3A5'), stone('5C5E5B','A3A89F'), stone('63584B','C3B697'),
    blade('344924','7B9449'), blade('4C602D','9EA657'), blade('5F4934','B4874C'),
    blade('6C5369','B68AAB'), blade('C68B44','F3DEA3')
]
atlas = np.ones((4*N, 4*N, 4), np.float32)
for i, tile in enumerate(tiles):
    row, col = divmod(i, 4)
    if row < 3:
        atlas[N*row:N*(row+1), N*col:N*(col+1), :3] = np.clip(tile/255,0,1)
    else:
        atlas[768:896,N*col:N*(col+1),:3]=np.clip(tile[::2]/255,0,1)
for i,(a,b) in enumerate([('542E21','B2673A'),('15161C','362C2B'),('BFA178','FFEBC2'),('342322','785036'),
                          ('79522B','E4B25A'),('262F37','657078'),('87502E','CA9050'),('661F24','AC3D31')]):
    tone=mix(a,b,.1+.78*y+.045*noise(16)+.017*noise(54))
    atlas[896:,128*i:128*(i+1),:3]=tone[::2,::2]/255
img = bpy.data.images.new('Vale • bosque', 4*N, 4*N, alpha=False)
img.pixels.foreach_set(atlas.ravel())
with tempfile.TemporaryDirectory() as tmp:
    img.filepath_raw = str(Path(tmp)/'Woodland.png')
    img.file_format = 'PNG'
    img.save()
    img.pack()
mat = bpy.data.materials.new('Woodland')
mat.use_nodes = True
tex = mat.node_tree.nodes.new('ShaderNodeTexImage')
tex.image = img
bs = mat.node_tree.nodes.get('Principled BSDF')
mat.node_tree.links.new(tex.outputs[0], bs.inputs['Base Color'])
bs.inputs['Roughness'].default_value = 1
bs.inputs['Specular IOR Level'].default_value = .15

verts, faces, uv, shading = [], [], [], []
manifest = {}


def face(indices, coords, tile, smooth=False):
    faces.append(indices)
    shading.append(smooth)
    for u,v in coords:
        if tile>=16:
            uv.append(((tile-16+.09+u*.82)/8,(7.09+v*.82)/8))
        elif tile>=12:
            uv.append(((tile%4+.065+u*.87)/4,(6.09+v*.82)/8))
        else:
            uv.append(((tile%4+.065+u*.87)/4,(tile//4+.065+v*.87)/4))


def loft(rings, tile, smooth=False, profile=None):
    """A closed mesh. Parametrize the top and skirt of each leaf cluster together."""
    start = len(verts)
    n = len(rings[0])
    last = len(rings)-1
    for ring in rings:
        assert len(ring) == n
        verts.extend(ring)

    def mapped(i, j, cap=False):
        if profile is None and not cap:
            return (i/n, j/last)
        d = profile[j] if profile else .36
        return (.5+d*cos(tau*i/n), (.5 if profile else .61)+d*sin(tau*i/n))

    for j in range(last):
        for i in range(n):
            a, b = start+j*n+i, start+j*n+(i+1)%n
            face((a,b,b+n,a+n), [mapped(i,j),mapped(i+1,j),mapped(i+1,j+1),mapped(i,j+1)],
                 tile, smooth)
    for j in [0,last]:
        indices = list(range(n)) if j else list(reversed(range(n)))
        if tile in (8,9,10) and j == last:
            coords = [(.5+.42*cos(tau*i/n), .84+.14*sin(tau*i/n)) for i in indices]
        else:
            coords = [mapped(i,j,True) for i in indices]
        face([start+j*n+i for i in indices], coords, tile, smooth)


def stem(points, widths, tile=0, n=6):
    axis = (points[-1]-points[0]).normalized()
    u = axis.orthogonal().normalized()
    v = axis.cross(u)
    circle = [u*cos(i*tau/n)+v*sin(i*tau/n) for i in range(n)]
    loft([[p+dir*r for dir in circle] for p,r in zip(points,widths)], tile, True)


def trunk(height, width):
    bend = radial(rand(0,tau))*width*.64
    stem([-Z*.74, Z*.32, Z*2+bend*.37, Z*height*.44+bend, Z*height*.72-bend*.48, Z*height],
         [width*1.55,width*1.17,width*.87,width*.77,width*.49,width*.14], n=9)
    for i in range(5):
        d = radial(tau*i/5+.4)
        stem([Z*rand(1.35,2.4), d*width*1.5+Z*.38, d*width*rand(2.4,3.8)-Z*.24],
             [width*.53,width*.47,.12],n=5)
    return bend


def tuft(p, r, h, tile, n=8):
    angle = rand(0,tau)
    lean = radial(angle)*rand(.03,.22)
    edge = [rand(.84,1.15) for _ in range(n)]
    rings = []
    for j,(radius, up) in enumerate([(.36,-.91),(.93,-.39),(.96,.34),(.59,.76),(.19,.97)]):
        band = []
        for i in range(n):
            a = angle+tau*i/n+.13*j
            band.append(p+(radial(a)*radius*edge[i]*rand(.92,1.07)+lean*up)*r
                        + Z*(up+rand(-.145,.145))*h)
        rings.append(band)
    loft(rings,tile,True,[.49,.46,.339,.215,.069])


def leaf(p, d, w, tile, bow=.28):
    # Folded, two-sided blade with a raised ridge.
    side = Z.cross(d).normalized()*w
    mid = p+d*.49+Z*(d.length*bow)
    start = len(verts)
    verts.extend([p,mid-side,mid+Z*w*.39,mid+side,p+d])
    for a,b in [(1,2),(2,3)]:
        coords = [(.5,0),((a-1)*.5,.5),(.5,1),((b-1)*.5,.5)]
        ids = [start,start+a,start+4,start+b]
        face(ids,coords,tile)
    face([start,start+3,start+4,start+1],[(.5,0),(1,.5),(.5,1),(0,.5)],tile)


def broadleaf(key):
    slim, wide = key=='poplar', key=='elm'
    width, height = (.52,16) if slim else (.72,10.9) if wide else (.79,12.6)
    bend = trunk(height,width)
    tiers = ([(5,1.45,7.8,1.59,3.4),(4,1.1,11.9,1.56,3.1),(3,.66,15.1,1.46,2.8)]
             if slim else [(6,3.53,7.95,2.36,1.75),(4,2.65,10.12,2.76,1.82)]
             if wide else [(5,3.2,7.8,2.34,2.18),(4,2.56,10.6,2.58,2.39),(3,1.65,12.6,2.31,2.07)])
    colors = [2,2,3,3] if slim else [4,5,5] if wide else [1,2,2,2]
    for level,(count,radius,y0,r,h) in enumerate(tiers):
        for j in range(count):
            a = j*tau/count+level*2.39+rand(-.25,.25)
            d = radial(a)
            p = d*radius*rand(.87,1.13)+Z*(y0+rand(-.75,.71))
            base = Z*(p.z-rand(3.4,4.6)) + (bend*.74 if level==0 else -bend*.2)
            elbow = base.lerp(p,.49) - Z*.34 + d*.32
            stem([base,elbow,p],[.32 if not slim else .22,.21,.09],n=4)
            tile = colors[level]
            tuft(p,r*rand(.91,1.06),h*rand(.93,1.12),tile)
            side = radial(a+rand(-.77,.77))
            q = p + side*(r*.79) + Z*rand(-.76,.48)
            if j%2 == 0:
                tuft(q,r*.48,h*.61,tile,6)
            else:
                q = p + side*(r*.47)
            # Individual sprays interrupt the outline at close range.
            for k in range(3):
                angle = a+k*2.1+rand(-.35,.35)
                start = p+radial(angle)*(.74*r)+Z*rand(-.51,.56)
                for sign in [-1,1]:
                    leaf(start,radial(angle+sign*.46)*rand(.78,1.26)+Z*rand(-.41,.32),
                         .29,11 if level<2 else 12,.125)
    tuft(Z*height-bend*.45,1.58 if slim else 2.85,3.08 if slim else 2.19,colors[-1],12)


def pine():
    trunk(16,.61)
    for level in range(6):
        z = 6.05 + level*2.04
        length = 4.12 - level*.48
        tile = 6 if level < 3 else 7
        tuft(Z*(z+.85), length*.69,2.55,tile,6)
        count = 7 if level < 3 else 5
        for i in range(count):
            a = i*tau/count + level*2.37 + rand(-.14,.14)
            d = radial(a)
            side = Z.cross(d)
            origin = Z*(z+rand(-.42,.47))
            r = length*rand(.84,1.14)
            rings = []
            # Descending limbs curve back up to form tips of new growth.
            for t,w,h in [(.06,.19,2.11),(.53,.38,.39),(.82,.26,-.17),(1.14,.012,-.56)]:
                center = origin+d*t*r+Z*h
                rings.append([center + (side*cos(j*tau/5)+Z*.65*sin(j*tau/5))*r*w for j in range(5)])
            loft(rings,tile,True)
            for sign in [-1,1]:
                leaf(origin+d*r*.62+side*sign*.16*r+Z*.36,
                     d*r*.39+side*sign*r*.29-Z*.98,r*.13,6+level//3,.05)
    tuft(Z*17.56,.71,2.41,7,7)


def crag(p, r, h, tile, n=7):
    turn = rand(0,tau)
    outline = [radial(turn+i*tau/n)*rand(.83,1.14) for i in range(n)]
    slopes = [rand(-.11,.06) for _ in outline]
    rings = []
    for radius, rise in [(.86,-.19),(1,.27),(.87,.64),(.54,.94)]:
        ring = []
        for i,d in enumerate(outline):
            height = (rise + slopes[i]*max(0,rise) + rand(-.031,.026))*h
            ring.append(p + d*radius*r + Z*height + radial(turn)*r*rise*.42)
        rings.append(ring)
    loft(rings,tile)


def stonefield(slate):
    crag(V((-.87,.47,-.31)),3.32,5.82 if slate else 6.21,9 if slate else 8)
    crag(V((2.25,.22,-.28)),2.26,4.5 if slate else 3.94,8 if slate else 9)
    crag(V((-.32,-2.62,-.26)),1.89,2.68,8 if slate else 10)
    crag(V((-2.75,-1.73,-.24)),1.64,2.71 if slate else 3.82,9)
    for i in range(9):
        d = radial(tau*i/9)
        r = rand(.41,1.08)
        crag(d*rand(3.67,4.39)-Z*.07,r,r*rand(.81,1.64),rng.choice([8,9,10]),5)
        if i%2:
            for j in range(4):
                leaf(d*4.05-Z*.1,radial(i+j*1.83)*.73+Z*rand(.64,1.24),.19,11,.1)


def understory(key):
    if key=='fern':
        for i in range(7):
            d = radial(i*2.4)
            length = rand(1.62,2.41)
            points = [d*length*t+Z*(4.55*t-3.78*t*t-.14) for t in [0,.25,.5,.75,1]]
            stem(points,[.065,.05,.044,.035,.02],11,4)
            for j in range(1,6):
                t = j*.18
                p = d*length*t+Z*(4.55*t-3.78*t*t-.15)
                for sign in [-1,1]:
                    leaf(p,d*.45+Z.cross(d)*sign*(.75-.53*t)+Z*(.37-.61*t),.14-.062*t,11+i%2,.16)
    elif key=='heather':
        for i in range(5):
            d=radial(i*2.4)
            p = d*rand(.61,1.32) + Z*rand(.44,.74)
            tuft(p,1.05,.84,4,7)
            for j in range(2):
                q = p+radial(j*2.8+i)*.43
                end = q + d*.23+Z*rand(.91,1.52)
                stem([q,end],[.055,.031],11,4)
                stem([end-Z*.49,end-Z*.24,end+Z*.06],[.13,.16,.033],14,5)
    else:
        shore = key=='reeds'
        for i in range(18 if shore else 12):
            d = radial(i*2.4)
            p = d*rand(.07,1.21)-Z*.16
            leaf(p,d*rand(.39,1.14)+Z*rand(1.67,3.42) if shore else d*rand(.25,.87)+Z*rand(.54,1.25),
                 .14 if shore else .105,11+i%2,.14)
            if shore and i%4==0:
                q = p+Z*rand(2.51,3.36)+d*.44
                stem([p,q],[.064,.043],11,4)
                stem([q,q+Z*.6],[.137,.105],13,5)
            elif key=='bloom' and i%3==0:
                q=p+d*.37+Z*rand(.97,1.61)
                stem([p,q],[.043,.029],11,4)
                for j in range(5):
                    leaf(q,radial(j*tau/5)*.24+Z*.08,.117,15,.07)


def finish(key,x,y):
    mesh = bpy.data.meshes.new(key)
    mesh.from_pydata(verts,[],faces)
    assert not mesh.validate()
    for poly,smooth in zip(mesh.polygons,shading):
        poly.use_smooth = smooth
    layer = mesh.uv_layers.new()
    for loop,pair in zip(layer.data,uv,strict=True):
        loop.uv = pair
    mesh.materials.append(mat)
    obj = bpy.data.objects.new(key,mesh)
    obj.location = (x,y,0)
    bpy.context.collection.objects.link(obj)
    mesh.calc_loop_triangles()
    low,high = np.min(verts,axis=0),np.max(verts,axis=0)
    c = (low+high)/2
    extent = high-low
    manifest[key] = [extent[0],extent[2],extent[1],c[0],c[2],-c[1]]
    print(key, len(mesh.loop_triangles), 'triangles, dimensions', np.round(manifest[key],2))
    assert len(mesh.loop_triangles)<=2400
    verts.clear()
    faces.clear()
    uv.clear()
    shading.clear()


for key, x_pos in [('oak',-17),('elm',-3),('poplar',9),('pine',18)]:
    pine() if key=='pine' else broadleaf(key)
    finish(key,x_pos,4)
for key,x_pos in [('granite',-17),('slate',17)]:
    stonefield(key=='slate')
    finish(key,x_pos,-6)
for key,x_pos in [('reeds',-9),('fern',-4),('heather',1),('bloom',6),('meadow',10)]:
    understory(key)
    finish(key,x_pos,-7)
import sys
sys.dont_write_bytecode = True
sys.path.insert(0,str(root/'tools'))
from field_art import make_models
make_models(loft,stem,finish)
bpy.ops.export_scene.gltf(filepath=str(root/'assets/AON_Nature.glb'),export_format='GLB',export_image_format='AUTO')
# Ground pivots in Roblox axes, independent of the importer scale.
with (root/'src/shared/Woodland.luau').open('w') as f:
    f.write('-- Generated by tools/nature_mesh.py. Size XYZ, then centre relative to the root.\nreturn {\n')
    for key,dims in manifest.items():
        f.write('    '+key+' = { '+', '.join(f'{v:.4f}' for v in dims)+' },\n')
    f.write('}\n')
