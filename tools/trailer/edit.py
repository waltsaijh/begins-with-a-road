"""Cut from untouched MJPEG, lay in score and location sound, burn exhibition titles."""
from pathlib import Path
import subprocess as sp, os, csv, sys, json, shutil
import numpy as np
HERE=Path(__file__).resolve().parent
ROOT=HERE.parents[1]
OUT=ROOT/'build/trailer'
FF=os.getenv('FFMPEG') or shutil.which('ffmpeg')
if not FF:
    FF=str(next((Path(os.environ['LOCALAPPDATA'])/'Microsoft/WinGet/Packages').glob('Gyan.FFmpeg*/ffmpeg*/bin/ffmpeg.exe')))
PROBE=os.getenv('FFPROBE') or str(Path(FF).with_name('ffprobe'+Path(FF).suffix))
os.chdir(OUT/'edit')
def ff(*args,**kw):
    return sp.run([FF,'-nostdin','-hide_banner','-loglevel','error','-y',*map(str,args)],check=True,**kw)
def rows(name):
    with (HERE/name).open(encoding='utf-8-sig') as f: return list(csv.DictReader(f))
edl=rows('timeline.csv')
length=0
for row in edl:
    row['at']=length
    row['frames']=int(row['out_frame'])-int(row['in_frame'])
    length+=row['frames']
    row['end']=length
    row['path']='../raw/'+row['source']+'.avi'
    assert row['frames']>0
    assert row['transition'] in ('cut','flash')
duration=length/60
def tc(t,ass=True):
    t=round(t*(100 if ass else 1000))
    s,ms=divmod(t,100 if ass else 1000)
    return (f'{s//3600}:{s//60%60:02}:{s%60:02}.{ms:02}' if ass else
            f'{s//3600:02}:{s//60%60:02}:{s%60:02},{ms:03}')
