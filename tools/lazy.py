"""Lazy, room 406. One set of pixel motifs for the walk, desk and duel rigs."""
from art import start, save, b, poly

INK = '141420'
HAIR = '222331'
LOCK = '34374a'
GLINT = '505467'
SKIN = 'ffbf87'
LIGHT = 'ffd89d'
SHADE = 'cf8063'
BLUSH = 'ed926e'
LINE = '512e34'
NAVY = '263e72'
DEEP = '192744'
KNIT = '345385'
FOLD = '466b9f'
EDGE = '7393ba'
BUTTON = '9badc5'
PANTS = '242432'
CREASE = '3c3e51'
SOLE = '47495a'

def portrait():
 start(40,40)
 # The collar tips lie over the ribbed shoulders and the dark placket.
 poly([(0,39),(1,35),(5,33),(13,30),(26,30),(35,33),(38,35),(39,39)],INK)
 poly([(1,39),(2,35),(7,33),(14,31),(26,31),(35,34),(37,35),(38,39)],NAVY)
 b(18,33,4,7,DEEP)
 b(19,35,1,1,'e7dfc8'); b(19,38,1,1,BUTTON)
 b(15,27,10,5,SHADE); b(17,31,6,2,SKIN); b(19,33,2,1,SKIN)
 for flip in (False,True):
  def shape(points,c):
   poly([(39-x if flip else x,y) for x,y in points],c)
  shape([(2,35),(12,31),(12,33),(5,35),(2,38)],KNIT)
  shape([(4,34),(11,32),(6,34)],FOLD)
  shape([(5,39),(7,35),(7,39)],DEEP)
  for x in (9,11,13,15):
   shape([(x,36),(x,39)],KNIT)
  shape([(11,31),(14,28),(19,33),(14,38)],INK)
  shape([(12,31),(14,29),(18,33),(14,36)],FOLD)
  shape([(12,31),(14,30),(14,35)],KNIT)
  shape([(14,29),(18,33),(17,33),(14,30)],EDGE)
 # Tapering jaw and warm light along the brow and bridge of the nose.
 poly([(8,10),(31,10),(31,21),(29,25),(24,30),(21,31),(17,31),(12,27),(8,22)],LINE)
 poly([(9,10),(30,10),(30,21),(28,25),(23,30),(17,30),(12,26),(9,21)],SHADE)
 poly([(10,13),(19,7),(29,13),(29,21),(27,25),(23,28),(21,29),(17,29),(12,25),(10,21)],SKIN)
 poly([(12,14),(19,8),(26,14),(22,13),(16,13)],LIGHT)
 for x in (6,30):
  b(x,17,4,5,LINE); b(x+1,18,2,4,SHADE); b(x+1,18,2,2,SKIN)
 # Low, rounded curtains. The part is slightly off centre, with a fuller right side.
 poly([(8,19),(6,15),(5,11),(6,8),(9,5),(13,3),(16,3),(19,5),
       (22,3),(26,3),(30,5),(33,9),(34,13),(33,16),(31,19),
       (30,19),(29,14),(26,12),(23,9),(20,8),(17,10),(14,12),(10,14),(9,19)],INK)
 poly([(6,12),(8,8),(12,5),(16,4),(18,6),(14,7),(12,10),(9,12),(8,16)],HAIR)
 poly([(20,6),(23,4),(26,4),(30,6),(32,10),(33,13),(31,15),(28,11),(24,8)],HAIR)
 poly([(11,14),(19,9),(22,10),(28,14)],SKIN)
 b(11,13,18,2,SKIN)
 for x,y,w in [(7,11,2),(8,9,2),(10,7,2),(12,6,3),(15,5,2),(12,9,2),(14,8,2),
               (21,6,2),(23,5,3),(26,6,2),(28,7,2),(29,9,2),(31,11,1)]:
  b(x,y,w,1,LOCK)
 b(11,7,2,1,GLINT); b(24,5,1,1,GLINT); b(28,8,1,1,GLINT)
 # Thick straight brows, separate lids, warm iris glints.
 for x in (11,22):
  b(x+1,15,5,1,INK); b(x+1,14,4,1,HAIR)
  b(x+1,16,5,1,SKIN)
  b(x+1,17,5,1,SHADE); b(x,18,7,1,LINE)
  b(x+1,19,5,2,'fff1cf'); b(x+2,18,3,3,INK)
  b(x+3,20,2,1,'673936'); b(x+2,18,1,1,'fff9de')
  b(x+1,21,4,1,'e2a174')
 b(12,22,3,1,BLUSH); b(25,22,3,1,BLUSH)
 b(19,21,1,2,LIGHT); b(19,23,2,1,SHADE)
 b(17,25,6,1,'85423f'); b(18,26,4,1,'df8867')
 b(18,28,3,1,LIGHT)
 save('lazy_portrait')

