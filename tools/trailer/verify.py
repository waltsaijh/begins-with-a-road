"""Decode every frame. Inspect probe JSON, activity, cut pairs and title frames."""
from edit import OUT, HERE, ff, PROBE, measure, edl, length, rows
import subprocess as sp, numpy as np, json, hashlib
from pathlib import Path
qa=OUT/'review'
mp4=OUT/'final/Trailer.mp4'
def probe(path):
    return json.loads(sp.check_output([PROBE,'-v','error','-show_streams','-show_format','-of','json',path]))
def write(name,data):
    (qa/name).write_text(json.dumps(data,indent=2,ensure_ascii=False),'utf8')
manifest={}
for raw in sorted((OUT/'raw').glob('*.avi')):
    info=probe(raw)
    v,a=info['streams'][:2]
    manifest[raw.name]=dict(frames=v['nb_frames'],fps=v['r_frame_rate'],duration=v['duration'],
        width=v['width'],height=v['height'],video=v['codec_name'],audio=a['codec_name'],rate=a['sample_rate'],
        size=raw.stat().st_size,**json.loads(raw.with_suffix('.json').read_text('utf8')))
    assert (v['width'],v['height'],v['r_frame_rate'],a['sample_rate'])==(1920,1080,'60/1','48000')
write('takes.json',manifest)
for r in edl:
    assert int(r['out_frame'])<=int(manifest[r['source']+'.avi']['frames'])
p=probe(mp4)
write('ffprobe.json',p)
v,a=p['streams']
assert (v['codec_name'],v['width'],v['height'],v['pix_fmt'],v['avg_frame_rate'],int(v['nb_frames']))==('h264',1920,1080,'yuv420p','60/1',length)
assert a['codec_name']=='aac' and int(a['sample_rate'])==48000 and a['channels']==2
assert all(abs(float(stream['duration'])-length/60)<.02 for stream in (v,a))
ff('-xerror','-i',mp4,'-map','0:v','-map','0:a','-f','null','-')
loud=measure(mp4)
write('loudness.json',loud)
# Use a compact luma proxy to scan for sustained freezes and inspect the wrap.
buf=ff('-i',mp4,'-vf','scale=192:108:flags=area,format=gray','-f','rawvideo','-',stdout=sp.PIPE).stdout
gray=np.frombuffer(buf,'uint8').reshape(-1,108,192)
assert len(gray)==length
motion=np.array([np.mean(np.abs(gray[i].astype('int16')-gray[i-1])) for i in range(length)])
runs=np.split(np.where(motion<.055)[0],np.where(np.diff(np.where(motion<.055)[0])>1)[0]+1)
data=mp4.read_bytes()
checks=dict(sha256=hashlib.sha256(data).hexdigest(),size=len(data),full_decode='PASS',frames=len(gray),
    faststart=data.find(b'moov')<data.find(b'mdat'),loudness=loud,
    black_frames=int((gray.mean(axis=(1,2))<5).sum()),seam_mad=motion[0],
    seam_neighbors=motion[[-2,-1,1,2]].tolist(),
    still_intervals_0_25s=[[int(r[0]),int(r[-1])] for r in runs if len(r)>=15])
print(checks)
write('checks.json',checks)
def sheet(stem,frames,w,n):
    expr='+'.join(f'eq(n,{i})' for i in frames)
    ff('-i',mp4,'-vf',f"select='{expr}',scale={w}:-2,tile={n}x{(len(frames)+n-1)//n}",'-frames:v',1,'-q:v',2,qa/(stem+'.jpg'))
sheet('contact',[round(s*60) for s in (1.7,3.7,5.6,8.2,11.8,13.2,16.9,19.4,22.3,26.4,29.1,31.4,34,35.5,38.5,41.7,44.9,47.3,49.6,50.9,52.4,53.6,56,59.85)],400,4)
sheet('cuts',[0]+[i for r in edl[1:] for i in (r['at']-1,r['at'])]+[length-1],320,4)
sheet('motion',[*range(149,155),*range(780,786),*range(1624,1630),*range(3050,3056),*range(3160,3166)],240,6)
for name,sec in [('thumbnail',56),('first',0),('last',(length-1)/60),('promise',42),('cards',5.6)]:
    ff('-ss',f'{sec:.7f}','-i',mp4,'-frames:v',1,'-q:v',1,qa/(name+'.jpg'))
assert checks['faststart'] and float(loud['input_tp'])<=-1 and -17<float(loud['input_i'])<-15