def titles():
    Path('fonts').mkdir(exist_ok=True)
    shutil.copy2(ROOT/'assets/fonts/NotoSansTC-Medium.ttf','fonts')
    lines=['''[Script Info]
ScriptType: v4.00+
PlayResX: 1920
PlayResY: 1080
ScaledBorderAndShadow: yes
YCbCr Matrix: TV.709
WrapStyle: 2
[V4+ Styles]
Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding
Style: Line,Noto Sans TC Medium,84,&H00F2FAFF,&H00FFFFFF,&H711D1609,&H771C1408,0,0,0,0,100,100,4,0,1,2,3,5,0,0,0,1
Style: Sky,Noto Sans TC Medium,84,&H002D2110,&H00FFFFFF,&H70FFFFFF,&H70FFFFFF,0,0,0,0,100,100,4,0,1,2,0,5,0,0,0,1
Style: Small,Georgia,71,&H009FD6F5,&H00FFFFFF,&H00000000,&HA014120B,0,0,0,0,100,100,13,0,1,0,2,5,0,0,0,1
Style: Large,Georgia,176,&H00EEFAFF,&H00FFFFFF,&H00000000,&HA014120B,0,0,0,0,100,100,4,0,1,0,3,5,0,0,0,1
Style: Call,Noto Sans TC Medium,78,&H00F2FAFF,&H00FFFFFF,&H00000000,&HA014120B,0,0,0,0,100,100,11,0,1,0,2,5,0,0,0,1
Style: Gold,Georgia,30,&H0085D0F7,&H00FFFFFF,&H00000000,&H00000000,0,0,0,0,100,100,0,0,1,0,0,7,0,0,0,1

[Events]
Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text''']
    plain=[]
    def cue(s,e,style,code,text):
        lines.append(f'Dialogue: 1,{tc(s)},{tc(e)},{style},,0,0,0,,{{{code}}}{text}')
    for row in rows('copy.csv'):
        s,e,style,txt=float(row['start']),float(row['end']),row['style'],row['text']
        if style=='Sky':
            code=r'\move(449,152,449,134,0,300)\fad(180,190)'
        elif style=='Line':
            code=r'\move(960,956,960,938,0,300)\fad(180,190)'
            for side in [-1,1]:
                x=round(960+side*(len(txt)*30.5+97))
                cue(s,e,'Gold',fr'\move({x-side*33},941,{x},941,0,340)\an5\fad(260,190)\p1',
                    'm 0 10 l 10 0 20 10 10 20 m 30 9 l 102 9 102 11 30 11' if side==1 else
                    'm 82 10 l 92 0 102 10 92 20 m 0 9 l 72 9 72 11 0 11')
        else:
            y={'Small':310,'Large':455,'Call':685}[style]
            code=fr'\move(508,{y+22},508,{y},0,420)\fad(330,320)'
            if style=='Large':
                cue(s,e,'Gold',r'\an5\pos(508,584)\fad(390,310)\p1',
                    'm 0 15 l 225 15 225 17 0 17 m 239 16 l 255 0 271 16 255 32 m 285 15 l 510 15 510 17 285 17')
        cue(s,e,style,code,txt)
        plain.append((s,e,txt))
    Path('titles.ass').write_text('\n'.join(lines)+'\n','utf8')
    body=[x for x in plain if x[0]<plain[-3][0]]
    body.append((plain[-3][0],plain[-1][1],plain[-3][2]+' '+plain[-2][2]+'\n'+plain[-1][2]))
    Path('Trailer.zh-TW.srt').write_text('\n\n'.join(f'{k+1}\n{tc(s,False)} --> {tc(e,False)}\n{t}' for k,(s,e,t) in enumerate(body))+'\n','utf-8-sig')
    with open('timeline.csv','w',newline='',encoding='utf-8-sig') as fp:
        w=csv.DictWriter(fp,fieldnames=[*edl[0],'start_sec','end_sec','text'])
        w.writeheader()
        for row in edl:
            a,b=row['at']/60,row['end']/60
            w.writerow(dict(row,start_sec=a,end_sec=b,text=' / '.join(t for s,e,t in plain if s<b and e>a)))
    shutil.copyfile(HERE/'copy.csv','copy.csv')
    # Procedural ink scrims, restricted to caption and wordmark zones.
    for name,h in [('side',1080)]:
        y,x=np.mgrid[0:h,0:1920]
        def smooth(v):
            v=np.clip(v,0,1)
            return v*v*(3-2*v)
        a=.94*smooth((1220-x)/675)
        pix=np.empty((h,1920,4),'uint8')
        pix[:,:,:3]=[13,33,44]
        pix[:,:,3]=np.rint(a*255)
        ff('-f','rawvideo','-s',f'1920x{h}','-pix_fmt','rgba','-i','-','-frames:v',1,name+'.png',input=pix.tobytes())

    # Animate the bottom shade in sync with copy. Keep UI at screen left visible.
    y,x=np.mgrid[0:78,0:480]
    mask=208*smooth(y/74)*smooth((228-abs(x-240))/124)
    ticks=np.arange(length)/60
    opacity=np.zeros(length)
    for item in rows('copy.csv'):
        if item['style']!='Line': continue
        s,e=float(item['start']),float(item['end'])
        opacity=np.maximum(opacity,np.interp(ticks,[s-.15,s+.17,e-.18,e+.13],[0,1,1,0]))
    cmd=[FF,'-v','error','-y','-f','rawvideo','-s','480x78','-pix_fmt','gray','-r','60','-i','-','-c:v','ffv1','shade.mkv']
    with sp.Popen(cmd,stdin=sp.PIPE) as proc:
        for a in opacity: proc.stdin.write((mask*a).astype('uint8').tobytes())
        proc.stdin.close()
        if proc.wait(): raise RuntimeError('shade')
