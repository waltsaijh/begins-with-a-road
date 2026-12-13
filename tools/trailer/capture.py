"""Isolated Movie Maker driver. Run from anywhere after importing the game."""
from pathlib import Path
import sys, subprocess as sp, os, shutil, json, hashlib
HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
OUT = ROOT/'build/trailer'
STAGE = OUT/'stage'
GODOT = os.getenv('GODOT') or shutil.which('godot') or r'C:\tools\Godot.exe'
for d in ('profile','raw','edit','review','final'):
    (OUT/d).mkdir(exist_ok=True,parents=True)
(OUT/'.gdignore').touch()
os.environ['APPDATA'] = str(OUT/'profile')
def setup():
    for d in ('scripts','scenes','assets','bin','.godot/imported'):
        shutil.copytree(ROOT/d,STAGE/d,dirs_exist_ok=True)
    for f in ['road_graph.gdextension','road_graph.gdextension.uid','icon.svg','icon.svg.import',
              '.godot/global_script_class_cache.cfg','.godot/uid_cache.bin','.godot/extension_list.cfg']:
        shutil.copy2(ROOT/f,STAGE/f)
    cfg=(ROOT/'project.godot').read_text('utf8').replace('width_override=1280','width_override=1920').replace('height_override=800','height_override=1080')
    (STAGE/'project.godot').write_text(cfg+'\n[editor]\nmovie_writer/mjpeg_quality=0.96\n','utf8')
def record(take, label):
    if take not in ('scout','lookroad','road','charge','dawn','fork','army','siege','home'):
        raise ValueError('Unknown scenario')
    if not label.replace('_','').replace('-','').isalnum():
        raise ValueError('Use a simple file stem for each take')
    for f in HERE.glob('*.gd'): shutil.copy2(f,STAGE/f.name)
    shutil.copy2(HERE/'shoot.tscn',STAGE)
    dst=OUT/'raw'/label
    cmd=[GODOT,'--path',str(STAGE),'--resolution','1920x1080','--position','0,0','--fixed-fps','60']
    if take=='scout': cmd+=['--headless']
    elif take.startswith('look'): cmd+=['--audio-driver','Dummy']
    else:
        if dst.with_suffix('.avi').exists(): raise FileExistsError('Choose another take label')
        cmd+=['--write-movie',str(dst.with_suffix('.avi'))]
    cmd+=['res://shoot.tscn','--',take,'--balance-seed=23']
    git=lambda *args:sp.check_output(['git',*args],cwd=ROOT).decode().strip()
    meta=dict(command=cmd,commit=git('rev-parse','HEAD'),branch=git('branch','--show-current'),
              frontier=hashlib.sha256((STAGE/'assets/data/levels/frontier.tres').read_bytes()).hexdigest())
    dst.with_suffix('.json').write_text(json.dumps(meta,indent=2),'utf8')
    with dst.with_suffix('.log').open('wb') as log:
        sp.run(cmd,stdout=log,stderr=sp.STDOUT,check=True,timeout=480)
    logtext=dst.with_suffix('.log').read_text('utf8',errors='replace')
    if 'SCRIPT ERROR' in logtext or 'REJECT ' in logtext or ('--write-movie' in cmd and 'Done recording movie' not in logtext):
        raise RuntimeError('Review '+str(dst.with_suffix('.log')))
    print('Finished', label)
if __name__=='__main__':
    if sys.argv[1]=='setup': setup()
    elif sys.argv[1]=='all':
        for take in ('home','road','charge','dawn','fork','army','siege'):
            record(take,'siegeB' if take=='siege' else take)
    else: record(sys.argv[1],sys.argv[2] if len(sys.argv)>2 else sys.argv[1])
