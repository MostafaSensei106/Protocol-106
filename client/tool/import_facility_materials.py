"""Fetch the warehouse's photo-based CC0 PBR sets from Poly Haven."""
import hashlib
import json
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[1]
MATERIALS = [
    ('concrete_wall_009', '2k'), ('metal_plate', '1k'), ('rock_face', '1k'),
    ('asphalt_02', '1k'), ('corrugated_iron', '1k'),
    ('painted_metal_shutter', '1k'), ('rusty_metal_02', '1k'),
    ('wooden_planks', '1k'), ('factory_brick', '1k'), ('rubber_tiles', '1k'),
    ('snow_02', '1k'),
]


def fetch(url, destination):
    subprocess.run(['curl', '-fsSL', '--retry', '3', url, '-o', str(destination)], check=True)


def main():
    records = []
    for name, resolution in MATERIALS:
        directory = ROOT / 'assets/resources/materials' / name
        directory.mkdir(parents=True, exist_ok=True)
        metadata = directory / 'source-files.json'
        fetch(f'https://api.polyhaven.com/files/{name}', metadata)
        files = json.loads(metadata.read_text())
        maps = []
        for source_channel, channel in [('Diffuse', 'albedo'), ('nor_gl', 'normal'), ('arm', 'arm')]:
            source = files[source_channel][resolution]['jpg']
            target = directory / f'{channel}.jpg'
            if not target.exists() or hashlib.md5(target.read_bytes()).hexdigest() != source['md5']:
                fetch(source['url'], target)
            data = target.read_bytes()
            if hashlib.md5(data).hexdigest() != source['md5']:
                raise RuntimeError(f'Source checksum mismatch: {target}')
            maps.append({'path': str(target.relative_to(ROOT)), 'source': source['url'],
                         'sha256': hashlib.sha256(data).hexdigest(), 'bytes': len(data)})
        records.append({'id': name, 'resolution': resolution, 'license': 'CC0-1.0',
                        'page': f'https://polyhaven.com/a/{name}', 'maps': maps})
        print(f'Imported {name} ({resolution})', flush=True)
    (ROOT / 'assets/resources/materials/facility_sources.json').write_text(json.dumps(records, indent=2) + '\n')


if __name__ == '__main__':
    main()