def audio():
    def wav(name,buf):
        ff('-f','f32le','-ar',48000,'-ac',2,'-i','-','-c:a','pcm_s24le',name,input=buf.astype('<f4').tobytes())
    def load(path):
        return np.frombuffer(ff('-i',path,'-vn','-f','f32le','-ar',48000,'-ac',2,'-',stdout=sp.PIPE).stdout,'<f4').reshape(-1,2)
    n=length*800
    game=np.zeros((n,2))
    # Leave natural tails over each cut. The start horn gets its full release.
    for r in edl:
        i=int(r['in_frame'])*800
        d=r['frames']*800
        j=r['at']*800
        tail=94000 if r['shot']=='02' else 9600
        x=load(r['path'])[i:i+min(n-j,d+tail)].copy()
        assert len(x)>=d
        x[:960]*=np.linspace(0,1,960)[:,None]
        k=max(960,len(x)-d)
        x[-k:]*=np.linspace(1,0,k)[:,None]
        game[j:j+len(x)]+=x*10**(float(r['sfx_db'])/20)
    wav('game.wav',game/ max(1,np.max(abs(game))/.96))
    music=load('score.wav')
    if len(music)<n: music=np.tile(music,(1+n//len(music),1))
    # Mix in floating point, leave headroom before measured normalization.
    bed=music[:n].copy()
    time=np.arange(n)/48000
    bed*=np.interp(time,[0,8.8,9.6,11.5,13,48,49.9,53.8,54.2,60],[1,1,.53,.53,1,1,.52,.55,1,1])[:,None]
    wav('premix.wav',np.tanh(bed*1.32+game*.60))
    norm='loudnorm=I=-16:TP=-1.65:LRA=11:print_format=json'
    m=measure('premix.wav',norm)
    adj=':'.join(k+'='+m['input_'+j] for k,j in [('measured_I','i'),('measured_TP','tp'),('measured_LRA','lra'),('measured_thresh','thresh')])
    ff('-i','premix.wav','-af',norm+':'+adj+':offset='+m['target_offset']+':linear=true','-ar',48000,'-c:a','pcm_s24le','mix.wav')
def measure(file,norm='loudnorm=I=-16:TP=-1:LRA=11:print_format=json'):
    s=sp.run([FF,'-hide_banner','-i',file,'-vn','-af',norm,'-f','null','-'],capture_output=True,check=True).stderr.decode(errors='ignore')
    return json.loads(s[s.rindex('{'):s.rindex('}')+1])
def render():
    args=[]
    filters=[]
    for i,r in enumerate(edl):
        args+=['-threads',2,'-ss',int(r['in_frame'])/60,'-t',r['frames']/60,'-i',r['path']]
        chain=f'[{i}:v]setpts=PTS-STARTPTS,setsar=1,scale=in_range=full:out_range=tv:in_color_matrix=bt601:out_color_matrix=bt709,format=yuv420p'
        if r['transition']=='flash': chain+=',fade=in:s=0:n=10:c=white'
        if i<len(edl)-1 and edl[i+1]['transition']=='flash': chain+=f",fade=out:s={r['frames']-10}:n=10:c=white"
        filters.append(chain+f'[v{i}]')
    m=len(edl)
    filters.append(''.join(f'[v{i}]' for i in range(m))+f'concat=n={m}:v=1:a=0,settb=1/60,setpts=N,eq=contrast=1.035:saturation=1.09[v]')
    args+=['-i','shade.mkv','-framerate',60,'-loop',1,'-t',6.1,'-i','side.png','-i','mix.wav']
    filters+= [f'color=0x0D212C:s=1920x312:r=60:d={duration}[ink];[{m}:v]scale=1920:312,format=gray[mask];[ink][mask]alphamerge[shade];[v][shade]overlay=0:768:eof_action=pass[b]',
        f'[{m+1}:v]format=yuva420p,fade=in:n=15:alpha=1,fade=out:s=255:n=30:alpha=1,setpts=PTS+{edl[-1]["at"]}[side]',
        f'[b][side]overlay=eof_action=pass,ass=titles.ass:fontsdir=fonts,format=yuv420p[final]']
    Path('graph.txt').write_text(';\n'.join(filters),'utf8')
    with open('encode.log','wb') as log:
        ff('-loglevel','info','-filter_complex_threads',6,*args,'-/filter_complex','graph.txt','-map','[final]','-map',f'{m+2}:a','-c:v','libx264','-preset','fast','-crf',18,'-r',60,'-frames:v',length,'-colorspace','bt709','-color_primaries','bt709','-color_trc','bt709','-c:a','aac','-b:a','224k','-ar',48000,'-movflags','+faststart','-metadata','title=Begins With a Road','../final/Trailer.mp4',stderr=log)
if __name__=='__main__':
    jobs=sys.argv[1:] or ['titles','audio','render']
    for job in jobs: {'titles':titles,'audio':audio,'render':render}[job]()


