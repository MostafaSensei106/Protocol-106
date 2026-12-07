"""Download the checked-in CC0 Poly Haven maps and verify source checksums."""
import concurrent.futures
import hashlib
import json
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[1]
DEST = ROOT / 'assets/resources/materials'
MATERIALS = [('concrete_floor_02','2k'),('painted_plaster_wall','1k'),('blue_metal_plate','1k'),('plywood','1k'),('gravelly_sand','1k'),('brown_mud_03','1k')]

def fetch(material):
    asset, resolution = material
    metadata = subprocess.check_output(['curl','-fsSL',f'https://api.polyhaven.com/files/{asset}'])
    files = json.loads(metadata)
    out = DEST / asset
    out.mkdir(parents=True,exist_ok=True)
    records = []
    for channel, name in [('Diffuse','albedo'),('nor_gl','normal'),('arm','arm')]:
        source = files[channel][resolution]['jpg']
        path = out / f'{name}.jpg'
        if not path.exists() or hashlib.md5(path.read_bytes()).hexdigest()!=source['md5']:
            subprocess.run(['curl','-fsSL','--retry','2',source['url'],'-o',str(path)],check=True)
        data = path.read_bytes()
        if hashlib.md5(data).hexdigest()!=source['md5']:
            raise RuntimeError(f'Checksum mismatch: {path}')
        records.append({'path':str(path.relative_to(ROOT)), 'source':source['url'], 'sha256':hashlib.sha256(data).hexdigest(), 'bytes':len(data)})
    return {'id':asset,'resolution':resolution,'license':'CC0-1.0','page':f'https://polyhaven.com/a/{asset}','maps':records}

if __name__ == '__main__':
    DEST.mkdir(parents=True,exist_ok=True)
    with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
        results = list(pool.map(fetch,MATERIALS))
    (DEST/'sources.json').write_text(json.dumps(results,indent=2)+'\n')
    print(f'Imported {len(results)} materials, {sum(f["bytes"] for m in results for f in m["maps"]):,} bytes')
