"""BOSS, L2. Rounded fringe, fine wire frames and a high-collared track jacket."""
from art import start, save, b, poly, D

INK, HAIR, LOCK, GLOSS = '15141e','24212d','363342','4b4658'
WIRE, SILVER = '504855','aba5ae'
SKIN, WARM, SHADE, BLUSH = 'ffbf87','ffcf97','cb795f','e99170'
WHITE, SHELL, FOLD, ZIP = 'fffcf2','edf3fa','c0cbdc','818da8'
PATCH, RED, PANTS = 'e3373a','ac2934','242330'

def portrait():
 start(40,40)
 # Upright collar, dark inner facing, shoulder seams and a small cloth patch.
 poly([(0,39),(1,34),(5,32),(11,30),(12,25),(27,25),(28,30),(35,32),(38,34),(39,39)],D)
 poly([(1,39),(2,34),(10,31),(14,30),(26,30),(29,31),(37,34),(38,39)],FOLD)
 poly([(2,39),(3,34),(10,32),(15,32),(24,32),(30,32),(36,34),(37,39)],WHITE)
 for flip in (False,True):
  def part(pts,col):poly([(39-x if flip else x,y) for x,y in pts],col)
  part([(3,34),(11,30),(13,32),(8,32)],ZIP)
  part([(5,35),(8,36),(9,39),(7,39)],FOLD)
  part([(12,26),(16,28),(19,32),(19,34),(11,31)],INK)
  part([(12,27),(16,31),(19,32),(19,35),(11,31)],WHITE)
  part([(13,29),(15,31),(14,33)],WIRE)
  part([(12,32),(19,35),(17,36)],FOLD)
 b(19,32,2,8,FOLD);b(19,33,1,7,ZIP);b(19,34,2,2,WIRE);b(19,34,1,1,WHITE)
 b(26,35,6,4,RED);b(26,35,6,3,PATCH);b(27,36,1,1,'ffcf65')
 # Long narrow cheeks taper below the temples.
 poly([(8,11),(31,11),(30,22),(27,27),(23,31),(16,31),(11,26),(9,22)],'553138')
 poly([(9,12),(30,12),(29,22),(26,27),(22,30),(17,30),(12,25),(10,22)],SHADE)
 poly([(10,14),(28,13),(28,22),(25,27),(22,29),(17,29),(12,24)],SKIN)
 for x in (6,30):
  b(x,17,4,6,D);b(x+1,18,2,4,SHADE);b(x+1,18,2,2,SKIN)
 # Heavy straight fringe with small broken ends over the brow.
 poly([(7,20),(4,15),(4,10),(6,7),(5,6),(11,3),(15,2),(14,1),(21,1),
       (25,2),(28,2),(32,5),(35,10),(35,15),(32,20),(30,21),(29,15),
       (10,15),(9,21)],INK)
 poly([(6,15),(5,11),(8,6),(12,4),(18,2),(25,3),(30,5),(34,10),(33,16),
       (30,12),(25,10),(23,13),(18,11),(13,13),(10,11),(7,16)],HAIR)
 for x,y,w in [(7,9,3),(9,7,4),(12,5,4),(16,4,4),(22,5,3),(26,6,3),(29,8,2),
               (31,10,2),(11,9,2),(15,8,2),(19,7,2),(24,9,2)]:
  b(x,y,w,1,LOCK)
 b(10,7,2,1,GLOSS);b(15,5,2,1,GLOSS);b(27,6,1,1,GLOSS)
 for x,h in [(10,14),(13,15),(16,14),(19,15),(22,13),(25,15),(28,14)]:
  b(x,10,2,h-10,HAIR);b(x,h,1,2,INK)
 # Fine rims, a single bridge and highlights on each lens.
 b(6,17,28,1,WIRE);b(7,17,2,1,SILVER);b(31,17,2,1,SILVER)
 for x in (9,21):
  b(x+1,16,8,1,WIRE);b(x,17,10,5,WIRE)
  b(x+1,17,8,5,WARM);b(x+1,22,8,1,'946c62');b(x+2,22,5,1,SILVER)
  b(x+2,18,5,1,D);b(x+3,18,3,3,INK);b(x+3,18,1,1,WHITE)
  b(x+1,17,2,1,WHITE);b(x+8,20,1,2,SILVER);b(x+2,23,4,1,BLUSH)
 b(19,23,2,1,SHADE);b(17,26,6,1,'88403e');b(18,27,4,1,'e18b69')
 save('boss_portrait')

