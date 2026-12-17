# Cerca toni fissi (picchi stazionari nello spettro) in una registrazione: python3 analizza-toni.py solo-musica-mix.webm (da prova-audio-musica-browser.mjs mix). Sano: massimo < 10 dB (17/12: con la firma sintetica dei motori era 18,5 dB).
import numpy as np, subprocess, sys
from numpy.lib.stride_tricks import sliding_window_view as sw
raw=subprocess.run(['ffmpeg','-v','error','-i',sys.argv[1],'-ac','1','-ar','22050','-f','f32le','-'],capture_output=True).stdout
x=np.frombuffer(raw,dtype=np.float32); sr=22050
rms=20*np.log10(np.sqrt((x[5*sr:]**2).mean())+1e-9)
N=4096; S=10*np.log10(np.array([np.abs(np.fft.rfft(x[i:i+N]*np.hanning(N)))**2 for i in range(5*sr,len(x)-N,N//2)])+1e-12); f=np.fft.rfftfreq(N,1/sr)
med=np.median(S,axis=0); loc=np.median(sw(np.pad(med,60,mode='edge'),121),axis=1); d=med-loc
m=(f>150)&(f<5000); idx=np.argsort(-np.where(m,d,-99))[:6]
print('rms dBFS',round(rms,1),'picchi stazionari >150Hz:',[(round(f[i]),round(d[i],1)) for i in sorted(idx)], 'max',round(d[m].max(),1))
