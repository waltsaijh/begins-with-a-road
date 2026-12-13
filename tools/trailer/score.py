"""Original 120 BPM chamber score. All voices synthesized locally with NumPy."""
import numpy as np, wave
from pathlib import Path
OUT=Path(__file__).resolve().parents[2]/'build/trailer/edit'
OUT.mkdir(parents=True,exist_ok=True)
R=48000
rng=np.random.default_rng(117)
mix=np.zeros((R*63,2))
tau=np.pi*2
def sine(x): return np.sin(x*tau)
def put(at,y,pan=0):
    i=round(at*R)
    mix[i:i+len(y)] += y[:,None]*np.sqrt([1-pan,1+pan])
def note(at,k,d,v,voice='pluck',p=0):
    hz=440*2**((k-69)/12)
    t=np.arange(int(d*R))/R
    x=t*hz
    noise=rng.standard_normal(len(t))
    def env(a,r): return np.minimum(1,t/a)*np.minimum(1,(d-t)/r)
    if voice=='pluck':
        y=sum(a*sine(x*j*(1+0.00013*j*j))*np.exp(-(3+2*j)*t) for j,a in enumerate([0,1,.49,.23,.08,.15,.08,.06]) if j)
        y=(y+.07*noise*np.exp(-95*t))*env(.003,.08)
    elif voice=='wind':
        x+=.028*sine(4.9*t)*np.minimum(1,t*3)-.035*np.exp(-40*t)
        y=(sine(x)+.23*sine(2*x)+.11*sine(3*x)+.03*sine(5*x)+.018*noise)*env(.065,.16)*(.93+.07*sine(5.3*t))
    elif voice in ('viol','horn'):
        brass=voice=='horn'
        amp=env(.09 if brass else .04,min(.18,d*.4))**.75
        y=0
        for detune in (-.004,.002,.005):
            phase=x*(1+detune)+.039*sine(4.6*t+rng.random())+rng.random()
            if brass: phase-=.065*(1-np.exp(-36*t))
            for j in range(1,13):
                gain=(1.4/(1+.23*(j-3)**2) if brass else 1/j**.88)
                y+=gain*sine(j*phase)*amp**(1+j*.14)*(.24 if brass else .45)
        y+=amp*noise*.015
    elif voice=='kettle':
        x+=.22*(1-np.exp(-49*t))
        y=(sine(x)+.57*sine(1.49*x)+.37*sine(1.995*x)+.24*sine(2.45*x))*np.exp(-3.7*t)
        y=(y+.24*noise*np.exp(-65*t))*env(.003,.1)
    else:
        y=(.57*noise+.84*sine(x+.47*(1-np.exp(-62*t)))+.36*sine(x*1.55))*np.exp(-21*t)*env(.001,.05)
    put(at,y*v,p)
def sweep(at,d,v):
    t=np.arange(int(R*d))/R
    n=np.cumsum(rng.normal(size=len(t)))
    y=(n-np.roll(n,32))/6
    put(at,y*v*(np.sin(t*np.pi/d)**3),.22)
# D Dorian. A descending bass replaces the treble figure at the second entrance.
roots=[38,41,36,43,38,38,34,36,38,34,36,33,38,41,36,38,34,36,38,36,34,33,31,33,38,39,38,38,41,36]
chords={38:[62,65,69,76],41:[60,65,69,72],36:[60,64,67,74],43:[59,62,67,69],
        34:[58,62,65,72],33:[57,62,64,70],31:[58,62,67,69],39:[58,63,67,70]}
for i,r in enumerate(roots):
    a=i*2
    c=chords[r]
    if i<5 or 12<=i<=17 or i>=27:
        for j,ix in enumerate([0,2,1,3,2,1]):
            note(a+[.0,.25,.5,1,1.25,1.75][j],c[ix],.92,[.109,.063,.065,.09,.059,.04][j],'pluck',-.34)
        note(a,r+12,1.22,.122,'pluck',.1)
        note(a+1,r+19,.95,.076,'pluck',.12)
    if i in [0,2,12,14,16,27,29]:
        for off,j,d in [(.27,2,.44),(.72,3,.44),(1.11,2,.86),(2,1,1.1)]:
            note(a+off,c[j],d,.048,'wind',.35)
    if 4<=i<27:
        strength=.68 if i<10 else 1 if i<20 else 1.32
        if i!=26:
            for j in [0,2,3,4,6,7]:
                pitch=r+[12,19,24,19,12,24,19,12][j]
                note(a+j*.25,pitch,.285,.072*strength*(1 if j in (0,3,6) else .67),'viol',-.26)
        if i>=6:
            for j in ([0,1.5] if i<18 else [0,.75,1,1.5]):
                note(a+j,r,1.22,.143*strength*(1 if j==0 else .59),'kettle',.06)
            if i not in (11,12,13,24,25,26):
                for j in ([.5,1.5,1.875] if i<19 else [.5,.825,1.5,1.75,1.875]):
                    note(a+j,54,.35,(.054 if j in (.5,1.5) else .028)*strength,'snare',.23)
        if i in (7,9,10,15,17,18,19,20,21,22,23,24,26):
            for pitch,pan in [(r+12,-.28),(r+19,.28)]:
                note(a,pitch,1.44 if i%2==0 else .75,.055*strength,'horn',pan)
                if i in (21,22,23): note(a+1,pitch,.6,.049,'horn',pan)
        if i in (5,8,11,16,19,22,24):
            for n in range(8):
                note(a+1.5+n/16,54,.25,.009+n*.004,'snare',.36)
for at in (2.08,9.1,13.05,22.85,27,32.13,39.8,47.24,52.92):
    sweep(at,.82,.021)
# Diffuse stereo early reflections and short hall, folded across the loop.
def save(name,x):
    with wave.open(str(OUT/name),'wb') as w:
        w.setparams((2,2,R,0,'NONE',''))
        w.writeframes((np.clip(x,-1,1)*32767).astype('<i2').tobytes())
for ch in range(2):
    t=np.arange(R*2)/R
    ir=rng.normal(size=len(t))*np.exp(-t*3.5)*(t>.027)
    ir=np.convolve(ir,[.12,.23,.30,.23,.12],'same')
    ir*=.35/np.linalg.norm(ir)
    ir[1440+ch*710]+=.18
    n=R*66
    mix[:,ch]+=np.fft.irfft(np.fft.rfft(ir,n)*np.fft.rfft(mix[:,ch],n),n)[:len(mix)]
mix[:R*3]+=mix[R*60:]
mix=mix[:R*60]
save('score.wav',.78*mix/np.max(abs(mix)))


