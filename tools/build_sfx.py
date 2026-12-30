"""Edit Kenney CC0 Impact Sounds and RPG Audio (original archives beside this file).
https://kenney.nl/assets/impact-sounds
https://kenney.nl/assets/rpg-audio
"""
import io,sys,zipfile,base64
from pathlib import Path
import numpy as np
here=Path(__file__).parent
sys.path.insert(0,str(here/'.audio_lib'))
import soundfile as sf
impact,rpg=[zipfile.ZipFile(here/(s+'.zip')) for s in ['impact-sounds','rpg-audio']]
rate=24000
def clip(name,index,speed):
    pack=impact if name.startswith(('impact','footstep_')) else rpg
    file=name+('_00'+str(index) if pack==impact else str(index+1))
    a,s=sf.read(io.BytesIO(pack.read('Audio/'+file+'.ogg')),always_2d=True)
    a=a.mean(1)
    a/=max(abs(a))
    a=a[max(0,np.where(abs(a)>.045)[0][0]-int(.001*s)):]
    return np.interp(np.arange(0,len(a),speed*s/rate),np.arange(len(a)),a)
if __name__=='__main__':
    for i in range(3):
        for kind,name,pitch,length,layer in [
            ('punch_air','cloth',2.8,.095,None),
            ('kick_air','bookFlip',1.85,.155,('cloth',1.6,.65)),
            ('punch','impactPunch_medium',1.14,.135,('impactWood_light',1.5,.32)),
            ('kick','impactPunch_heavy',.77,.225,('impactSoft_heavy',.71,.7)),
            ('block','impactMetal_light',1.65,.135,('impactPunch_medium',1.4,.48)),
            ('fall','impactSoft_heavy',.94,.24,('impactWood_medium',.82,.46))]:
            x=np.zeros(int(rate*length))
            for src,speed,weight in [(name,pitch,1)]+([layer] if layer else []):
                y=clip(src,i,speed*(.96+.04*i))[:len(x)]
                x[:len(y)]+=weight*y
            if kind.endswith('_air'):
                x=np.convolve(x,np.ones(7)/7,'same')*np.sin(np.linspace(0,np.pi,len(x)))**.65
            x-=x.mean()
            x=np.tanh(x*2.0/max(abs(x)))
            x[-550:]*=np.linspace(1,0,550)
            x[:12]*=np.linspace(0,1,12)
            x*=.65 if kind=='punch_air' else .82 if kind=='kick_air' else 1
            data=base64.b64encode((x*32000).astype('<i2')).decode()
            (here.parent/'combat'/f'{kind}{i}.tres').write_text(f'[gd_resource type="AudioStreamWAV" format=3]\n\n[resource]\nformat = 1\nmix_rate = {rate}\ndata = PackedByteArray("{data}")\n')
