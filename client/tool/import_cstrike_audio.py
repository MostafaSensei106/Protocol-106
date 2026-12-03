"""Import the user-selected Source sound recordings without altering samples."""
import concurrent.futures
import hashlib
import json
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[1]
BASE = 'https://raw.githubusercontent.com/sourcesounds/cstrike/master/sound/'
FILES = {
 'grenade_throw': 'weapons/pinpull.wav',
 'grenade_bounce': 'weapons/flashbang/grenade_hit1.wav',
 'flashbang': 'weapons/flashbang/flashbang_explode1.wav',
 'smoke': 'weapons/smokegrenade/sg_explode.wav',
 'ak47_fire': 'weapons/ak47/ak47-1.wav',
 'ak47_out': 'weapons/ak47/ak47_clipout.wav',
 'ak47_in': 'weapons/ak47/ak47_clipin.wav',
 'ak47_bolt': 'weapons/ak47/ak47_boltpull.wav',
 'm4_fire': 'weapons/m4a1/m4a1_unsil-1.wav',
 'm4_out': 'weapons/m4a1/m4a1_clipout.wav',
 'm4_in': 'weapons/m4a1/m4a1_clipin.wav',
 'm4_bolt': 'weapons/m4a1/m4a1_boltpull.wav',
 'pistol_fire': 'weapons/usp/usp_unsil-1.wav',
 'pistol_out': 'weapons/usp/usp_clipout.wav',
 'pistol_in': 'weapons/usp/usp_clipin.wav',
 'pistol_bolt': 'weapons/usp/usp_slideback.wav',
 'mp5_fire': 'weapons/mp5navy/mp5-1.wav',
 'mp5_out': 'weapons/mp5navy/mp5_clipout.wav',
 'mp5_in': 'weapons/mp5navy/mp5_clipin.wav',
 'mp5_bolt': 'weapons/mp5navy/mp5_slideback.wav',
 'p90_fire': 'weapons/p90/p90-1.wav',
 'p90_out': 'weapons/p90/p90_clipout.wav',
 'p90_in': 'weapons/p90/p90_clipin.wav',
 'p90_bolt': 'weapons/p90/p90_boltpull.wav',
 'shotgun_fire': 'weapons/m3/m3-1.wav',
 'shotgun_shell': 'weapons/m3/m3_insertshell.wav',
 'shotgun_pump': 'weapons/m3/m3_pump.wav',
 'scout_fire': 'weapons/scout/scout_fire-1.wav',
 'scout_out': 'weapons/scout/scout_clipout.wav',
 'scout_in': 'weapons/scout/scout_clipin.wav',
 'scout_bolt': 'weapons/scout/scout_bolt.wav',
 'ui_click': 'ui/buttonclick.wav',
 'ui_release': 'ui/buttonclickrelease.wav',
 'ui_hover': 'ui/buttonrollover.wav',
 'equip': 'weapons/m4a1/m4a1_deploy.wav',
 'empty': 'weapons/clipempty_rifle.wav',
 'zoom': 'weapons/zoom.wav',
 'step': 'player/footsteps/grass1.wav',
 'step2': 'player/footsteps/grass2.wav',
 'hit': 'player/kevlar1.wav',
 'kill': 'buttons/blip2.wav',
}

def fetch(entry):
 name, relative = entry
 path = ROOT / 'assets/resources/audio/source' / (name + '.wav')
 path.parent.mkdir(parents=True, exist_ok=True)
 if not path.exists():
  subprocess.run(['curl','-fsSL','--retry','3',BASE+relative,'-o',str(path)],check=True)
 data=path.read_bytes()
 if data[:4]!=b'RIFF': raise ValueError(str(path))
 return {'name':name,'file':str(path.relative_to(ROOT)), 'url':BASE+relative,
         'sha256':hashlib.sha256(data).hexdigest(),'bytes':len(data)}

if __name__=='__main__':
 with concurrent.futures.ThreadPoolExecutor(max_workers=5) as pool:
  records=list(pool.map(fetch, FILES.items()))
 (ROOT/'assets/resources/audio/source/sources.json').write_text(json.dumps(records,indent=2)+'\n')
 print('Imported',len(records),'original WAV files.')
