"""Huǒshān: shared original pixel motifs for portraits, seats and combat."""
from art import start, save, b, poly, D
HAIR='161720'
INK='10121c'
GLOSS='343541'
MID='252733'
SHIRT='26272f'
SHADE='171921'
VIOLET='ab8cff'
PURPLE='805ee0'
GREY='92949e'
SOLE='d6dae0'
SILVER='c2c8d0'
SKIN='ffbf87'
EDGE='cc8064'

def portrait():
 start(40,40)
 # Round neckline, dark jersey and short violet lettering.
 poly([(0,39),(0,35),(3,32),(12,29),(13,25),(26,25),(27,29),(36,32),(39,35),(39,39)],INK)
 poly([(1,39),(1,35),(5,32),(13,30),(26,30),(35,32),(38,35),(38,39)],SHIRT)
 for x in (4,32):
  b(x,33,4,1,GLOSS);b(x+2,34,2,3,MID)
  b(x+1,36,1,4,SHADE)
 b(12,29,16,3,INK);b(14,31,12,2,INK);b(16,33,8,1,INK)
 b(14,26,12,5,EDGE);b(16,30,8,2,SKIN)
 for j,s in enumerate(['1101111010101011101011','1011001010111010101010','1101101010101010101011','1011001010101010101001','1101111110101011101011']):
  for i,c in enumerate(s):
   if c=='1':b(9+i,34+j+(1 if 6<i<16 else 0),1,1,PURPLE if j%2 else VIOLET)
 # Cheeks, ears, jaw and soft shadow underneath the fringe.
 poly([(6,12),(33,12),(32,22),(29,26),(24,30),(15,30),(10,26),(7,23)],D)
 poly([(7,12),(32,12),(31,22),(28,26),(23,29),(16,29),(11,26),(8,22)],EDGE)
 poly([(8,13),(30,13),(30,22),(27,26),(23,28),(16,28),(12,25),(9,22)],SKIN)
 for x in (5,31):
  b(x,17,4,5,D);b(x+1,17,2,4,EDGE);b(x+1,18,1,2,SKIN)
 b(9,13,21,4,'de926c')
 b(12,21,4,1,'f69c7f');b(25,21,3,1,'f69c7f')
 b(19,21,2,1,EDGE);b(17,24,6,1,'873f40');b(18,25,4,1,'e78768')
 # Full short cut, asymmetric locks with highlights from the window.
 poly([(5,18),(3,13),(4,8),(7,5),(12,2),(18,2),(21,1),(27,2),(33,6),(35,10),(35,15),(31,20),(30,14),(9,14),(8,19)],INK)
 poly([(5,14),(5,9),(9,5),(14,3),(24,2),(31,5),(34,10),(33,15),(29,11),(10,14),(7,16)],HAIR)
 for x,y,w in [(6,9,5),(8,6,5),(11,5,4),(15,4,3),(20,3,5),(23,4,5),(26,5,4),(28,7,4),(30,9,3)]:
  b(x,y,w,1,GLOSS);b(x-1,y+1,w,1,MID)
 for x,y,slant in [(7,16,1),(10,15,3),(13,16,1),(16,15,0),(19,17,-2),(22,15,-4),(25,14,-4),(29,15,-4),(32,16,-3)]:
  poly([(x+slant,7),(x+slant+2,8),(x+2,y-2),(x,y),(x-1,y)],HAIR)
  b(x,y-2,1,2,INK);b(x+slant,8,1,2,MID)
 # Dark brow line, silver bridge, open lower rims and translucent glints.
 b(6,15,3,2,INK);b(30,15,4,2,INK)
 b(18,16,4,1,SILVER)
 for x in (8,21):
  b(x,15,11,2,INK);b(x+1,15,8,1,MID)
  b(x,16,1,4,INK);b(x+10,16,1,4,INK)
  b(x+1,17,9,4,'ffd099')
  b(x+1,20,1,2,SILVER);b(x+9,20,1,2,SILVER)
  b(x+2,21,7,1,SILVER);b(x+2,21,3,1,'f9f8ea')
  b(x+3,17,5,1,'61423a');b(x+4,18,3,2,INK)
  b(x+4,18,1,1,'836757');b(x+1,17,2,1,'fffbe8')
  b(x+9,15,1,1,SILVER)
 b(18,16,4,1,SILVER);b(19,16,2,1,'fff3d5')
 save('huoshan_portrait')