def head(p,row,closed=False):
 side=row>=2
 p(2,4,16,7,INK);p(3,3,14,10,INK);p(5,2,10,12,INK)
 p(7,1,6,2,INK);p(8,0,3,1,INK);p(6,14,8,1,INK);p(8,15,4,1,D)
 p(3,5,14,3,HAIR);p(4,4,12,2,HAIR);p(6,3,8,2,HAIR)
 for x,y,w in [(3,6,2),(5,4,2),(7,3,4),(12,4,2),(15,5,1),(8,6,1),(11,6,1)]:
  p(x,y,w,1,LOCK)
 p(6,4,1,1,GLOSS)
 if row==1:
  p(4,8,12,4,HAIR);p(6,12,8,1,HAIR);p(8,15,4,1,SHADE)
  return
 p(9 if side else 5,8,8 if side else 10,5,SKIN)
 p(10 if side else 6,13,7 if side else 8,1,SKIN)
 p(11 if side else 8,14,5 if side else 4,1,SKIN)
 for x in ([10,13,16] if side else [5,8,10,13]):
  p(x,7,1,2,INK)
 if side:
  p(7,10,2,3,SHADE);p(7,9,6,1,WIRE);p(8,9,3,1,SILVER)
 else:p(3,10,14,1,WIRE)
 for x in ([12] if side else [4,10]):
  p(x,9,6,4,WIRE);p(x+1,10,4,3,WARM);p(x+1,13,4,1,SILVER)
  p(x+1,10,1,1,WHITE);p(x+2,12 if closed else 11,2,1 if closed else 2,INK)
 p(14 if side else 9,14,2,1,'a25349')

def jacket(p,x,y,row):
 # Common torso and badge for sitting, walking and sparring.
 def q(a,h,w,l,c):p(x+a,y+h,w,l,c)
 q(1,0,10,11,D);q(0,2,12,5,D)
 q(2,1,8,9,FOLD);q(1,3,10,3,SHELL);q(2,4,8,5,WHITE)
 q(2,1,8,3,WHITE);q(2,3,8,1,FOLD)
 if row==1:
  q(3,2,6,1,SHELL)
  return
 a=8 if row>=2 else 5
 q(a,2,1,8,ZIP);q(a,3,1,1,WIRE)
 q(a-3,1,1,2,WIRE)
 if row==0:q(a+3,1,1,2,WIRE)
 k=6 if row>=2 else 7
 q(k,5,2,2,PATCH);q(k,6,1,1,RED)
 q(2,8,1,1,ZIP)

def shoe(p,x,y):
 p(x-3,y-2,6,5,INK);p(x-2,y-1,4,3,ZIP)
 p(x-2,y,5,1,SHELL);p(x-1,y-1,2,1,WHITE);p(x-2,y+1,4,1,FOLD)

def seated():
 start(60,128)
 for row in range(4):
  for f in range(3):
   bob=0
   def p(x,y,w,h,c):b(f*20+(20-x-w if row==3 else x),row*32+y+bob,w,h,c)
   for x in ([8,14] if row>=2 else [6,13]):
    p(x-2,21,5,7,INK);p(x-1,22,3,5,PANTS);shoe(p,x,27)
   p(5,20,11,5,PANTS)
   bob=int(f==1)
   jacket(p,4,13,row)
   if row>=2:
    p(5,15,5,7,D);p(6,16,3,5,SHELL);p(6,16,2,3,WHITE)
    p(7,19,12,4,D);p(7,19,8,3,FOLD);p(7,19,8,2,WHITE)
    p(16,20,2,2,SKIN)
   else:
    for x in (2,14):
     p(x,16,4,8,D);p(x+1,16,2,5,SHELL);p(x+1,20,2,1,FOLD);p(x+1,22,2,1,SKIN)
   head(p,row,f==2)
 save('boss')

if __name__=='__main__':
 portrait()
 seated()
