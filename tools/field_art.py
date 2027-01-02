"""Called by nature_mesh.py, in Blender. +Y faces forward, +Z points up."""
from math import cos, sin, tau
from mathutils import Vector as V


def make_models(loft, stem, finish):
    # Separate meshes retain independent ground-space pivots for animation.
    def section(y, z, width, height, x=0, n=10):
        return [V((x+width*cos(i*tau/n), y, z-height*sin(i*tau/n))) for i in range(n)]

    def body(rows, tone, smooth=True, n=10, x=0):
        loft([section(*row, x=x, n=n) for row in rows],tone,smooth)

    def length(pts, radii, tone, n=7):
        stem([V(p) for p in pts],radii,tone,n)

    def oval(x,y,z,w,d,h,tone,n=8):
        body([(y+d*t,z,w*r,h*r) for t,r in [(-.96,.31),(-.53,.88),(.25,1),(.91,.41)]],tone,True,n,x)

    coat,ink,cream,hide,brass,steel,ocher,red=range(16,24)
    for deer, prefix, x in [(False,'horse',-11),(True,'stag',-2)]:
        fur=ocher if deer else coat
        body([(-2.55,3.66,.54,.78),(-1.99,3.78,1.02,1.28),(-1.14,3.73,1.14,1.32),
              (.31,3.66,1.17,1.26),(1.48,3.94,1.07,1.34),(2.17,4.02,.85,1.16),(2.51,4.26,.4,.59)],fur)
        length([(0,1.53,3.8),(0,2.11,4.71),(0,2.49,5.76),(0,2.72,6.37)],
               [.86,1.02,.72,.54] if not deer else [.69,.76,.52,.38],fur,10)
        body([(2.37,6.3,.42,.53),(2.88,6.28,.66,.85),(3.32,6.23,.61,.75),
              (3.85,5.95,.43,.52),(4.32,5.64,.39,.39)],fur)
        oval(0,4.24,5.61,.425,.37,.392,ink if deer else hide)
        for s in [-1,1]:
            length([(.31*s,2.79,6.7),(.52*s,2.74,7.21),(.91*s if deer else .58*s,2.7,7.61)],[.19,.209,.025],fur,6)
            oval(.568*s,3.31,6.42,.117,.137,.114,ink,6)
            oval(.628*s,3.36,6.45,.047,.045,.036,cream,5)
            oval(.286*s,4.47,5.66,.075,.05,.09,ink,5)
            if deer:
                length([(.31*s,2.68,6.78),(.85*s,2.04,7.72),(1.27*s,1.98,8.51),(1.72*s,2.32,9.27)],[.15,.129,.095,.022],cream)
                for j in range(3):
                    length([((.68+j*.31)*s,2.14,7.56+j*.39),((.92+j*.24)*s,2.86,8.44+j*.42)],[.11,.024],cream,5)
                for j in range(4):
                    oval(1.027*s,-1.76+.32*j,4.02+j%2*.16,.076,.096,.088,cream,5)
            else:
                length([(s*.5,3.58,6.24),(s*.52,3.06,6.94)],[.089,.084],hide,5)
                length([(s*.52,3.58,6.24),(s*.94,1.28,4.87),(s*.62,.26,5.37)],[.063,.048,.069],hide,5)
                oval(.572*s,3.59,6.22,.084,.119,.123,brass,6)
                oval(1.09*s,-.24,4.22,.145,1.29,.74,red)
                length([(1.24*s,-.2,4.84),(1.24*s,-.2,3.54)],[.093,.09],hide,5)
        if deer:
            oval(0,-2.54,4.14,.24,.53,.54,cream)
            oval(0,3.35,5.65,.34,.6,.23,cream)
        else:
            length([(0,-2.19,4.23),(0,-2.89,3.8),(0,-3.34,2.1),(0,-3.86,1.05)],[.24,.39,.32,.09],ink)
            length([(0,1.41,5.01),(0,1.83,6.23),(0,2.67,6.91),(0,3.29,6.93)],[.31,.45,.32,.13],ink,8)
            length([(0,3.5,6.86),(0,4.27,5.98)],[.157,.076],cream,5)
            oval(0,-.29,4.93,1.35,1.52,.31,hide)
            oval(0,-1.32,5.15,1.04,.31,.35,hide)
        finish(prefix,x,-18)
        for fore, label in [(True,'fore'),(False,'hind')]:
            y=1.49 if fore else -1.62
            knee=y-.12 if fore else y+.46
            hock=y-.16 if fore else y-.28
            width=.73 if deer else 1
            length([(0,y,3.91),(0,y,3.04),(0,knee,2.22),(0,hock,1.49),(0,y,.39)],
                   [v*width for v in [.46,.47 if fore else .55,.31,.211,.164]],fur)
            length([(0,y,.66),(0,y+.026,.28)],[.19*width,.186*width],cream)
            length([(0,y,.34),(0,y+.076,-.035)],[.195*width,.276*width],ink)
            finish(prefix+label,x+.66,-18)

    oval(0,0,.83,.66,1.06,.7,ocher)
    oval(0,.88,1.43,.46,.59,.48,ocher)
    oval(0,1.32,1.3,.26,.21,.2,cream)
    oval(0,-1,.88,.35,.32,.29,cream)
    for s in [-1,1]:
        oval(.39*s,1.06,1.51,.091,.091,.1,ink)
        oval(.45*s,-.54,.58,.31,.56,.59,ocher)
        oval(.37*s,.73,.21,.16,.47,.25,cream)
        length([(.18*s,.71,1.72),(.29*s,.49,2.31),(.44*s,.31,2.84)],[.16,.19,.047],ocher)
    finish('hare',4,-18)

    # Field piece. Bronze gun, iron muzzle, long oak trail and two spoked wheels.
    for s in [-1,1]:
        length([(.97*s,1,2.34),(.92*s,-1.56,1.86),(.39*s,-5.47,.22)],[.38,.37,.27],hide,5)
        length([(.97*s,1,2.3),(.95*s,-.86,1.99)],[.41,.399],red,5)
    length([(-2.9,0,2),(2.9,0,2)],[.25,.25],steel)
    length([(-.75,-5.47,.19),(.75,-5.47,.19)],[.22,.22],steel)
    finish('carriage',10,-18)
    body([(-2.34,2.66,.19,.19),(-2.09,2.67,.4,.4),(-1.77,2.71,.88,.88),
          (-.42,2.84,.84,.84),(1.16,3,.73,.73),(4.04,3.24,.63,.63),(4.4,3.28,.755,.755)],brass,n=16)
    for y,r in [(-1.65,.96),(-.56,.91),(.62,.83),(3.91,.76),(4.37,.82)]:
        z=2.89+y*.09
        body([(y-.12,z,r,r),(y+.12,z,r,r)],steel,True,16)
    body([(4.48,3.28,.6,.6),(4.54,3.28,.56,.56)],ink,True,16)
    finish('bronze',10,-18)
    for i in range(10):
        a=tau*i/10
        length([(0,0,2),(0,1.84*cos(a),2+1.84*sin(a))],[.141,.104],hide,5)
    for i in range(24):
        a,b=tau*i/24,tau*(i+1)/24
        for r,thickness,tone in [(1.77,.181,hide),(1.94,.101,steel)]:
            length([(0,r*cos(a),2+r*sin(a)),(0,r*cos(b),2+r*sin(b))],[thickness,thickness],tone,6)
    length([(-.37,0,2),(.37,0,2)],[.37,.37],brass,10)
    finish('wheel',12.32,-18)