def head(p,row,eyes_closed=False):
 side=row>=2
 p(3,4,14,9,INK);p(2,5,16,6,INK);p(5,2,10,13,INK);p(7,1,6,1,INK)
 p(3,5,14,5,HAIR);p(5,3,10,5,HAIR);p(7,2,6,2,HAIR)
 p(4,5,3,1,MID);p(6,4,3,1,GLOSS);p(10,3,3,1,MID);p(12,4,3,1,GLOSS);p(14,5,2,1,MID)
 if row==1:
  p(4,8,12,5,HAIR);p(6,13,8,1,HAIR);p(8,15,4,1,EDGE)
  return
 p(6,12,9,4,INK);p(7 if side else 4,8,10 if side else 12,6,SKIN)
 p(7,13,8 if side else 6,2,SKIN);p(9,14,2,1,EDGE)
 for x in ([8,10,13,16] if side else [4,7,10,13,15]):
  p(x,7,2,2,HAIR);p(x,8,1,2 if x==10 else 1,INK)
 if side:
  p(7,10,6,1,INK);p(7,11,2,2,EDGE);p(9,10,2,1,SILVER)
 else:p(9,10,2,1,SILVER)
 for x in ([12] if side else [3,11]):
  p(x,9,6,2,INK);p(x+1,10,4,3,'ffdaab')
  p(x+1,12,4,1,SILVER);p(x+1,10,1,1,'fffbea');p(x+5,9,1,1,SILVER)
  p(x+2,11 if eyes_closed else 10,2,1 if eyes_closed else 2,INK)
  p(x+2,13,2,1,'ef9878')

def tee(p,x,y,row):
 for off in (-1,10):
  p(x+off,y,3,6,INK);p(x+off+1,y+1,1,4,GLOSS)
 p(x,y,12,9,INK);p(x+1,y,10,8,SHIRT);p(x+2,y,8,1,GLOSS)
 if row==1:return
 off=2 if row>=2 else 0
 p(x+3+off,y+1,6,2,SHADE);p(x+4+off,y+1,4,1,SKIN)
 for j,line in enumerate(['10110111','11110110','10111101']):
  for i,k in enumerate(line):
   if k=='1' and i+off<9:p(x+2+i+off,y+4+j,1,1,VIOLET if j!=1 else PURPLE)

def sneaker(p,x,y):
 p(x-3,y-1,6,4,D);p(x-2,y,4,2,'767b88')
 p(x-2,y+1,5,1,SOLE);p(x-1,y,2,1,SILVER)

def seated():
 start(60,128)
 for row in range(4):
  for frame in range(3):
   bob=0
   def p(x,y,w,h,c):
    b(frame*20+(20-x-w if row==3 else x),row*32+y+bob,w,h,c)
   side=row>=2
   for x in ([8,14] if side else [6,13]):
    p(x-2,21,5,7,INK);p(x-1,22,3,5,SKIN)
    p(x-2,21,5,3,GREY);p(x-2,23,5,1,'626370');sneaker(p,x,27)
   p(4,20,12,3,'626370');p(6,21,10,2,GREY)
   bob=1+int(frame==1)
   tee(p,4,13,row)
   if side:
    p(4,14,7,7,INK);p(5,15,5,4,GLOSS);p(5,19,5,2,SKIN)
    p(7,19,11,3,D);p(7,19,10,2,SKIN);p(16,18,2,2,SKIN)
   else:
    for x in [1,13]:
     p(x,14,6,9,INK);p(x+1,15,4,3,GLOSS);p(x+1,18,4,4,SKIN);p(x+1,21,4,1,EDGE)
   head(p,row,frame==2)
 save('huoshan')
if __name__=='__main__':
 portrait()
 seated()
