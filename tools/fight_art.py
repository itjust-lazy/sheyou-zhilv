"""Original 4-direction duel sheets. Pivot = (32,44) in each 64px cell."""
from art import start, save, b, F, T, G, D
import huoshan as hs
import su
import lazy
import pc
import boss
import sys
import waic as wc
skin='ffbf87'
def r(x,y,w,h,c):
 b(64*frame+32+(-x-w if row==3 else x),row*64+44+y,w,h,c)
def path(points,width,fill):
 for size,color in [(width+2,D),(width,fill)]:
  for (a,h),(x,y) in zip(points,points[1:]):
   n=max(1,abs(a-x),abs(y-h))
   for i in range(n+1):
    r(round(a+(x-a)*i/n)-size//2,round(h+(y-h)*i/n)-size//2,size,size,color)
def head(x,y):
 def p(a,h,w,l,c): r(x+a-10,y+h-9,w,l,c)
 if is_boss:
  boss.head(p,0 if down and row==1 else row,hurt)
  return
 if is_pc:
  pc.head(p,0 if down and row==1 else row,hurt)
  return
 if wide:
  wc.head(p,0 if down and row==1 else row,hurt)
  return
 if is_su:
  su.head(p,0 if down and row==1 else row,hurt)
  return
 if npc:
  hs.head(p,0 if down and row==1 else row,hurt)
  return
 lazy.head(p,0 if down and row==1 else row,hurt)
def shoe(x,y):
 if is_boss:
  boss.shoe(r,x,y)
  return
 if is_pc:
  pc.shoe(r,x,y)
  return
 if wide:
  wc.shoe(r,x,y)
  return
 if is_su:
  su.shoe(r,x,y)
  return
 if npc:
  hs.sneaker(r,x,y)
  return
 lazy.shoe(r,x,y,side)
def fist(x,y):
 r(x-3,y-3,6,6,D);r(x-2,y-2,4,4,skin);r(x-2,y-2,3,1,F)
def pose():
 global side,hurt,down
 side=row>=2;down=frame==21;hurt=17<=frame<=22
 dx=1 if side else 0
 dy=0 if side else (1 if row==0 else -1)
 if down:
  # Head and legs lie along the direction of knockback.
  for s in (-1,1):
   end=(dx*11+s*4*abs(dy),-6+dy*10+s*3*dx)
   path([(0,-6),end],5 if wide else 4,skin if npc else pants)
   if npc:path([(0,-6),(end[0]//2,(end[1]-6)//2)],4,hs.GREY)
   shoe(dx*12+s*4*abs(dy),-6+dy*10+s*3*dx)
   path([(0,-6),(s*(10 if wide else 8)*abs(dy),-6+s*6*dx)],3,skin if npc or wide or is_pc else shirt)
  r(-6,-10,12,9,D);r(-5,-9,10,7,shirt)
  if npc:hs.tee(r,-6,-10,0)
  if is_su:su.jacket(r,-6,-10,0)
  if wide:wc.tee(r,-6,-10,0)
  if hero:lazy.polo(r,-6,-10,0)
  if is_pc:pc.tee(r,-6,-10,0)
  if is_boss:boss.jacket(r,-6,-10,0)
  head(-10*dx,-7-10*dy)
  return
 bend=[0,1,1,0,2,2,0,1,1,2,1,0,0,1,1,2,3,0,2,3,7,0,8,4][frame]
 lean=[0,0,0,0,-2,-3,4,4,2,-1,-2,-3,-2,0,1,1,-1,-5,-3,-5,-4,0,-3,0][frame]
 hx=dx*lean;hy=-20+bend+round(dy*lean*0.45)
 if is_boss:hy-=1
 if npc:hy+=2
 if frame in (20,22,23): hx+=-3 if frame==20 else 3
 kick=9<=frame<=13
 punch=4<=frame<=8
 guard=14<=frame<=16
 def leg(s):
  x=s*(4 if side or wide else 3)
  y=-2
  if frame in [2,3]:
   step=s*(1 if frame==2 else -1)
   x+=step*2*dx;y-=2 if step==1 else 0
  if kick and s==1:
   dist=[5,8,24,21,9][frame-9]
   x=dx*dist+3*abs(dy);y=-11+dy*dist if not side else [-7,-12,-14,-12,-6][frame-9]
   knee=(x//2+2,-11 if side else (y-9)//2)
  else:knee=(x,-6+bend//3)
  path([(0,-9+bend//2),knee,(x,y)],3 if is_boss else 5 if wide else 4,skin if npc else pants)
  if npc:
   path([(0,-9+bend//2),knee],4,hs.GREY)
   if not (kick and s==1):
    r(x-2,y-5,4,2,hs.GREY)
    r(x-2,y-3,4,1,'666a75')
    r(x-1,y-2,3,1,skin)
  shoe(x,y)
 leg(-1)
 if not (row==0 and kick):leg(1)
 def arm(s):
  sx=hx//2+(s*4 if not side else s*2);sy=hy+7
  x=s*6 if not side else hx+5+s*2;y=sy-2+s
  if wide:
   sx+=s*2 if not side else -1
   x+=s*2 if not side else 2
   y+=2
  if hero and side:
   x+=1
  if npc:
   sx+=s if not side else 0
   x+=s if not side else 1
  if npc and side and frame in (0,1,2,3):
   x=hx+6+s*2
   y=sy-3+s
  if punch and s==1:
   dist=[-2,-4,20,18,9][frame-4]
   x=dist if side else 4;y=sy-2+dy*dist
  elif guard:
   x=hx+7+s if side else s*4;y=hy+3+s+(frame==16)
  elif hurt:
   x=s*8;y=sy-3 if frame<20 else -3
  elif kick and s==-1:x=-8;y=sy+3
  path([(sx,sy),((sx+x)//2,max(sy,y) if abs(y-sy)<6 else (sy+y)//2),(x,y)],4 if wide or npc else 3,skin if npc or wide or is_pc else shirt)
  if is_pc:
   path([(sx,sy),(sx+(x-sx)//3,sy+(y-sy)//3)],3,pc.SLEEVE)
  if wide:
   path([(sx,sy),(sx+(x-sx)//3,sy+(y-sy)//3)],4,wc.TEE)
  if npc:
   path([(sx,sy),(sx+(x-sx)//3,sy+(y-sy)//3)],5,hs.GLOSS)
  if hero:
   r(sx-1,sy-1,3,1,lazy.KNIT)
  if is_boss:
   r(sx-1,sy-1,3,1,boss.WHITE)
   r(sx-1,sy+1,2,1,boss.FOLD)
  fist(x,y)
 if row!=0:arm(-1)
 if row==1:arm(1)
 if is_boss:boss.jacket(r,hx//2-6,hy+4,row)
 else:
  r(hx//2-6,hy+4,12,10,D);r(hx//2-5,hy+5,10,8,trim)
  r(hx//2-4,hy+5,8,6,shirt);r(hx//2-2,hy+5,4,3,F if row!=1 else trim)
 if npc:hs.tee(r,hx//2-6,hy+4,row)
 if is_su:su.jacket(r,hx//2-6,hy+4,row)
 if wide:wc.tee(r,hx//2-6,hy+4,row)
 if hero:lazy.polo(r,hx//2-6,hy+4,row)
 if is_pc:pc.tee(r,hx//2-6,hy+4,row)
 head(hx,hy)
 if row==0:
  arm(-1)
  if kick:leg(1)
 if row!=1:arm(1)
 if frame in (6,7,11,12):
  dist=19 if punch else 24
  for a in (-1,1):
   if side:r(dist-8,-14+5*a,6,1,F)
   else:r(4+a*5,-13+dy*dist,1,5,F)
for name in ('hero','huoshan','su','waic','pc','boss'):
 if len(sys.argv)>1 and name not in sys.argv[1:]:continue
 hero=name=='hero'
 wide=name=='waic'
 npc=name=='huoshan'
 is_su=name=='su'
 is_pc=name=='pc'
 is_boss=name=='boss'
 pants=su.PANTS if is_su else '445477'
 shirt,trim=(hs.SHIRT,hs.SHADE) if npc else (G,T)
 if hero:pants,shirt,trim=lazy.PANTS,lazy.NAVY,lazy.DEEP
 if is_su:shirt,trim=su.JACKET,su.LINING
 if wide:pants,shirt,trim=wc.PANTS,wc.TEE,wc.HEM
 if is_pc:pants,shirt,trim=pc.PANTS,pc.SHIRT,pc.HEM
 if is_boss:pants,shirt,trim=boss.PANTS,boss.SHELL,boss.FOLD
 start(24*64,4*64)
 for row in range(4):
  for frame in range(24):pose()
 save(name+'_combat')
