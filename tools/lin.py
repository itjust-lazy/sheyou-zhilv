"""Original seated sprite, 20x32 cells. Rows: front, back, right, left."""
from art import start, b, save, F, D
start(60,128)
hair,glint='23243a','464867'
skin,shade='ffca94','d77b59'
hood,trim='ffba45','b85e31'
for row in range(4):
 for frame in range(3):
  side=row>=2
  bob=0
  def p(x,y,w,h,c):
   b(frame*20+(20-x-w if row==3 else x),row*32+y+bob,w,h,c)
  # Bent knees, cuffs and sneakers.
  for x in ([6,11] if side else [4,11]):
   p(x,21,5,7,D);p(x+1,22,3,4,glint)
   p(x-1,26,7,3,D);p(x,26,5,2,F)
  p(4,20,12,4,D);p(5,21,10,2,glint)
  bob=int(frame==1)
  p(4,13,12,9,D);p(5,14,10,7,trim);p(6,15,8,5,hood)
  if row!=1:
   p(8,14,5,3,F);p(10,16,2,2,'477a89')
  else:
   p(6,15,8,3,trim);p(7,15,6,2,hood)
  if side:
   p(6,15,6,6,D);p(7,15,4,5,hood)
   p(9,17,9,4,D);p(9,17,6,2,hood);p(15,18,2,2,skin)
  else:
   for x in [2,14]:
    p(x,15,4,7,D);p(x+1,16,2,4,hood);p(x+1,20,2,1,skin)
  # Short navy hair, cowlick and round glasses.
  p(3,4,14,10,hair);p(5,3,10,12,hair);p(2,6,16,5,hair)
  p(6,2,7,2,hair);p(5,1,3,2,hair);p(11,1,2,2,hair)
  p(5,4,4,1,glint);p(4,5,2,1,glint);p(10,4,2,1,glint)
  if row==1:
   p(6,14,8,1,shade);p(7,11,6,1,glint)
   continue
  p(8 if side else 5,8,9 if side else 10,5,skin)
  p(7,12,8 if side else 6,3,skin)
  p(8,7,3,2,hair);p(13,7,2,1,hair)
  if side:
   p(7,10,2,3,shade);p(8,10,6,1,hair)
  else:
   p(9,10,2,1,hair)
  for x in ([13] if side else [4,11]):
   p(x,9,5,4,hair);p(x+1,10,3,2,'ffe2af')
   p(x+2,11 if frame==2 else 10,1,1 if frame==2 else 2,hair)
   p(x+1,13,2,1,'f39973')
  p(13 if side else 9,13,2,1,'a95345')
save('lin')
