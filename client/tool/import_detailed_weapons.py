"""Fetch individually credited CC BY first-person rigs, with source checksums."""
import concurrent.futures
import hashlib
import json
from pathlib import Path
import struct
import subprocess
ROOT=Path(__file__).resolve().parents[1]
BASE='https://raw.githubusercontent.com/cktang88/3d-fps/main/public/assets/models/fp/'
ARTISTS={
 'm4a1':('Firewarden','https://sketchfab.com/3d-models/m4a1-40d8ef818c7549a896371cbb1f64fec6'),
 'scarl':('Hitansh_3DArtist','https://sketchfab.com/3d-models/fn-scar-l-assault-rifle-ea1823de59684fd596d9f6726382f948'),
 'mp5a5':('Rotuma','https://sketchfab.com/3d-models/mp5-submachine-gun-a73b61932a0e4eecb5db5c63c158aa24'),
 'm1911':('egorbelous','https://sketchfab.com/3d-models/m1911-pistol-80a0b8a6c4314da4a7b3a7cfe6cec1d4'),
 'shotgun':('ccransh / tris09','https://sketchfab.com/3d-models/fps-arms-remington-shotgun-e68ef617fe8a48cca8610d016ffd5881'),
 'm24':('Naudaff3D','https://sketchfab.com/3d-models/m24-bounty-hunter-sniper-rifle-d40e74e2259549f5b025807163f1028c'),
}
def fetch(item):
 name,(artist,page)=item
 file=ROOT/'assets/resources/models'/('fp_'+name+'.glb')
 if not file.exists():subprocess.run(['curl','-fsSL','--retry','3',BASE+name+'.glb','-o',str(file)],check=True)
 data=file.read_bytes();size=struct.unpack_from('<I',data,12)[0];document=json.loads(data[20:20+size])
 profile=next(json.loads(node['extras']['fp']) for node in document['nodes'] if 'fp' in node.get('extras',{}))
 record={'id':name,'file':str(file.relative_to(ROOT)),'url':BASE+name+'.glb',
  'artist':artist,'original':page,'license':'CC-BY-4.0','sha256':hashlib.sha256(data).hexdigest(),
  'arms':'DJMaesen / ccransh, CC-BY-4.0; see THIRD_PARTY_ASSETS.md', 'profile':profile}
 print('Imported',name,len(data),flush=True)
 return record
if __name__=='__main__':
 with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:records=list(pool.map(fetch,ARTISTS.items()))
 (ROOT/'assets/resources/detailed_weapons.json').write_text(json.dumps(records,indent=2)+'\n')
 from embed_weapon_textures import embed
 for item in records: embed(ROOT/item['file'])
