# Analisi della registrazione di prova-audio-musica-browser.mjs mix (16/12): mix del combattimento e dip della radio. Uso: python3 analisi-mix.py DIR (serve ffmpeg)
import json,subprocess,re,sys,math,os
d=sys.argv[1]
M=json.load(open(f'{d}/marche-mix.json'))
for n in ('musica-mix','solo-musica-mix','solo-radio-mix'):
    if os.path.exists(f'{d}/{n}.webm'): subprocess.run(['ffmpeg','-y','-loglevel','error','-i',f'{d}/{n}.webm','-ar','48000','-ac','2','-c:a','pcm_s16le',f'{d}/{n}.wav'])
def m(f,a,b,flt='anull'):
    o=subprocess.run(['ffmpeg','-nostats','-hide_banner','-ss',str(a),'-t',str(b-a),'-i',f,'-af',flt+',ebur128=peak=true','-f','null','-'],capture_output=True,text=True).stderr.split('Summary')[-1]
    return float(re.search(r'I:\s+(-?[\d.]+)',o).group(1)), float(re.search(r'Peak:\s+(-?[\d.]+)',o).group(1))
bus=f'{d}/musica-mix.wav'; mus=f'{d}/solo-musica-mix.wav'; rad=f'{d}/solo-radio-mix.wav'
t0=M[0][1]; fine=M[-1][1]
print('combat bus  :',m(bus,t0+2,fine-1),' musica sola:',m(mus,t0+2,fine-1))
band='highpass=f=300,lowpass=f=3400'
p=lambda x:10**(x/10)
for n,t in M:
    if n!='radio': continue
    pre=m(bus,t-1.8,t-0.2,band)[0]
    b=m(bus,t+0.1,t+1.5,band)[0]
    r=m(rad,t+0.1,t+1.5,band)[0] if os.path.exists(rad) else -99
    mondo=10*math.log10(max(1e-12,p(b)-p(r)))
    print(f'radio @{t:5.1f}s banda voce 300-3400: mondo prima {pre:6.1f} | mondo durante {mondo:6.1f} ({mondo-pre:+.1f} dB) | radio {r:6.1f} => radio-mondo {r-mondo:+.1f} dB')
for nome,flt in [('sub<120','lowpass=f=120'),('120-500','highpass=f=120,lowpass=f=500'),('0.5-2k','highpass=f=500,lowpass=f=2000'),('2-5k','highpass=f=2000,lowpass=f=5000'),('>5k','highpass=f=5000')]:
    print(f'{nome:8s}',round(m(bus,t0+2,fine-1,flt)[0],1))
