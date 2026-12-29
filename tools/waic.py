"""歪C • 406. Shared pixel motifs for the seated and standing rigs."""
from art import start, save, b, poly, D

INK, HAIR, LOCK, GLINT = '191824', '272735', '393a4a', '535366'
SKIN, WARM, SHADE, BLUSH = 'ffbf87', 'ffd39a', 'cc785c', 'ed8f67'
TEE, HEM, LIGHT = 'f2e1bf', 'c3a384', 'fff2d4'
PANTS, RED, WHITE = '98483b', 'e34137', 'fff9ee'

def portrait():
 start(40,40)
 # Dropped shoulders, folded sleeve seams and concentric crew collar.
 poly([(0,39),(0,33),(6,30),(14,28),(26,28),(34,30),(39,33),(39,39)],D)
 poly([(1,39),(1,34),(6,31),(15,29),(25,29),(34,31),(38,34),(38,39)],HEM)
 poly([(1,38),(1,34),(6,31),(13,30),(28,30),(33,31),(37,34),(37,38),(30,36),(30,39),(8,39),(8,36)],TEE)
 for flip in (False,True):
  def strip(points,color):
   poly([(39-x if flip else x,y) for x,y in points],color)
  strip([(2,34),(7,31),(11,31),(10,32),(6,32)],LIGHT)
  strip([(5,33),(8,34),(10,39),(9,39)],HEM)
  strip([(11,32),(15,35),(19,36),(19,37),(15,36)],LIGHT)
 b(12,30,16,4,HEM); b(15,34,10,1,HEM)
 b(13,30,14,3,LIGHT); b(15,33,10,1,LIGHT)
 b(14,28,12,4,SHADE); b(16,31,8,2,SKIN)
 # Full cheeks and soft jawline.
 poly([(5,12),(34,12),(34,23),(32,27),(26,31),(22,32),(16,32),(10,29),(6,25)],D)
 poly([(6,11),(33,11),(33,23),(31,27),(25,30),(22,31),(16,31),(10,28),(7,24)],SHADE)
 poly([(7,11),(31,10),(32,22),(30,26),(25,29),(21,30),(16,30),(10,27),(7,22)],SKIN)
 for x in (4,32):
  b(x,16,4,7,D); b(x,17,4,5,SHADE); b(x,17,3,2,SKIN)
  b(x+1,19,2,2,'ad594b')
 poly([(9,12),(27,10),(30,14),(28,15),(14,14),(9,16)],WARM)
 # Swept fringe with a broken silhouette at the crown.
 poly([(5,19),(2,13),(2,10),(4,7),(2,7),(9,3),(15,2),(14,1),(21,1),(24,2),(28,1),(27,3),(32,4),(37,9),(35,9),(37,13),(34,18),(32,19),(31,14),(27,10),(23,9),(17,11),(10,12),(8,16),(8,19)],INK)
 poly([(4,14),(3,10),(7,6),(6,6),(11,4),(19,2),(23,3),(28,4),(32,6),(35,10),(33,10),(35,13),(33,15),(29,10),(24,8),(18,9),(11,11),(6,15),(7,12)],HAIR)
 for x,y,w in [(5,10,3),(7,8,4),(9,7,5),(12,6,4),(16,5,3),(19,4,4),(12,9,4),(16,8,3),(19,7,3),(25,5,3),(27,6,3),(29,7,2),(31,9,2),(33,11,1)]:
  b(x,y,w,1,LOCK)
 b(10,7,3,1,GLINT); b(15,6,2,1,GLINT); b(28,6,2,1,GLINT)
 for x in (10,22):
  # Bold brows sit apart from the eyelids.
  b(x,15,7,1,D); b(x+1,14,5,2,HAIR)
  b(x+1,18,6,3,WARM); b(x+1,18,6,1,D)
  b(x+1,19,5,2,LIGHT); b(x+2,18,3,3,INK); b(x+2,18,1,1,WHITE)
  b(x+2,21,3,1,SHADE)
 b(9,22,5,2,BLUSH); b(25,22,5,2,BLUSH)
 b(18,22,3,1,WARM); b(19,23,2,1,SHADE)
 b(15,25,1,1,'773d3b'); b(16,26,7,1,'873f39'); b(23,25,1,1,'773d3b')
 b(18,27,4,1,BLUSH)
 save('waic_portrait')

