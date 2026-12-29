"""Run with Python 3.12 from the project root. Export a clean release tree."""
from pathlib import Path
import shutil
import subprocess
import struct

project = Path(__file__).resolve().parents[2]
work = Path(__file__).resolve().parent / '.build'
work.mkdir(exist_ok=True)
game = work / 'game'
game.mkdir(exist_ok=True)
godot = project / '.engine/Godot_v4.4.1-stable_win64_console.exe'

def run(name, folder, *args):
    result = subprocess.run([godot, '--headless','--log-file',work/(name+'.log'), '--path',folder,*args],
                            cwd=folder, capture_output=True,timeout=100)
    log=(result.stdout+result.stderr).decode('utf8','replace')
    print(name,result.returncode,log[-500:])
    if result.returncode or 'ERROR:' in log:
        raise SystemExit('Check '+name+'.log')

for f in project.iterdir():
    if f.suffix in ('.gd','.tscn','.uid') and not f.name.startswith('test.'):
        shutil.copy2(f,game/f.name)
for folder in ['art','npc','combat','social']:
    (game/folder).mkdir(exist_ok=True)
    for f in (project/folder).iterdir():
        if f.suffix in ('.png','.import','.gd','.uid','.tres','.json','.gdshader'):
            shutil.copy2(f,game/folder/f.name)
cfg=(project/'project.godot').read_text(encoding='utf-8-sig')
cfg=cfg.replace('[application]', '[application]\nconfig/version="1.1.0"\nconfig/icon="res://art/lazy_portrait.png"')
(game/'project.godot').write_text(cfg,encoding='utf8')
(game/'export_presets.cfg').write_text('''[preset.0]
name="Windows"
platform="Windows Desktop"
runnable=true
export_filter="all_resources"
include_filter="social/lines.json,combat/traits.json"
exclude_filter=""
export_path="../301格斗.exe"
script_export_mode=2

[preset.0.options]
binary_format/architecture="x86_64"
binary_format/embed_pck=false
application/modify_resources=false
codesign/enable=false
debug/export_console_wrapper=0
application/file_version="1.1.0.0"
application/product_version="1.1.0.0"
application/product_name="301格斗"
''',encoding='utf8')
run('licenses',project,'--script','tools/packaging/licenses.gd')
run('import',game,'--import')
run('export',game,'--export-release','Windows',work/'301格斗.exe')
png=(project/'art/lazy_portrait.png').read_bytes()
w,h=struct.unpack('>2I',png[16:24])
(work/'Dorm301.ico').write_bytes(struct.pack('<HHHBBBBHHII',0,1,1,w,h,0,0,1,32,len(png),22)+png)
for name in ('301格斗.exe','301格斗.pck','Notices.txt','Dorm301.ico'):
    print(name,(work/name).stat().st_size)
