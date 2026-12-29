"""Exploration sheets for the roommates and seated Lazy."""
from art import start,save,b,D
import huoshan as hs, waic as wc, su, lazy, pc, boss

def walk(name,style,torso,sleeve,pants,shoe):
 wide=style==wc
 shorts=style==hs
 start(120,128)
 for row in range(4):
  for f,step in enumerate([0,0,-1,0,1,0]):
   bob=0
   def p(x,y,w,h,c):
    b(f*20+(20-x-w if row==3 else x),row*32+y+bob,w,h,c)
   for s in (-1,1):
    t=s*step
    x=10+((t*3 if step else -s) if row>=2 else s*(4 if wide else 3))
    y=27-int(t==1)*2
    w=3 if style==boss else 5 if wide else 4
    p(x-w//2-1,21,w+2,y-18,D)
    p(x-w//2,22,w,y-21,pants)
    if shorts:
     p(x-2,24,4,1,'666a75');p(x-2,25,4,max(1,y-24),hs.SKIN)
    shoe(p,x,y)
   bob=int(f==1 or step!=0)+int(shorts)
   torso(p,4,14,row)
   for s in ([0] if row>=2 else [-1,1]):
    x=8+s*(5 if style==boss else 8 if wide else 6)-(step*3 if not s else 0)
    y=16+s*step
    if not s and step:
     p(7,16,5,3,D);p(8-step,17,4,3,sleeve)
    p(x,y,4,8,D);p(x+1,y+1,2,5,sleeve)
    if style==boss:p(x+1,y+5,2,1,boss.FOLD)
    short_sleeves=shorts or wide or style==pc
    p(x+1,y+4 if short_sleeves else y+6,2,3 if short_sleeves else 1,hs.SKIN)
    if shorts:
     p(x-1,y-1,6,9,D);p(x,y,4,4,sleeve);p(x,y+4,4,3,hs.SKIN);p(x,y+6,3,1,hs.EDGE)
   style.head(p,row)
 save(name+'_walk')

def desk():
 start(60,128)
 for row in range(4):
  for f in range(3):
   bob=0
   def p(x,y,w,h,c):
    b(20*f+(20-x-w if row==3 else x),row*32+y+bob,w,h,c)
   for x in ([8,14] if row>=2 else [6,13]):
    p(x-2,21,5,7,lazy.INK);p(x-1,22,3,5,lazy.PANTS);p(x-1,23,1,3,lazy.CREASE)
    lazy.shoe(p,x,26,row>=2)
   p(4,20,13,5,lazy.INK);p(5,21,11,3,lazy.PANTS)
   bob=int(f==1)
   lazy.polo(p,4,13,row)
   if row>=2:
    p(5,15,6,7,lazy.INK);p(6,16,4,5,lazy.NAVY);p(6,16,3,2,lazy.KNIT)
    p(8,18,11,4,lazy.INK);p(8,19,7,2,lazy.NAVY);p(14,19,1,2,lazy.FOLD);p(15,19,3,2,lazy.SKIN)
   else:
    for x in (2,14):
     p(x,15,4,8,lazy.INK);p(x+1,16,2,5,lazy.NAVY);p(x+1,21,2,1,lazy.SKIN)
   lazy.head(p,row,f==2)
 save('lazy_desk')

if __name__=='__main__':
 walk('boss',boss,boss.jacket,boss.SHELL,boss.PANTS,boss.shoe)
 walk('pc',pc,pc.tee,pc.SLEEVE,pc.PANTS,pc.shoe)
 walk('huoshan',hs,hs.tee,hs.GLOSS,hs.GREY,hs.sneaker)
 walk('su',su,su.jacket,su.JACKET,su.PANTS,su.shoe)
 walk('waic',wc,wc.tee,wc.TEE,wc.PANTS,wc.shoe)
 desk()