def head(p,row,closed=False):
 side=row>=2
 # 20 x 16. Tuck the sides in above the ears and shade the part.
 p(3,5,14,8,INK); p(4,4,12,10,INK); p(6,12,8,3,INK); p(8,14,4,2,LINE)
 p(2,6,16,4,INK); p(5,3,10,2,INK); p(6,2,3,1,INK); p(10,2,4,1,INK)
 p(3,6,14,3,HAIR); p(4,5,12,2,HAIR); p(6,4,3,1,HAIR); p(10,3,4,2,HAIR)
 p(9,3,1,3,INK)
 for x,y,w in [(3,7,1),(4,6,2),(6,5,2),(7,4,1),(11,4,3),(14,5,1),(15,6,1)]:
  p(x,y,w,1,LOCK)
 p(6,5,1,1,GLINT); p(12,4,1,1,GLINT)
 if row==1:
  p(4,7,12,4,HAIR); p(5,11,10,2,HAIR); p(7,13,6,1,HAIR)
  p(8,15,4,1,SHADE)
  return
 if side:
  p(3,7,7,4,HAIR); p(5,11,3,2,HAIR)
  p(8,10,2,3,SHADE); p(8,10,2,2,SKIN)
  p(11,8,6,6,SKIN); p(13,7,3,1,LIGHT)
  p(17,11,1,2,SKIN); p(12,14,4,1,SHADE)
  p(11,15,5,1,LINE); p(16,13,1,2,LINE)
 else:
  p(5,8,10,5,SKIN); p(6,7,8,1,SKIN); p(9,6,2,1,LIGHT)
  p(6,13,8,1,SKIN); p(8,14,4,1,LIGHT)
  p(4,10,1,2,SHADE); p(15,10,1,2,SHADE)
  p(9,13,2,1,'a45448')
 for x in ([14] if side else [6,12]):
  p(x-1 if x>10 else x,9,3,1,INK)
  p(x-1 if closed else x,12 if closed else 11,3 if closed else 2,1 if closed else 2,INK)
  p(x-1,13,2,1,BLUSH)

def polo(p,x,y,row):
 def q(a,h,w,l,c): p(x+a,y+h,w,l,c)
 q(0,1,12,8,INK); q(1,0,10,10,INK); q(1,1,10,8,DEEP)
 q(2,2,8,6,NAVY); q(2,7,8,1,KNIT)
 for i in (3,5,7,9): q(i,8,1,1,NAVY)
 if row==1:
  q(2,2,8,2,KNIT); q(3,2,6,1,FOLD)
  return
 a=7 if row>=2 else 5
 q(a,2,2,5,DEEP); q(a,2,2,1,SHADE); q(a,5,1,1,BUTTON)
 for s in (-1,1):
  i=a-2 if s<0 else a+2
  q(i,1,2,4,FOLD); q(i,2,2,1,EDGE)
  q(i+(1 if s<0 else 0),4,1,1,KNIT)

def shoe(p,x,y,side=False):
 # Dark skate shoes with a graphite outsole and a tiny lace highlight.
 w=7 if side else 6
 p(x-3,y-1,w,4,INK); p(x-2,y,w-2,1,'242535')
 p(x-2,y+1,w-2,1,SOLE); p(x if side else x-1,y-1,2,1,'606378')

def legs(p,row,step):
 side=row>=2
 for s in (-1,1):
  t=s*step
  x=10+((t*3 if step else -s) if side else s*3)
  y=27-int(t==1)*2
  p(x-2,21,5,y-19,INK); p(x-1,22,3,y-21,PANTS)
  p(x-1,23,1,y-23,CREASE)
  shoe(p,x,y,side)

def walk():
 start(120,128)
 for row in range(4):
  for frame,step in enumerate([0,0,-1,0,1,0]):
   bob=0
   def p(x,y,w,h,c):
    b(20*frame+(20-x-w if row==3 else x),32*row+y+bob,w,h,c)
   legs(p,row,step)
   bob=int(frame==1 or step!=0)
   polo(p,4,14,row)
   for s in ([0] if row>=2 else [-1,1]):
    x=8+s*6-(step*3 if not s else 0)
    y=16+s*step
    if not s and step:
     p(8,16,4,3,DEEP); p(8-step,17,4,3,NAVY)
    p(x,y,4,8,INK); p(x+1,y+1,2,5,NAVY); p(x+1,y+1,2,2,KNIT)
    p(x+1,y+5,2,1,FOLD); p(x+1,y+6,2,1,SKIN)
   head(p,row)
 save('hero')

def seated():
 start(60,32)
 for frame in range(3):
  bob=0
  def p(x,y,w,h,c): b(20*frame+x,y+bob,w,h,c)
  for x in (8,14):
   p(x-2,21,5,7,INK); p(x-1,22,3,5,PANTS); p(x-1,23,1,3,CREASE)
   shoe(p,x,26,True)
  p(4,20,13,5,INK); p(5,21,11,3,PANTS)
  bob=int(frame==1)
  polo(p,4,13,2)
  p(5,15,6,7,INK); p(6,16,4,5,NAVY); p(6,16,3,2,KNIT)
  p(8,18,11,4,INK); p(8,19,7,2,NAVY); p(14,19,1,2,FOLD); p(15,19,3,2,SKIN)
  head(p,2,frame==2)
 save('lazy_rest')

if __name__=='__main__':
 portrait()
 walk()
 seated()
