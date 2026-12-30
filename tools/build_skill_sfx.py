"""CC0 Kenney recordings from build_sfx plus original procedural arcade effects."""
import base64
import numpy as np
from build_sfx import clip, rate, here

rng=np.random.default_rng(301)
def tone(a,b,d,decay=3):
    t=np.arange(int(rate*d))/rate
    return np.sin(2*np.pi*(a*t+(b-a)*t*t/(2*d)))*np.exp(-decay*t/d)
def air(d,high):
    t=np.linspace(0,1,int(rate*d))
    a=np.convolve(rng.normal(size=len(t)),np.ones(high)/high,'same')
    return a*np.sin(np.pi*t)**1.5*np.sqrt(high)*.45
def hit(i=0,p=1):
    return clip('impactPunch_heavy',i,p)
def save(name,d,*layers):
    x=np.zeros(int(rate*d))
    for layer in layers:
        a,gain,start=layer if isinstance(layer,tuple) else (layer,1,0)
        k=int(start*rate)
        y=a[:len(x)-k]
        x[k:k+len(y)]+=gain*y
    x=np.tanh(x*1.45)
    x[:20]*=np.linspace(0,1,20)
    x[-min(len(x)//3,800):]*=np.linspace(1,0,min(len(x)//3,800))
    x*=min(.94/max(abs(x)),.22/np.sqrt(np.mean(x*x)))
    data=base64.b64encode((x*32767).astype('<i2')).decode()
    (here.parent/'combat'/('skill_'+name+'.tres')).write_text(f'[gd_resource type="AudioStreamWAV" format=3]\n\n[resource]\nformat = 1\nmix_rate = {rate}\ndata = PackedByteArray("{data}")\n')

save('ready',.17,tone(920,1080,.07),(tone(1450,1520,.12),.8,.05))
save('charge',.45,tone(190,960,.45,-.5),(air(.46,12),.8,0))
save('boot',.15,air(.14,4),(air(.1,24),1,.03))
save('goal',.32,hit(2),tone(175,42,.26),(tone(78,40,.3),.8,.018))
save('packet',.16,clip('cloth',1,2),air(.1,7))
save('crunch',.19,clip('impactWood_light',1,1.6),(clip('footstep_grass',2,2),1,.03),(clip('impactSoft_medium',0,2),1,.09))
save('flex',.44,tone(83,190,.4,1),(hit(1,.75),1,.05),(tone(135,290,.29),.55,.14))
save('power',.21,hit(3,.9),tone(134,48,.2),clip('impactPunch_medium',2,1.32))
save('lid',.16,clip('impactPlank_medium',2,1.75),(clip('impactTin_medium',1,2),.38,.035))
for i in range(3):
    save('bite'+str(i),.19,clip('footstep_grass',i,1.7), (tone(420+80*i,130,.12),.5,.03),(clip('impactSoft_medium',i,1.8),1,.085))
save('heal',.26,tone(510,810,.13),(tone(860,1240,.19),.7,.07))
save('rush',.16,air(.16,9),air(.13,19))
save('racket',.105,clip('impactWood_light',2,1.95),tone(1100,400,.045),air(.06,2))
save('shuttle',.13,clip('impactPunch_medium',3,1.5),tone(220,110,.09))
for i in range(2):
    save('draw'+str(i),.28,clip('drawKnife',i,1.4),(tone(1150+i*260,2200,.18),.18,.03))
    save('slice'+str(i),.115,air(.11,4+i*7),(tone(680+i*200,210,.09),.25,.02))
save('slap',.12,clip('impactPunch_medium',1,1.6),clip('impactPlank_medium',0,2.1))
save('sheathe',.18,air(.11,6),(clip('impactMetal_light',1,1.5),1,.08))
save('bounce',.12,tone(195,83,.12),clip('impactSoft_medium',2,1.4))
save('leap',.22,air(.21,14),(tone(180,590,.2,1),.28,0))
save('dunk',.35,hit(4,.78),tone(215,81,.13),(tone(88,34,.32),1,.022),clip('impactMetal_medium',1,1.2)*.3)
save('pin',.18,hit(1,1.2),clip('impactSoft_medium',1,1))
save('pound',.24,hit(3,.86),tone(145,47,.23))
save('grab',.115,hit(2,1.5),tone(194,125,.1))
save('rise',.46,air(.45,12),(tone(130,780,.43,1),.3,.01))
save('spike',.21,clip('impactPunch_medium',2,1.17),tone(310,97,.13),air(.085,2))
save('wall',.29,clip('impactWood_heavy',2,.84),tone(125,39,.28))
save('finish',.36,tone(720,260,.22),(tone(210,55,.29),1,.066),(hit(4,.67),.75,.05))

