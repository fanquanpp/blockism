"""Regenerate the stereo city beds and paper foley from seeded noise. No samples."""
from pathlib import Path
import numpy as np
from scipy.signal import butter, sosfilt
from scipy.io.wavfile import write

ROOT = Path(__file__).resolve().parents[1] / "assets/audio/paper"
ROOT.mkdir(parents=True, exist_ok=True)
rng = np.random.default_rng(4351)
RATE = 24000

def noise(n, low, high):
    filt = butter(2, [low, high], fs=RATE, btype="bandpass", output="sos")
    buf = sosfilt(filt, rng.standard_normal(n))
    return buf / np.std(buf)

def save(name, wave):
    scale = max(np.max(np.abs(wave)), 0.00001)
    folder = ROOT.parents[2] / "art_source/sound_masters/paper" if name.startswith("air") else ROOT
    folder.mkdir(exist_ok=True, parents=True)
    write(folder / (name + ".wav"), RATE, (wave * (28700 / scale)).astype("<i2"))

def flick(duration, lo, hi, grain):
    t = np.arange(round(RATE * duration)) / RATE
    env = np.sin(np.pi * t / duration)**0.67 * np.exp(-3 * t / duration)
    fine = noise(len(t), lo, hi)
    return env * fine * (0.45 + abs(noise(len(t), grain, grain * 6)))

def city(mode):
    t = np.arange(16*RATE)/RATE
    wind = noise(len(t), 90, [290,520,690,360][mode])
    wind *= 0.5 + 0.23*np.cos(t*np.pi/4) + 0.12*np.sin(t*np.pi*0.625)
    out = np.stack((wind, wind), axis=1)
    for side in range(2):
        out[:,side] += noise(len(t),180,1050) * 0.14 * (1+np.sin(t*np.pi/4 + side*1.2))
    for i in range([10,47,166,8][mode]):
        kind = [(1.7,64,170,3),(0.36,640,4200,12),(0.17,1900,5900,33),(2.9,150,490,4)][mode]
        sig = flick(*kind) * rng.uniform(0.22,0.75)
        pan = rng.uniform(0.1,0.9)
        offset = rng.integers(low=0, high=len(t)-len(sig))
        out[offset:offset+len(sig)] += sig[:,None] * np.array([pan,1-pan])
    fade = np.linspace(0,1,1200)[:,None]
    out[:1200] *= fade
    out[-1200:] *= 1-fade
    save("air%d"%mode,out)

for mood in range(4):
    city(mood)
for name,d,lo,hi,grain in [
    ("leaf",0.21,450,3300,68),("brush",0.48,310,2900,9),
    ("latch",0.58,74,370,34),("lamp",0.16,920,1760,66),
    ("rush",0.35,115,880,7),("flutter",1.6,280,3100,18)]:
    save(name,flick(d,lo,hi,grain))
