"""Synthesize the mechanical effects and score cues used in the game."""
from pathlib import Path
import wave
import numpy as np
out=Path(__file__).resolve().parents[1]/'game/audio'
out.mkdir(exist_ok=True)
specs={'cut':(.115,310,68,.65),'hit':(.15,130,50,.42),'jump':(.14,185,435,.03),
       'dash':(.20,410,115,.68),'hurt':(.29,179,66,.18),'chime':(.82,733,683,0),
       'upgrade':(.59,296,592,0),'warning':(.35,106,89,.08),'fall':(.55,295,80,.11),
       'coin':(.24,1050,1575,0),'saber':(.26,165,58,.06),'mower':(.17,75,54,.25),
       'smash':(.28,157,40,.36),
       'splat':(.35,117,42,.69),'hatch':(.21,108,410,.12)}
rate=22050
for idx,(name,(dur,a,b,n)) in enumerate(specs.items()):
    t=np.arange(int(dur*rate))/rate
    phase=2*np.pi*(a*t+(b-a)*t*t/(2*dur))
    rng=np.random.default_rng(idx)
    tone=np.sin(phase)+.23*np.sin(phase*(2.43 if name in ('chime','warning') else 2))+.12*np.sin(phase*4.08)
    signal=(tone*(1-n)+rng.normal(0,.64,len(t))*n)*np.minimum(t/.005,1)*np.exp(-t/(dur*.30))*np.minimum((dur-t)/.015,1)
    with wave.open(str(out/(name+'.wav')),'wb') as f:
        f.setparams((1,2,rate,0,'NONE','not compressed'))
        f.writeframes((np.clip(signal*.72,-1,1)*32767).astype('<i2').tobytes())
