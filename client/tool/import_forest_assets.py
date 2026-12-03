"""Download CC0 Poly Haven sources, validating published MD5s before use."""
import concurrent.futures
import hashlib
import json
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[1]
SOURCES = ROOT / 'third_party' / 'sources' / 'forest'

def metadata(asset):
    return json.loads(subprocess.check_output(['curl', '-fsSL', '--retry', '3', 'https://api.polyhaven.com/files/' + asset]))

def download(item):
    path, spec = item
    path.parent.mkdir(parents=True, exist_ok=True)
    if path.exists() and hashlib.md5(path.read_bytes()).hexdigest() == spec['md5']:
        return
    data = subprocess.check_output(['curl', '-fsSL', '--retry', '3', spec['url']])
    if hashlib.md5(data).hexdigest() != spec['md5']:
        raise ValueError('Checksum mismatch: ' + spec['url'])
    path.write_bytes(data)
    print(str(path.relative_to(ROOT)), len(data), flush=True)

def main():
    files = []
    records = []
    for asset in ['tree_small_02', 'fern_02', 'grass_medium_01']:
        spec = metadata(asset)['gltf']['1k']['gltf']
        if any(v['size'] > 150_000_000 for v in spec['include'].values()):
            raise ValueError('Source exceeds the import size budget: ' + asset)
        folder = SOURCES / asset
        files.append((folder / (asset + '.gltf'), spec))
        files.extend((folder / name, included) for name, included in spec['include'].items()
                     if not (asset == 'tree_small_02' and name.endswith('.bin')))
        records.append({'asset': asset, 'page': 'https://polyhaven.com/a/' + asset, 'license': 'CC0-1.0'})
    for asset, channel in [('tree_small_02', 'leaves_alpha'), ('fern_02', 'Alpha'), ('grass_medium_01', 'Alpha')]:
        data = metadata(asset)
        if channel in data:
            files.append((SOURCES / asset / 'alpha.png', data[channel]['1k']['png']))
    files.append((SOURCES / 'tree_small_02/source.blend', metadata('tree_small_02')['blend']['1k']['blend']))
    material = metadata('forest_floor')
    for target, channel in [('albedo', 'Diffuse'), ('normal', 'nor_gl'), ('arm', 'arm')]:
        files.append((ROOT / 'assets/resources/materials/forest_floor' / (target + '.jpg'), material[channel]['1k']['jpg']))
    sky = metadata('kloofendal_48d_partly_cloudy_puresky')['hdri']['2k']['hdr']
    files.append((ROOT / 'assets/resources/forest_sky.hdr', sky))
    with concurrent.futures.ThreadPoolExecutor(max_workers=5) as pool:
        list(pool.map(download, files))
    records.extend({'file': str(path.relative_to(ROOT)), 'url': spec['url'], 'sha256': hashlib.sha256(path.read_bytes()).hexdigest()} for path, spec in files)
    (SOURCES / 'sources.json').write_text(json.dumps(records, indent=2) + '\n')

if __name__ == '__main__':
    main()
