"""Original voice, lowered two semitones with a short stereo helmet response."""
from pathlib import Path
import subprocess, re, json, sys
import numpy as np
from scipy.io import wavfile
from scipy import signal
RATE=48000
ROOT=Path(__file__).resolve().parents[2]
CUE=7.02
LENGTH=10.687833

def mix(work):
    def decode(filters):
        data=subprocess.check_output(['ffmpeg','-loglevel','error','-i',str(ROOT/'art-source/dialogue.m4a'),'-af',filters,'-ac','1','-ar',str(RATE),'-f','f32le','-'])
        return np.frombuffer(data,dtype='<f4')
    raw=decode('anull')
    voice=decode('highpass=f=68,afftdn=nr=6:nf=-45,rubberband=pitch=0.890899:formant=preserved:pitchq=quality,equalizer=f=135:t=q:w=1:g=1.6,equalizer=f=310:t=q:w=1:g=-2.4,equalizer=f=2600:t=q:w=1:g=2.7,lowpass=f=10300,acompressor=threshold=0.08:ratio=2.1:attack=12:release=105')
    def envelope(x):
        return np.sqrt(np.mean(x[:len(x)//240*240].reshape(-1,240)**2,axis=1))
    a,b=envelope(raw),envelope(voice)
    lag=max(range(-40,41),key=lambda k:np.corrcoef(a[1360:1880],b[1360+k:1880+k])[0,1])
    print('Time offset removed in ms',lag*5)
    n=round(LENGTH*RATE)
    voice=np.pad(voice,(max(0,-lag*240),n))[max(0,lag*240):][:n]
    voice=voice*.78/max(abs(voice))
    rng=np.random.default_rng(97)
    t=np.arange(n)/RATE
    def band(x,low,high):
        return signal.sosfilt(signal.butter(2,[low,high],fs=RATE,btype='band',output='sos'),x)
    def gate(a,b):
        u=np.clip((t-a)/(b-a),0,1)
        return u*u*(3-2*u)
    steel=band(voice,510,3600)
    def bounce(ms):return np.pad(steel,(ms*48,0))[:n]
    stereo=[]
    for early,late in [(13,30),(17,37)]:
        track=voice+.108*bounce(early)+.046*bounce(late)
        air=band(rng.normal(0,1,n),120,940)*.011
        fire=np.zeros(n)
        for j in rng.integers(0,n-2600,133):
            fire[j:j+2100]+=rng.normal(0,.021,2100)*np.exp(-np.arange(2100)/360)
        stereo.append(track+air+band(fire,420,5500)*(1-.74*gate(7,7.15)))
    slide=band(rng.normal(0,1,n),1900,6500)*.019*gate(7.08,7.3)*(1-gate(8.18,8.41))
    dt=np.maximum(0,t-8.32)
    ring=np.exp(-dt*4.1)*(.017*np.sin(2*np.pi*1530*dt)+.006*np.sin(2*np.pi*2650*dt))
    master=(np.array(stereo).T+(slide+ring)[:,None])*gate(0,.05)[:,None]*(1-gate(LENGTH-.14,LENGTH))[:,None]
    tmp=work/'mix.wav'
    wavfile.write(tmp,RATE,master.astype('f'))
    meter=subprocess.run(['ffmpeg','-i',str(tmp),'-af','loudnorm=I=-17:TP=-1.5:print_format=json','-f','null','-'],capture_output=True,check=True)
    stats=json.loads(re.search(r'\{[^{}]+\}',meter.stderr.decode()).group())
    gain=min(-17-float(stats['input_i']),-1.5-float(stats['input_tp']))
    wavfile.write(tmp,RATE,(master*10**(gain/20)).astype('f'))
    return tmp

if __name__=='__main__':mix(Path(sys.argv[1]))
