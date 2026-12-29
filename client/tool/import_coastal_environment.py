"""Import the CC0 coastal sky and non-musical ambient effects; requires ffmpeg."""
from array import array
import argparse
import hashlib
import json
from pathlib import Path
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
SOURCES = [
    ('p106-coast-sky-original.jpg', 'coastal_sky.jpg',
     'https://dl.polyhaven.org/file/ph-assets/HDRIs/extra/Tonemapped%20JPG/kloofendal_48d_partly_cloudy_puresky.jpg',
     'https://polyhaven.com/a/kloofendal_48d_partly_cloudy_puresky', 'Greg Zaal / Jarod Guest'),
    ('p106-coastal-wind.wav', 'coastal_wind.ogg',
     'https://opengameart.org/sites/default/files/wind1.wav',
     'https://opengameart.org/content/wind1', 'Luke.RUSTLTD'),
    ('p106-ocean-wave.flac', 'coastal_surf.ogg',
     'https://opengameart.org/sites/default/files/wave_01_cc0-18363__jasinski__alkaibeach.flac',
     'https://opengameart.org/content/beach-ocean-waves', 'jasinski (submitted by qubodup)'),
]


def ffmpeg(*args):
    subprocess.run(['ffmpeg', '-hide_banner', '-loglevel', 'error', '-y', *map(str, args)], check=True)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--source-dir', type=Path, help='Reuse already downloaded source files')
    args = parser.parse_args()
    output = ROOT / 'assets/resources/environment'
    output.mkdir(parents=True, exist_ok=True)
    records = []
    with tempfile.TemporaryDirectory(prefix='p106-coastal-') as temporary:
        work = Path(temporary)
        for original, runtime, url, page, author in SOURCES:
            source = (args.source_dir or work) / original
            if not source.exists():
                subprocess.run(['curl', '-fsSL', '--retry', '3', url, '-o', str(source)], check=True)
            target = output / runtime
            if runtime.endswith('.jpg'):
                expected = '3f2b19fa9c14943b34e5d4f480ba13ba'
                if hashlib.md5(source.read_bytes()).hexdigest() != expected:
                    raise RuntimeError('Sky source differs from the Poly Haven source manifest')
                ffmpeg('-i', source, '-vf', 'scale=2048:1024', '-q:v', '3', target)
                edit = 'Resized original tonemapped panorama to 2048x1024 JPEG.'
            elif runtime == 'coastal_wind.ogg':
                ffmpeg('-i', source, '-ar', 44100, '-ac', 1, '-c:a', 'libvorbis', '-q:a', 4, target)
                edit = 'Original synthesized wind effect, converted to mono 44.1 kHz Vorbis.'
            else:
                pcm = work / 'surf.f32'
                ffmpeg('-i', source, '-ar', 44100, '-ac', 1, '-f', 'f32le', pcm)
                samples = array('f')
                samples.frombytes(pcm.read_bytes())
                fade = min(44100, len(samples) // 4)
                loop = samples[fade:]
                for i in range(fade):
                    t = i / fade
                    loop[len(loop) - fade + i] = samples[len(samples) - fade + i] * (1 - t) + samples[i] * t
                pcm.write_bytes(loop.tobytes())
                ffmpeg('-f', 'f32le', '-ar', 44100, '-ac', 1, '-i', pcm,
                       '-af', 'loudnorm=I=-18:TP=-2:LRA=7', '-c:a', 'libvorbis', '-q:a', 4, target)
                edit = 'Recorded surf, crossfaded tail to head for looping; mono 44.1 kHz Vorbis, normalized to -18 LUFS / -2 dBTP.'
            records.append({'path': str(target.relative_to(ROOT)), 'source': url,
                'page': page, 'author': author, 'license': 'CC0-1.0', 'preparation': edit,
                'source_sha256': hashlib.sha256(source.read_bytes()).hexdigest(),
                'sha256': hashlib.sha256(target.read_bytes()).hexdigest(), 'bytes': target.stat().st_size})
    (output / 'sources.json').write_text(json.dumps(records, indent=2) + '\n')


if __name__ == '__main__':
    main()
