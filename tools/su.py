"""SU: pompadour, square frames, white crew neck and open espresso jacket."""
from art import start,save,b,poly,D
INK='141520'
HAIR='21202a'
LIGHT='403e4b'
JACKET='56332f'
LAPEL='885047'
LINING='36222a'
WHITE='fffaf0'
IVORY='f5e2be'
SKIN='ffbf87'
SHADE='cf8066'
SILVER='bbcbd2'
PANTS='272635'
def portrait():
 start(40,40)
 # Cream tee and lapels.
 poly([(0,39),(0,33),(6,30),(14,28),(26,28),(34,30),(39,33),(39,39)],LINING)
 poly([(1,39),(1,34),(6,31),(15,28),(25,28),(33,31),(38,34),(38,39)],JACKET)
 poly([(12,30),(27,30),(24,39),(15,39)],WHITE)
 for flip in [False,True]:
  def strip(points,color):poly([(39-x if flip else x,y) for x,y in points],color)
  strip([(8,31),(12,28),(15,39),(9,35),(11,34)],LAPEL)
  strip([(12,29),(13,29),(16,39),(15,39)],LINING)
  strip([(3,38),(6,34),(5,39)],LINING)
 b(14,29,12,3,'e1c8a7');b(16,32,8,1,'e1c8a7')
 b(15,26,10,5,SHADE);b(17,30,6,2,SKIN)
 # Face and ears.
 poly([(6,12),(32,12),(32,23),(28,28),(23,30),(16,30),(10,27),(7,23)],LINING)
 poly([(7,11),(31,11),(31,23),(27,28),(23,29),(16,29),(10,26),(8,22)],SHADE)
 poly([(8,11),(30,11),(30,22),(26,27),(23,28),(16,28),(11,25),(9,21)],SKIN)
 for x in (5,31):
  b(x,17,4,6,LINING);b(x+1,18,2,4,SHADE);b(x+1,18,2,2,SKIN)
 # Raised part and swept-back black hair.
 poly([(6,18),(3,14),(3,9),(5,7),(4,6),(10,3),(14,4),(19,1),(26,0),(25,2),(31,3),(35,8),(36,13),(33,18),(31,19),(29,13),(26,10),(20,9),(15,10),(10,13),(8,19)],INK)
 poly([(4,11),(6,7),(10,5),(15,6),(18,3),(24,1),(22,4),(29,4),(34,9),(34,14),(29,11),(26,8),(20,7),(13,10),(8,14),(6,16)],HAIR)
 for x,y,w in [(6,8,3),(8,6,4),(12,7,2),(16,6,3),(18,4,4),(22,3,2),(24,5,5),(28,6,3),(30,8,2),(32,10,1)]:
  b(x,y,w,1,LIGHT)
 b(9,14,6,1,'76443d');b(22,14,6,1,'76443d');b(26,13,3,1,'76443d')
 # Square black rims, silver lower edges, side arms, highlights.
 b(5,16,29,2,INK);b(6,16,3,1,SILVER);b(31,16,3,1,SILVER)
 for x in [8,20]:
  b(x,16,11,6,INK);b(x+1,17,9,5,'ffcf98')
  b(x+1,22,9,1,LINING);b(x+2,22,6,1,SILVER)
  b(x+1,17,2,1,WHITE);b(x+3,18,5,1,LINING);b(x+4,18,3,3,INK)
  b(x+4,18,1,1,'fff4da');b(x+9,20,1,2,SILVER)
  b(x+3,23,4,1,'ef9873')
 b(18,22,2,1,SHADE);b(16,25,8,1,'8c453c');b(17,25,6,1,WHITE);b(18,26,4,1,'bd5849')
 save('su_portrait')

def head(p,row,closed=False):
 side=row>=2
 p(3,4,14,10,INK);p(5,3,10,13,INK);p(2,4,16,5,INK)
 p(4,2,11,3,INK);p(8,1,6,2,INK);p(11,0,3,1,INK)
 p(3,5,14,4,HAIR);p(5,3,10,3,HAIR);p(8,2,6,2,HAIR)
 for x,y,w in [(4,5,2),(5,4,3),(9,3,2),(11,2,2),(13,4,2),(15,5,1)]:p(x,y,w,1,LIGHT)
 if row==1:
  p(4,8,12,5,HAIR);p(6,13,8,1,HAIR);p(8,15,4,1,SHADE)
  return
 x=9 if side else 4
 p(x,8,8 if side else 12,6,SKIN);p(x+1,7,6 if side else 10,1,SKIN);p(x+3,6,3 if side else 6,1,SKIN)
 p(6,13,10 if side else 8,2,SKIN)
 p(8 if side else 3,9,10 if side else 14,1,INK)
 if side:
  p(7,10,2,3,SHADE);p(8,9,4,1,SILVER)
 for a in ([12] if side else [3,11]):
  p(a,9,6,4,INK);p(a+1,10,4,2,'ffd49c');p(a+1,12,4,1,SILVER)
  p(a+2,11 if closed else 10,2,1 if closed else 2,INK)
  p(a+1,10,1,1,WHITE)
 p(13 if side else 9,14,2,1,'ad5341' if closed else WHITE)

def jacket(p,x,y,row):
 p(x,y,12,10,LINING);p(x+1,y+1,10,8,JACKET)
 if row==1:
  p(x+3,y+2,6,1,LAPEL)
  return
 a=x+(6 if row>=2 else 4)
 p(a,y+2,4,7,WHITE);p(a+1,y+1,2,2,SKIN)
 p(a-2,y+2,2,3,LAPEL);p(a-1,y+5,1,4,LAPEL)
 p(a+4,y+2,1,6,LAPEL);p(a,y+8,4,1,IVORY)

def shoe(p,x,y):
 p(x-3,y-2,6,5,INK);p(x-2,y-1,4,3,IVORY);p(x-2,y,5,1,WHITE)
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
   jacket(p,4,13,row)
   if row>=2:
    p(5,15,5,7,LINING);p(6,15,3,5,LAPEL);p(7,18,11,4,LINING)
    p(7,18,8,3,JACKET);p(15,18,3,2,SKIN)
   else:
    for x in [2,14]:
     p(x,15,4,8,LINING);p(x+1,16,2,5,JACKET);p(x+1,21,2,2,SKIN)
   head(p,row,f==2)
 save('su')
if __name__=='__main__':
 portrait()
 seated()
