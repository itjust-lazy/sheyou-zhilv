"""301格斗. Procedural pixel art for the title and rooftop court."""
import random
from art import start,save,b,poly,dot,box
from PIL import ImageFont
import art
rng=random.Random(301)
r=rng.randrange
ink='191939'
dark='262448'
def line(x,y,X,Y,c,w=1):
 art.d.line((x,y,X,Y),fill='#'+c,width=w)
def sky():
 start(301,384)
 stops=[(0,'283970'),(41,'605391'),(90,'ba6993'),(133,'f68578'),(177,'ffc177'),(214,'ffe6a0'),(383,'202047')]
 for (y,c),(z,e) in zip(stops,stops[1:]):
  for j in range(y,z+1,3):
   t=(j-y)/(z-y)
   a=''.join('%02x'%round(int(c[k:k+2],16)*(1-t)+int(e[k:k+2],16)*t) for k in (0,2,4))
   b(0,j,301,3,a)
 for i in range(105):
  x=r(300);y=r(80)
  dot(x,y,rng.choice(['9986bb','c58fbe','ffc4ab']))
 for x,y in ((50,25),(262,36),(216,13),(125,36),(17,57)):
  b(x-1,y,3,1,'ffd3af');b(x,y-2,1,5,'ffd3af');dot(x,y,'ffffe3')
 for size,c in [(39,'ffb269'),(32,'ffce74'),(27,'fff7b9')]:
  for y in range(-size,size):
   w=int((size**2-y*y)**.5)
   b(150-w,y+178,2*w+1,1,c)
 # Clouds have flat bases with distinct sunlit edges.
 def cloud(x,y,u,colors):
  for i in range(8):
   a=x+r(-u,u);w=r(6,u);h=r(2,6)+int((u-abs(x-a))*.28)
   for k in range(h):
    width=w+min(9,k*3,(h-k)*4)
    b(a-width,y+k-h,2*width,1,colors[0 if k<h*.45 else 1 if k<h-2 else 2])
   b(a-w-6,y+2,2*w+6,1,colors[2])
 for x,y,u in [(4,51,30),(266,63,31),(313,47,18),(101,47,15)]:
  cloud(x,y,u,('87609e','a86da6','ef92a4'))
 for x,y,u in [(-8,138,43),(278,142,28),(232,134,21),(81,147,20),(206,164,15)]:
  cloud(x,y,u,('ed858c','ff9d83','ffce88'))
 for i in range(36):
  b(r(300),r(149,193),r(3,31),1,rng.choice(['ffcb7b','ffdfa1']))
 for x,y in [(96,133),(107,129),(208,145),(215,140),(240,134)]:
  line(x-3,y-2,x,y,'593352');line(x,y,x+3,y-1,'593352')
 # Distant campus, lit windows, rooftop railings, water tower.
 for layer,(base,c,trim,lit) in enumerate([(188,'cb7782','ed9383','ffe194'),(200,'8c5778','af6478','ffa17f')]):
  x=-1
  while x<301:
   top=base-r(0,26);width=r(9,24)
   b(x,top,width,50,c);b(x,top,width,1,trim)
   if r(2):b(x+2,top-4,5,4,c)
   if r(3)==0:b(x+3,top-11,1,13,c)
   for y in range(top+4,208,5):
    for a in range(x+2,x+width-2,4):
     b(a,y,2,2,lit if not r(4) else trim)
   x+=width
 for x in [0,238]:
  h=139 if x==0 else 147
  b(x,h,63,80,'513c64');b(x-1,h-2,65,3,'422e52')
  b(x-1,h-3,65,1,'ff9c72')
  b(x+6,h-11,19,9,'52385c');b(x+35,h-18,2,19,'52385c')
  for dy in [-17,-14]:b(x+30,h+dy,12,1,'52385c')
  for y in range(h+5,213,12):
   b(x,y+7,63,2,'745071')
   for a in range(x+4,x+58,9):
    b(a,y,6,6,'302444');b(a+1,y+1,4,4,rng.choice(['ff9a6e','b45c67','795573']))
    b(a+3,y,1,6,'433053')
 for x in (78,85): b(x,159,2,33,'794760')
 box(74,146,17,16,'a55c68','754263')
 b(74,148,17,1,'ffb772');b(74,157,17,1,'714466');b(75,143,15,3,'794760')
 line(78,162,86,174,'794760');line(86,162,78,174,'794760')
 for mirror in [False,True]:
  def X(x):return 300-x if mirror else x
  for a in [0,1,2]:
   for i in range(86):
    y=82+a*6+int(18*(1-((i-50)/50)**2))
    dot(X(i),y,'342642')
  b(X(24),97,4,121,'292240')
  b(X(24),97,1,110,'924e61')
  for y in (108,118):
   b(X(26)-13,y,27,3,'362445')
   for a in [16,25,34]:b(X(a),y-3,2,4,'362445')
  for i in range(140):
   a=r(75);y=r(174,216)+a//3
   for j,c in enumerate(['d37568','73415d','442e56','282444']):
    b(X(a)-6,y+j*3,11,6,c);b(X(a)-3,y+j*3-3,6,5,c)
 # Court fence and low wall.
 for x in range(-50,350,9):
  line(x,182,x+33,215,'70405b');line(x+33,182,x,215,'70405b')
 for x in range(0,301,50):
  b(x-1,177,3,43,'372544');b(x,178,1,35,'b65f67')
 for y in (180,208):
  b(0,y,301,2,'372544');b(0,y-1,301,1,'ff9a68')
 b(0,211,301,12,'433150');b(0,211,301,2,'eb8961')
 b(0,215,301,2,'71405b')
 # Sunset reflection on concrete with a faded center circle.
 for y in range(223,384):
  i=min(6,(y-223)//14)
  b(0,y,301,1,['cb6763','ac5362','84455d','563656','382749','2c2346','201e3d'][i])
  if i<4:
   w=r(10,45)
   b(150-w,y,2*w,1,['f79364','d36a5e','96525e','633950'][i])
 for i in range(450):
  x=r(301);y=r(223,380)
  b(x,y,r(1,12),1,rng.choice(['f38669','9e475b']) if y<259 else '38274c' if y>279 else '6d405a')
 for x in range(-800,1200,190):
  line(150+(x-150)//6,223,x,384,'462747')
 for y in [230,246,272,310,364]:b(0,y,301,1,'382440')
 for y in [227,261]:b(0,y,301,2,'ffac73' if y==227 else 'c26866')
 for x in [148,149,150,151]:line(x,223,x,265,'ffc27e')
 art.d.ellipse((79,225,221,258),outline='#ffac72',width=2)
 for x in [32,269]:line(x,223,3 if x<150 else 298,262,'ffc27e',3)
 for i in range(75):
  x=r(301);y=r(303,384)
  if x<61 or x>239:b(x,y,r(2,9),1,'503058')
 save('rooftop')

def logo():
 # Angular custom numerals, 格 and 斗 on a 2px construction grid.
 start(301,90)
 pixels=set()
 def rect(x,y,w,h):
  for j in range(y,y+h):
   for i in range(x,x+w):
    pixels.add((i,j))
 def stroke(x,y,X,Y,w):
  n=max(abs(X-x),abs(Y-y))
  for i in range(n+1):
   rect(round(x+(X-x)*i/n),round(y+(Y-y)*i/n),w,w)
 # 301
 rect(0,0,17,6);rect(12,3,6,8);rect(4,10,12,5);rect(12,14,6,9);rect(0,20,17,6)
 rect(21,1,6,24);rect(34,1,6,24);rect(22,0,17,6);rect(22,20,17,6)
 rect(47,0,6,26);stroke(42,4,47,0,4);rect(43,21,14,5)
 # 格
 rect(64,0,4,26);rect(59,5,13,4);stroke(63,8,59,17,3);stroke(67,9,70,13,3)
 stroke(76,0,71,6,3);rect(76,2,12,3)
 stroke(85,4,81,9,3);stroke(81,9,72,13,3)
 stroke(75,5,80,9,3);stroke(80,9,87,12,3)
 rect(74,15,14,3);rect(74,17,4,9);rect(84,17,4,9);rect(74,22,14,3)
 # 斗
 stroke(96,0,102,4,4);stroke(93,7,99,11,4)
 rect(108,0,5,26);rect(92,15,27,4)
 for x,y in [(17,0),(17,25),(21,1),(39,1),(21,24),(39,24)]:
  pixels.discard((x,y))
 for x,w,y in [(4,28,19),(9,42,26),(2,19,30),(263,32,48),(267,34,54),(246,44,61)]:
  b(x,y,w,2,'ffcf6c')
 for rad,dy,c in [(5,6,ink),(4,3,ink),(4,0,ink),(2,0,'712c42'),(0,0,None)]:
  for x,y in sorted(pixels):
   a=25+2*x+(26-y)//3;h=11+2*y+dy
   col=c or (['fffadd','fff2a0','ffd354','ff9b32'][min(3,y//7)] if x<59 else ['ffd099','ff8650','ff533c','ee3540'][min(3,y//7)])
   b(a-rad,h-rad,2+rad*2,2+rad*2,col)
 for x,y in pixels:
  a=25+2*x+(26-y)//3;h=11+2*y
  if (x,y-1) not in pixels:b(a,h,2,1,'fffdea')
  if (x,y+1) not in pixels:b(a,h+1,2,1,'d26832' if x<59 else 'b81a3c')
 save('title301')
if __name__=='__main__':
 sky()
 logo()
