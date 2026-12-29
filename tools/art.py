"""Original pixel assets for 406. Run from the project root with Pillow."""
from PIL import Image, ImageDraw, ImageFont
import random
rng=random.Random(406)
D='392f40'; W='834740'; M='c17549'; L='f1ab60'; F='fff2ce'
T='275763'; G='6db8a7'; R='d94e39'
steel='435368'; mid='8297a3'; pale='bfd0d2'; white='f8faf0'
def start(w,h,c=None):
 global im,d
 im=Image.new('RGBA',(w,h),'#'+c if c else None); d=ImageDraw.Draw(im)
def b(x,y,w,h,c):
 d.rectangle((x,y,x+w-1,y+h-1),'#'+c)
def box(x,y,w,h,c,e=D):
 b(x,y,w,h,e); b(x+1,y+1,w-2,h-2,c)
def save(n): im.save('art/'+n+'.png')
def poly(points,c):
 d.polygon(points,'#'+c)
def dot(x,y,c): b(x,y,1,1,c)
def label(x,y,s,size,c):
 d.text((x,y),s,font=ImageFont.truetype('msyhbd.ttc',size),fill='#'+c)
def pot(x,y):
 box(x,y,9,6,'ce6850'); b(x+1,y+1,2,3,L); b(x-1,y-1,11,2,W)
 for a,h in [(1,7),(4,10),(-2,6),(7,7),(3,4)]:
  b(x+a,y-h,3,h-1,'326557'); b(x+a,y-h,3,3,'86b351'); dot(x+a,y-h,'cddd72')
