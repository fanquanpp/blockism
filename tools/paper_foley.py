"""Render tactile effects, tuned puzzle keys and phase-continuous city beds."""
from pathlib import Path
import subprocess
import numpy as np
from scipy.signal import butter, sosfilt, resample_poly
from scipy.io.wavfile import write, read

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT/'assets/audio'
R = 24000
rng = np.random.default_rng(4351)
rate, raw = read(ROOT/'art_source/sound_masters/score99/foley.wav')
assert rate==2*R
paper = resample_poly(raw.astype(float).mean(axis=1),1,2)
paper = sosfilt(butter(2,[120,8300],fs=R,btype='bandpass',output='sos'),paper)

def norm(x):
    return x/max(abs(x).max(),1.e-9)

def cut(start, duration):
    n = int(duration*R)
    t = np.arange(n)/R
    return norm(paper[int(start*R):int(start*R)+n])*np.minimum(1,t*700)*np.clip((duration-t)*22,0,1)

def noise(n,lo,hi):
    return norm(sosfilt(butter(2,[lo,hi],fs=R,btype='bandpass',output='sos'),rng.normal(size=n)))

def bell(freq, duration, softness=0.006):
    t = np.arange(int(R*duration))/R
    w = 2*np.pi*freq*t
    return (np.sin(w)+0.24*np.sin(2.006*w)*np.exp(-5*t)+0.11*np.sin(3.96*w)*np.exp(-11*t))*(
        1-np.exp(-t/softness))*np.exp(-5.8*t/duration)

def add(x,y,at,gain):
    i = int(at*R)
    end = min(len(x),i+len(y))
    x[i:end] += y[:end-i]*gain

def save(folder,key,x,amp=0.58):
    x[:20] *= np.linspace(0,1,20)
    x[-160:] *= np.linspace(1,0,160)
    write(OUT/folder/(key+'.wav'),R,np.int16(norm(x)*32767*amp))

# Measured transients of separate folds, flicks, taps and page turns.
# start, duration, grain, pitched response, resonance
cues = {
 'ui_hover':(.608,.085,.17,[784],.22),'ui_slider':(.826,.08,.24,[659],.21),
 'ui_click':(2.261,.15,.38,[523],.24),'ui_back':(6.654,.19,.5,[494,330],.33),
 'ui_error':(8.721,.26,.48,[196,147],.37),'ui_page':(.74,.43,.21,[],0),
 'ui_open':(2.67,.38,.25,[392,587],.4),'ui_close':(6.11,.33,.34,[587,392],.42),
 'ui_toggle_on':(1.0,.18,.23,[523,784],.46),'ui_toggle_off':(.603,.18,.23,[523,349],.4),
 'pause':(10.29,.46,.27,[440,330],.34),'resume':(11.117,.42,.26,[330,440],.4),
 'paper':(2.61,.54,.13,[],0),'key_press':(8.72,.22,.34,[523],.37),
 'jump':(.957,.26,.28,[330],.38),'jump2':(2.715,.38,.22,[494,659],.46),
 'bounce':(8.723,.32,.3,[196,392],.4),'land':(2.86,.2,.28,[120],.13),
 'climb':(6.16,.13,.12,[],0),'ski':(10.84,.4,.36,[],0),
 'bridge_on':(11.09,.74,.25,[196,294,440],.38),'bridge_off':(12.27,.55,.25,[330,220],.31),
 'switch':(4.23,.29,.28,[440,659],.31),'swap':(6.09,.37,.3,[587,294,587],.3),
 'die':(16.75,.9,.48,[349,294,196],.27),'buff':(6.6,.65,.24,[392,587,784],.37),
 'recall':(2.58,.79,.27,[659,494,330,440],.32),'restart':(8.7,.55,.31,[247,370],.35),
 'arrive':(10.27,1.05,.28,[294,440,659,587],.33),'start':(.89,1.35,.2,[262,392,494,587],.32),
 'enter':(12.26,.72,.2,[330,494,659],.4),'complete':(6.08,2.65,.23,[294,440,554,659,880,1175],.32),
 'fanfare':(2.68,2.1,.24,[262,330,494,587,784],.35),
 'leaf':(.93,.21,.22,[],0),'brush':(10.9,.65,.22,[],0),'latch':(8.7,.55,.28,[146],.3),
 'lamp':(4.21,.3,.13,[880],.34),'rush':(12.23,.42,.44,[],0),'flutter':(2.27,1.4,.22,[],0)}
for key,(start,d,grain,tones,gain) in cues.items():
    t = np.arange(int(d*R))/R
    x = cut(start,d)*np.exp(-2.3*t/d)
    air = np.sin(np.pi*t/d)**1.3
    x += noise(len(x),90 if key=='rush' else 280,1200 if key=='rush' else 4100)*air*grain
    if key in ('jump','jump2','bounce'):
        # Brief flex of the paper followed by a warm wooden cavity.
        x *= .56
        add(x,bell(245 if key=='jump' else 367,.14,.003),0,.40)
        add(x,cut(.606,.075),.004,.13)
    if key=='rush':
        x += noise(len(x),150,1400)*air*.18
    for i,hz in enumerate(tones):
        add(x,bell(hz,d*.73),i*d*.52/len(tones),gain)
    save('sfx' if (ROOT/'data/sfx'/(key+'.tres')).exists() else 'paper',key,x,
         .33 if key.startswith('ui') else (.40 if key in ('jump','jump2','switch','bounce') else .58))
for octv in range(2,7):
    for name,step in zip('CDEFGAB',[0,2,4,5,7,9,11]):
        hz=440*2**((12*(octv+1)+step-69)/12)
        for length,d in [('long',1.85),('short',.63)]:
            x=bell(hz,d)
            add(x,cut(.6,.12),0,.1)
            save('notes',f'{name}{octv}_{length}',x,.49)

for mood,(lo,hi,events,wind) in enumerate([
    (94,500,13,3),(130,900,48,4),(78,385,190,2),(180,1400,12,6),
    (72,290,25,7),(140,680,55,9),(95,740,8,2)]):
    n=(41+mood)*R
    t=np.arange(n)/R
    air=noise(n,lo,hi)*(.66+.21*np.sin(2*np.pi*wind*t/t[-1]))
    out=np.stack([air+.25*noise(n,200,1600) for _ in range(2)],axis=1)
    for i in range(events):
        p=rng.uniform(.12,.88)
        y=cut(rng.choice([.91,2.62,6.11,10.23,12.2]),.43)
        if mood==2:
            y=bell(rng.uniform(560,1580),.32)
        elif mood==4:
            y=bell(rng.uniform(66,110),2.1)
        add(out,y[:,None]*np.array([p,1-p]),rng.uniform(0,t[-1]-3),rng.uniform(.16,.52))
    k=R
    fade=np.linspace(0,np.pi/2,k)[:,None]
    out[:k]=out[:k]*np.sin(fade)+out[-k:]*np.cos(fade)
    subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(R),'-ac','2','-i','-',
        '-c:a','libvorbis','-q:a','0',str(OUT/'paper'/f'air{mood}.ogg')],
        input=(norm(out[:-k])*.74).astype('<f4').tobytes(),check=True)
