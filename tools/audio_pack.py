"""Build the game score from local studio masters. Run before Godot import."""
from pathlib import Path
import subprocess, sys
import numpy as np
from scipy.io import wavfile

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / 'art_source/sound_masters/score99'
OUT = ROOT / 'assets/audio/music'
TEMPO = dict(title=96, prologue=84, act1=84, act2=72, act3=76, act4=104,
             act5=108, act6=78, relay=128)

def render(name, bpm):
    rate, pcm = wavfile.read(SRC / (name+'.wav'))
    assert rate==48000 and pcm.dtype==np.int16 and pcm.shape[1]==2
    # Cross the outgoing tail under the opening, then rotate to a bar
    # in the body. No duplicated beat or gap at the decoder boundary.
    samples = round(rate*240/bpm)
    length = int((len(pcm)-rate*2)/samples)*samples
    data = pcm.astype('f') / 32768
    n = len(data)-length
    u = np.linspace(0,np.pi/2,n,dtype='f')[:,None]
    data[:n] = data[length:]*np.cos(u)+data[:n]*np.sin(u)
    mix = np.roll(data[:length],-samples*2,axis=0)
    # Different acoustic spaces, rendered offline from the local stereo masters.
    # Circular early reflections carry across the loop point without a new tail.
    width, delay_ms, wet = {
        'title': (1.09, 27, .071), 'prologue': (1.04, 19, .050),
        'act1': (1.07, 34, .066), 'act2': (1.14, 51, .083),
        'act3': (1.10, 42, .075), 'act4': (1.08, 21, .046),
        'act5': (1.13, 37, .053), 'act6': (1.15, 57, .092),
        'relay': (1.02, 14, .027)
    }[name]
    side = (mix[:, 0] - mix[:, 1]) * .5
    bass = np.zeros_like(side)
    for offset in range(-144, 145, 18):
        bass += np.roll(side, offset) / 17
    difference = (width - 1) * side - .32 * bass
    mix[:, 0] += difference
    mix[:, 1] -= difference
    delay = round(rate * delay_ms / 1000)
    early = np.roll(mix[:, ::-1], delay, axis=0)
    mix += wet * early + (.47 * wet) * np.roll(early[:, ::-1], delay + 113, axis=0)
    rms = np.mean(mix**2)**0.5
    mix *= min(3.5,0.085/max(1e-6,rms))
    mix = 0.91*np.tanh(mix/0.91)
    subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(rate),'-ac','2','-i','-',
        '-af','highpass=f=33','-ar','32000','-c:a','libvorbis','-q:a','2.35',
        str(OUT/(name+'.ogg'))],input=mix.astype('<f4').tobytes(),check=True)
    (ROOT/'data/music'/(name+'.tres')).write_text(f"""[gd_resource type="Resource" script_class="AmbienceMotif" format=3]

[ext_resource type="Script" path="res://scripts/data/ambience_motif.gd" id="1"]
[ext_resource type="AudioStream" path="res://assets/audio/music/{name}.ogg" id="2"]

[resource]
script = ExtResource("1")
id = "{name}"
bpm = {float(bpm)}
cycle = {length/rate*bpm/60:.4f}
stream = ExtResource("2")
""",encoding='utf8')
    print(name,round(length/rate,2),round(10*np.log10(np.mean(mix**2)),1))

if __name__ == '__main__':
    for key in sys.argv[1:] or TEMPO:
        render(key,TEMPO[key])