def head(p,row,closed=False):
 side=row>=2
 p(1,5,18,7,INK); p(2,4,16,10,INK); p(4,3,12,12,INK); p(6,14,8,2,D)
 p(2,3,15,2,INK); p(5,2,10,2,INK); p(8,1,5,1,INK); p(14,1,2,3,INK)
 p(2,5,16,4,HAIR); p(4,4,12,2,HAIR); p(7,3,9,2,HAIR)
 for x,y,w in [(2,7,2),(4,5,3),(7,4,3),(10,3,2),(8,6,2),(13,4,2),(15,5,2)]:
  p(x,y,w,1,LOCK)
 p(5,5,2,1,GLINT)
 if row==1:
  p(3,8,14,4,HAIR); p(5,12,10,2,HAIR); p(7,15,6,1,SHADE)
  return
 if side:
  p(3,8,7,4,HAIR); p(6,10,3,3,SHADE); p(6,10,2,2,SKIN)
  p(10,8,8,6,SKIN); p(12,7,5,1,WARM); p(17,11,2,2,SKIN)
  p(8,13,8,2,SKIN); p(14,14,2,1,SHADE)
 else:
  p(3,8,14,5,SKIN); p(6,7,9,1,WARM); p(4,13,12,1,SKIN); p(6,14,8,1,SKIN)
  p(2,10,1,3,SHADE); p(17,10,1,3,SHADE); p(9,14,2,1,'a04a40')
 for x in ([15] if side else [6,13]):
  p(x-2,9,4,1,INK); p(x-1,8,2,1,HAIR)
  p(x-1,12 if closed else 11,3 if closed else 2,1 if closed else 2,INK)
  p(x-2,13,3,1,BLUSH)

def tee(p,x,y,row):
 # Shoulders span 16px. The lower hem rounds back in by one pixel.
 x-=2
 p(x+2,y,12,10,D); p(x,y+2,16,7,D); p(x+1,y+1,14,9,D)
 p(x+1,y+2,14,6,HEM); p(x+2,y+1,12,8,HEM)
 p(x+2,y+2,11,5,TEE); p(x+3,y+7,10,1,TEE)
 p(x+2,y+2,4,1,LIGHT); p(x+4,y+4,7,2,LIGHT)
 if row!=1:
  a=x+(9 if row>=2 else 5)
  p(a,y+1,6,2,SKIN); p(a+1,y+3,4,1,HEM); p(a+1,y+4,4,1,LIGHT)

def shoe(p,x,y):
 p(x-3,y-2,7,5,D); p(x-2,y-1,5,2,RED)
 p(x-2,y+1,5,1,WHITE); p(x,y,2,1,WHITE); p(x+2,y-1,1,1,WHITE)

def seated():
 start(60,128)
 for row in range(4):
  for f in range(3):
   bob=0
   def p(x,y,w,h,c):
    b(f*20+(20-x-w if row==3 else x),row*32+y+bob,w,h,c)
   for x in ([8,15] if row>=2 else [5,14]):
    p(x-3,21,7,7,D); p(x-2,22,5,5,PANTS); shoe(p,x,27)
   p(3,20,15,4,PANTS)
   bob=int(f==1)
   tee(p,4,13,row)
   if row>=2:
    p(5,15,6,7,D); p(6,15,4,4,TEE); p(6,16,3,1,LIGHT)
    p(6,18,13,4,D); p(7,19,11,2,SKIN); p(15,19,3,1,WARM)
   else:
    for x in (0,15):
     p(x,16,5,8,D); p(x+1,16,3,4,TEE); p(x+1,19,3,1,HEM)
     p(x+1,20,3,3,SKIN)
   head(p,row,f==2)
 save('waic')

if __name__=='__main__':
 portrait()
 seated()
