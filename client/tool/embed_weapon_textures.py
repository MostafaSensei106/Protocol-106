"""Make the downloaded GLBs self-contained: embed referenced arm textures."""
import hashlib
import json
from pathlib import Path
import struct
import subprocess
ROOT=Path(__file__).resolve().parents[1]
BASE='https://raw.githubusercontent.com/cktang88/3d-fps/main/public/assets/models/fp/'
SOURCES=ROOT/'third_party/sources/detailed_weapons'

def embed(path):
 data=path.read_bytes();length=struct.unpack_from('<I',data,12)[0]
 doc=json.loads(data[20:20+length]);binary=bytearray(data[28+length:])
 records=[]
 for image in doc.get('images',[]):
  relative=image.get('uri')
  if relative is None or relative.startswith('data:'):continue
  source=SOURCES/relative
  source.parent.mkdir(parents=True,exist_ok=True)
  if not source.exists():
   subprocess.run(['curl','-fsSL','--retry','3',BASE+relative,'-o',str(source)],check=True)
  blob=source.read_bytes();binary.extend(b'\0'*((-len(binary))%4))
  offset=len(binary);binary.extend(blob)
  image.pop('uri');image['mimeType']='image/webp';image['bufferView']=len(doc['bufferViews'])
  doc['bufferViews'].append({'buffer':0,'byteOffset':offset,'byteLength':len(blob)})
  records.append({'file':str(source.relative_to(ROOT)),'url':BASE+relative,'sha256':hashlib.sha256(blob).hexdigest()})
 if records:
  binary.extend(b'\0'*((-len(binary))%4));doc['buffers'][0]['byteLength']=len(binary)
  payload=json.dumps(doc,separators=(',',':')).encode();payload+=b' '*((-len(payload))%4)
  total=12+8+len(payload)+8+len(binary)
  path.write_bytes(struct.pack('<4sII',b'glTF',2,total)+struct.pack('<I4s',len(payload),b'JSON')+payload+struct.pack('<I4s',len(binary),b'BIN\0')+binary)
  print('Embedded',path.name,len(records),'textures')
 return records
if __name__=='__main__':
 records=[]
 for path in (ROOT/'assets/resources/models').glob('fp_*.glb'):records.extend(embed(path))
 SOURCES.mkdir(parents=True,exist_ok=True)
 if records:(SOURCES/'texture_sources.json').write_text(json.dumps(records,indent=2)+'\n')
 meta=ROOT/'assets/resources/detailed_weapons.json'
 items=json.loads(meta.read_text())
 for item in items:
  item['runtime_sha256']=hashlib.sha256((ROOT/item['file']).read_bytes()).hexdigest()
  item['preparation']='External arm base-color and normal maps embedded; metric scale and native handedness preserved at runtime.'
 meta.write_text(json.dumps(items,indent=2)+'\n')
