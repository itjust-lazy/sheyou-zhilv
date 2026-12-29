"""PC, R3. A side-swept fringe, garnet crew neck and white trainers."""
from art import start, save, b, poly, D

INK, HAIR, STRAND, GLINT = '141621','212332','333746','515869'
SKIN, WARM, SHADOW, CHEEK = 'ffbf87','ffd49b','cc785e','ec9272'
SHIRT, HEM, SLEEVE, LIT = 'a2233e','691b35','c53649','e55b56'
WHITE, SOLE, PANTS = 'fff9e8','c0c9d4','252433'

def portrait():
 start(40,40)
 # Red cotton tee with a narrow ribbed neckline.
 poly([(0,39),(1,35),(5,32),(15,29),(25,29),(35,32),(38,35),(39,39)],D)
 poly([(1,39),(2,35),(6,32),(14,30),(26,30),(34,33),(37,35),(38,39)],SHIRT)
 for flip in [False,True]:
  def shape(pts,c): poly([(39-x if flip else x,y) for x,y in pts],c)
  shape([(2,36),(6,32),(13,31),(9,33),(6,33)],SLEEVE)
  shape([(5,33),(9,32),(7,33)],LIT)
  shape([(5,34),(8,36),(9,39),(7,39)],HEM)
 b(12,30,16,3,HEM);b(14,33,12,1,HEM);b(17,34,6,1,HEM)
 b(14,27,12,5,SHADOW);b(16,31,8,2,SKIN);b(18,33,4,1,WARM)
 # Small white double streak.
 b(10,37,4,1,WHITE); b(12,36,4,1,WHITE); b(15,37,2,1,WHITE)
 b(11,38,1,1,SOLE)
 # Narrow cheeks and chin.
 poly([(8,10),(32,10),(31,22),(28,27),(23,31),(17,31),(11,26),(8,21)],'583037')
 poly([(9,11),(31,11),(30,22),(27,27),(23,30),(17,30),(12,26),(9,21)],SHADOW)
 poly([(10,12),(29,10),(29,22),(26,26),(23,29),(17,29),(12,25),(10,21)],SKIN)
 poly([(11,14),(24,9),(28,12),(27,14),(17,15)],WARM)
 for x in (6,30):
  b(x,17,4,5,D);b(x+1,18,2,4,SHADOW);b(x+1,18,2,2,SKIN)
 # The long lock sweeps left across the brow, the short side tucks behind the ear.
 poly([(8,19),(5,15),(4,10),(6,7),(10,4),(16,2),(20,2),(23,1),(22,3),
       (26,2),(30,4),(33,4),(32,6),(35,10),(34,15),(31,19),(30,18),
       (29,13),(27,10),(24,9),(20,12),(16,13),(11,13),(9,19)],INK)
 poly([(6,13),(6,9),(11,5),(16,3),(23,4),(19,6),(24,5),(21,9),
       (16,11),(11,11),(14,9),(9,11),(8,15)],HAIR)
 poly([(25,5),(28,4),(32,7),(34,11),(32,15),(30,12),(29,9)],HAIR)
 for x,y,w in [(7,10,3),(9,8,4),(12,7,4),(14,6,3),(16,5,4),(11,10,3),
               (14,9,4),(18,8,2),(20,7,2),(27,6,2),(29,7,2),(31,9,1)]:
  b(x,y,w,1,STRAND)
 b(12,7,2,1,GLINT);b(16,5,2,1,GLINT);b(30,8,1,1,GLINT)
 for x in [11,22]:
  b(x,15,6,1,'432837');b(x+1,14,4,1,'58333a')
  b(x,18,6,1,INK);b(x+1,19,5,2,WHITE);b(x+2,18,3,3,INK)
  b(x+2,18,1,1,WARM);b(x+1,21,4,1,'efa376')
 b(12,22,3,1,CHEEK);b(25,22,3,1,CHEEK);b(19,22,2,1,SHADOW)
 b(16,25,7,1,'88373c'); b(23,24,1,1,'88373c'); b(18,26,4,1,'d87362')
 b(13,24,1,1,'a45649')
 save('pc_portrait')

def head(p,row,closed=False):
 side=row>=2
 p(3,4,14,9,INK);p(2,5,16,5,INK);p(5,3,10,12,INK);p(7,14,6,2,D)
 p(4,3,12,3,INK);p(6,2,9,2,INK);p(8,1,5,2,INK);p(14,2,2,1,INK)
 p(3,5,14,4,HAIR);p(5,4,10,2,HAIR);p(7,3,6,1,HAIR)
 for x,y,w in [(3,7,2),(4,6,3),(6,5,3),(8,4,3),(10,3,2),(8,6,2),(14,5,2)]:
  p(x,y,w,1,STRAND)
 p(6,5,2,1,GLINT)
 if row==1:
  p(4,8,12,4,HAIR);p(6,12,8,2,HAIR);p(8,15,4,1,SHADOW)
  return
 if side:
  p(4,8,6,4,HAIR);p(8,10,2,3,SHADOW);p(8,10,2,2,SKIN)
  p(10,8,7,6,SKIN);p(11,14,5,1,SKIN);p(13,7,3,1,WARM)
  p(17,11,1,2,SKIN);p(14,14,2,1,'a44d42')
 else:
  p(5,8,10,5,SKIN);p(10,7,4,1,WARM);p(12,6,1,1,WARM)
  p(6,13,8,1,SKIN);p(7,14,6,1,SKIN)
  p(4,10,1,2,SHADOW);p(15,10,1,2,SHADOW);p(9,14,3,1,'a44d42')
 for x in ([14] if side else [6,12]):
  p(x-1 if x>10 else x,9,3,1,D)
  p(x-1 if closed else x,12 if closed else 11,3 if closed else 2,1 if closed else 2,INK)
  p(x-1,13,2,1,CHEEK)

def tee(p,x,y,row):
 p(x,y,12,10,D);p(x+1,y+1,10,8,HEM)
 p(x+1,y+2,9,6,SHIRT);p(x+2,y+2,6,1,SLEEVE)
 if row==1:return
 a=x+(6 if row>=2 else 3)
 p(a,y+1,5,2,HEM);p(a+1,y+1,3,2,SKIN);p(a+1,y+3,3,1,SLEEVE)
 k=x+(8 if row>=2 else 2)
 p(k,y+6,2,1,WHITE);p(k+1,y+5,2,1,WHITE)

def shoe(p,x,y):
 p(x-3,y-2,6,5,INK);p(x-2,y-1,4,3,SOLE);p(x-2,y,5,1,WHITE);p(x-1,y-1,2,1,WHITE)

def seated():
 start(60,128)
 for row in range(4):
  for f in range(3):
   bob=0
   def p(x,y,w,h,c):b(f*20+(20-x-w if row==3 else x),row*32+y+bob,w,h,c)
   for x in ([8,14] if row>=2 else [6,13]):
    p(x-2,21,5,7,INK);p(x-1,22,3,5,PANTS);shoe(p,x,27)
   p(4,19,12,5,PANTS)
   bob=int(f==1)
   tee(p,4,13,row)
   if row>=2:
    p(5,15,5,7,D);p(6,15,3,4,SLEEVE);p(7,19,12,3,D)
    p(6,19,12,2,SKIN);p(16,18,2,1,WARM)
   else:
    for x in (2,14):
     p(x,15,4,8,D);p(x+1,16,2,3,SLEEVE);p(x+1,19,2,3,SKIN)
   head(p,row,f==2)
 save('pc')
if __name__=='__main__':
 portrait()
 seated()