def grain(x,y,w,h,c):
 for i in range(w*h//35):
  a=rng.randrange(w-1); z=rng.randrange(h-1)
  b(x+a,y+z,1,min(rng.randrange(2,13),h-z),c)
  if i%3==1: dot(x+a+1,y+z+1,c)
def pipe(x,y,length,vertical=False):
 for i,c in enumerate([steel,white,pale,mid,steel]):
  if vertical: b(x+i,y,1,length,c)
  else: b(x,y+i,length,1,c)
def thin(x,y,length,vertical=False):
 for i,c in enumerate([steel,white,mid]):
  if vertical: b(x+i,y,1,length,c)
  else: b(x,y+i,length,1,c)
def room():
 start(301,384,'302738')
 box(5,3,291,376,W,D)
 box(7,5,287,372,'a45d45',D)
 box(11,9,279,362,'ffe3af',D)
 b(12,10,277,3,'e7a775'); b(12,13,277,2,'f8c98e')
 b(12,39,277,14,'75a798'); b(12,38,277,2,T)
 b(12,51,277,4,W); b(12,51,277,1,M)
 # 26px porcelain tiles. Keep the original noise field independent of room width.
 for y in range(55,348):
  noise=[rng.choice([0,0,0,0,0,1,-1])-2*(rng.randrange(85)==1) for _ in range(232)]
  for x in range(12,289):
   dx,dy=(x-150)%26,(y-54)%26
   v=noise[x%232]
   if dx==0 or dy==0: v-=27
   elif dx==1 or dy==1: v+=6
   elif dx==25 or dy==25: v-=3
   v-=max(0,10-(y-55)*2)+max(0,y-338)
   v-=max(0,abs(x-150)-76)//3
   ray=x+(y-52)//3
   if 55<y<160 and 113<ray<188 and (ray-113)%25>2 and y not in [98,99,100]:
    v+=(160-y)//5
   d.point((x,y),tuple(min(255,c+v) for c in (236,236,232)))
 for x in [6,289]:
  box(x,5,6,371,W); b(x+1,6,2,369,M); b(x+1,6,1,369,L)
 for y in [4,373]:
  box(5,y,291,6,W); b(6,y+1,289,2,M);b(7,y+1,287,1,L)
 # Campus beyond the window
 box(104,13,92,35,W);box(106,15,88,31,'82cde4',F)
 for x,y in [(117,22),(159,21),(173,24)]:
  b(x,y,11,2,white);b(x+4,y-2,5,3,white)
 for x,y in [(113,29),(155,31),(171,27)]:
  b(x,y,19,14,'efa075');b(x-1,y-1,21,2,F)
  for i in range(4):
   for j in range(2): b(x+2+4*i,y+2+6*j,2,4,'717e92')
 for i in range(44):
  x=108+rng.randrange(78);y=rng.randrange(35,42)
  b(x,y,6,45-y,'54866e');b(x+1,y-1,4,3,'96bc62');b(x,y,2,1,'d2dc7d')
 for x in [108,136,162,189]: b(x,15,3,31,W);b(x,15,2,31,F)
 b(107,26,86,2,F);b(107,28,86,1,M)
 box(101,45,98,5,M); b(102,46,96,2,F)
 for side in [0,1]:
  for j in range(32):
   width=8+abs(j-20)//3
   for k in range(width):
    x=102+k if side==0 else 197-k
    dot(x,14+j,[T,'427f86','54999a','8dccb3','54999a'][k*15//width%5] if k<width-1 else T)
   if j in [19,20]:b(101 if side==0 else 189,j+14,10,1,L)
 box(98,11,104,4,W); b(99,12,102,1,L)
 pot(117,39);pot(175,39)
 # Calendar, noticeboard and air conditioner
 box(78,18,17,22,F,W);b(79,19,15,5,R)
 for i in range(15): b(80+i%5*3,26+i//5*4,2,2,W if i%5 else R)
 for x in [81,90]:b(x,16,2,5,D)
 box(205,18,17,21,M,W);b(207,20,8,11,F);b(213,26,7,10,'ffe096')
 b(210,19,2,2,R);b(215,25,2,2,T)
 for y in [23,25,27]: b(208,y,5,1,'bc8260')
 box(253,12,32,12,pale,steel);b(254,13,30,6,white);b(256,20,26,2,steel);dot(280,15,G)
 b(16,348,269,23,'dca270');b(12,347,277,5,W);b(12,348,277,2,L)
 b(12,352,277,18,'eabd88');b(12,355,277,14,'82a692');b(12,354,277,2,T)
 b(12,367,277,6,W);b(12,368,277,2,M)
 # Door on the cutaway front wall, threshold and woven entrance mat
 box(123,328,54,16,T);box(125,330,50,12,'639986','e8cf8f')
 for x in range(127,174,4):b(x,332,2,8,T)
 box(119,345,62,33,W);box(122,347,56,30,'be6441')
 b(123,348,54,2,L);box(126,351,48,23,'a75740',W)
 box(129,354,42,17,'cc7545',M)
 box(165,361,6,6,L);b(162,363,7,2,F)
 poly([(140,362),(150,352),(160,362),(150,372)],'ab3826')
 poly([(141,362),(150,353),(159,362),(150,371)],R)
 label(144,354,'福',12,'ffea86')
 box(186,355,44,12,T)
 for i,letter in enumerate('F3-301'):
  glyph={'F':[31,16,16,30,16,16,16],'3':[30,1,1,14,1,1,30],
         '-':[0,0,0,14,0,0,0],'0':[14,17,17,17,17,17,14],'1':[4,12,4,4,4,4,14]}[letter]
  for y,bits in enumerate(glyph):
   for x in range(5):
    if bits & (16>>x):dot(190+i*6+x,357+y,F)
 dot(188,361,mid);dot(227,361,mid)
 save('room')
if __name__=='__main__': room()

# Quilts use separate low, middle and highlight tones.
quilts=[
 ('276c73','55ada3','abe0b6'),('8c474d','d96959','ffbb85'),
 ('41598b','628dcc','bfdaed'),('8d5669','c18096','ffccd0'),
 ('446950','7eaf62','e4e690'),('ad6042','ed994a','ffe295')]
def mattress(x,y,w,h,n,reverse=False):
 s,c,l=quilts[n]
 box(x,y,w,h,'e2b885',steel)
 box(x+1,y+1,w-2,h-5,'f1d9ab',W)
 b(x+2,y+2,w-4,h-9,F)
 py=y+h-21 if reverse else y+4
 box(x+5,py,w-10,13,'e0b08c','bc866a')
 b(x+6,py+1,w-12,9,F);b(x+8,py+1,w-17,2,'fffdf2')
 b(x+7,py+8,3,1,'ebcea2'); b(x+w-12,py+6,5,2,'ebcea2')
 qy=y+2 if reverse else y+18
 qh=h-24
 box(x+1,qy,w-2,qh,s,s); b(x+2,qy+1,w-6,qh-4,c)
 b(x+3,qy+2,2,qh-6,l);b(x+w-5,qy+2,2,qh-5,s)
 for j in range(qy+5,qy+qh-6,9):
  for i in range(x+7,x+w-6,9):
   if n in [0,3]:
    b(i,j,3,1,l);b(i+1,j-1,1,3,l)
   elif n in [1,4]:
    b(i,j,2,2,l);dot(i+3,j-2,l)
   else:
    b(i-2,j,9,1,l); b(i,j-3,1,9,l)
 fold=qy+qh-8 if reverse else qy
 box(x+1,fold,w-2,8,l,s);b(x+2,fold+1,w-5,2,F)
 b(x+6,fold+4,6,1,c); b(x+w-9,fold+3,4,2,c)
 b(x+1,y+h-4,w-2,3,'ae6d4b')
def upper(n,height):
 # Tubular head and foot boards, side guard and deck
 pipe(0,0,39);pipe(0,2,height+1,True)
 mattress(3,4,34,height-5,n)
 pipe(0,height-2,40);pipe(35,0,height+3,True)
 for a in [4,27,50]: thin(30,a,8)
 thin(30,4,48,True)
 for a in [0,35]:
  box(a,height-3,5,6,pale,steel);b(a+1,height-2,2,2,white)
def ladder(x,y,h):
 for a in range(y+3,y+h-1,7):thin(x+1,a,14)
 for a in (x,x+12):
  pipe(a,y,h,True)
  b(a,y+h-3,5,3,steel);b(a+1,y+h-3,3,1,mid)
  box(a,y,5,5,pale,steel);dot(a+2,y+2,steel)
def bunk(i):
 start(56,120)
 # Same deck on both levels. Height projects only along screen Y.
 mattress(3,39,34,71,i+2,True)
 pipe(0,109,40)
 for a in [0,35]:
  pipe(a,74,46,True)
  box(a,108,5,6,pale,steel)
  b(a+1,109,2,2,white)
  b(a,117,5,3,steel)
 upper(i,76)
 ladder(39,73,47)
 save(['bunk_l','bunk_r'][i])
def desk(y,n):
 box(27,y,38,33,M); box(31,y+1,33,30,L,W)
 grain(40,y+2,22,28,'e4934d')
 b(62,y+1,2,30,'ffcf83')
 box(43,y+30,22,3,M,W)
 for i in range(3):
  box(41+4*i,y+2,5,7+i%2,'fff1c9',W)
  b(42+4*i,y+3,3,3,[R,T,G][(i+n)%3])
 if n%3==0:
  pot(53,y+7)
 elif n%3==1:
  box(56,y+3,5,8,'b64c46');b(57,y+2,3,2,steel);b(57,y+5,1,4,F)
 else:
  box(55,y+4,6,6,G,T);b(56,y+5,4,2,W);b(61,y+6,2,3,T)
 if n%2==0:
  box(41,y+12,11,16,'384964');b(42,y+13,8,13,'71ced4')
  b(44,y+15,2,7,white); b(47,y+15,1,4,G)
  box(52,y+13,7,15,pale,steel)
  for a in range(15,26,3):b(54,y+a,3,1,steel)
  box(60,y+21,3,5,F,steel)
 else:
  box(43,y+13,15,15,'bf7652',W);b(44,y+12,13,14,F)
  b(44,y+19,13,1,'c89d7a')
  for k in [14,16,21,23]: b(46,y+k,9,1,'a8a89a')
  b(59,y+15,2,10,T);b(59,y+16,1,6,G)
def loft(i):
 start(66,108)
 b(2,3,60,100,'67505a')
 for y in [10,42,74]:
  box(4,y,57,32,W);box(16,y+2,39,26,M,W)
  box(22,y+7,25,17,L,W);b(30,y+13,9,2,W)
 for j in range(3): desk(2+32*j,i*3+j)
 pipe(0,1,107,True);pipe(36,70,38,True)
 upper(4+i,74)
 pipe(0,96,40)
 save(['loft_l','loft_r'][i])
def chair():
 start(19,23)
 for x in [1,13]:
  for y in [3,15]:pipe(x,y,8,True)
 box(0,4,18,16,M);box(1,5,15,12,L,W)
 grain(2,6,13,10,'da8849')
 box(3,6,11,10,G,T);b(4,7,9,2,'b7da99')
 for y in [1,15]:thin(12,y,7)
 box(13,0,6,19,M); b(14,1,2,16,L)
 for y in [2,15]:dot(16,y,F)
 save('chair')
def lockers(i):
 start(49,91)
 box(0,0,49,91,W)
 box(1,1,14,88,M,W);grain(2,2,11,84,'a1573b')
 b(3,2,2,85,L);b(12,2,2,85,'854236')
 for j in range(3):
  y=1+29*j
  box(14,y,34,30,'b66038',D)
  box(16,y+1,31,27,'df8a48',W)
  grain(18,y+3,27,23,'ca723c')
  b(17,y+2,28,1,'ffcc79');b(17,y+3,1,23,L)
  for k in [5,8,11]:b(21,y+k,10,1,W);b(21,y+k+1,10,1,L)
  box(34,y+5,10,8,F,W)
  digit=['010110010010111','111001111100111','111001111001111','101101111001001','111100111001111','111100111101111'][i*3+j]
  for k,c in enumerate(digit):
   if c=='1':dot(38+(2-k%3 if i else k%3),y+6+k//3,T)
  box(36,y+16,8,5,mid,W); b(37,y+17,6,1,white)
  b(39,y+20,2,3,D);dot(40,y+20,F)
  for k in [5,21]:b(15,y+k,2,4,'8c4c38')
  b(2,y,12,1,W)
 b(1,88,46,2,W)
 save(['lock_l','lock_r'][i])
if __name__=='__main__':
 for i in [0,1]:
  bunk(i);loft(i);lockers(i)
 chair()

