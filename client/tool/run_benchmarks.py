"""Run the native profile benchmark and preserve reproducible evidence."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import platform
import statistics
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
SCENARIOS = ['minimal', 'stationary', 'route', 'no_shadows', 'frozen_sky', 'no_hud', 'effects']


def command(args):
    try:
        result = subprocess.run(args, cwd=ROOT, text=True, capture_output=True, timeout=15)
        return result.stdout.strip() if result.returncode == 0 else None
    except (OSError, subprocess.TimeoutExpired):
        return None


def fingerprint():
    digest = hashlib.sha256()
    files = command(['git', 'ls-files', '--cached', '--others', '--exclude-standard', '--',
                     'lib', 'tool', 'hook', 'linux', 'assets/shaders', 'pubspec.yaml', 'pubspec.lock']) or ''
    for name in sorted(set(files.splitlines())):
        path = ROOT / name
        if path.is_file():
            digest.update(name.encode())
            digest.update(path.read_bytes())
    return digest.hexdigest()


def summarize(directory):
    grouped = {}
    for path in sorted(directory.glob('*-run*.json')):
        result = json.loads(path.read_text())
        grouped.setdefault(result['scenario'], []).append(result)
    summary = {'schemaVersion': 1, 'aggregation': 'median of run medians/p95/p99; individual runs retained', 'scenarios': {}}
    for name, runs in grouped.items():
        summary['scenarios'][name] = {
            'runs': len(runs), 'sourceSha256': sorted(set(r['metadata']['sourceSha256'] for r in runs)),
            'metrics': {metric: {
                percentile: statistics.median(r['metrics'][metric][percentile] for r in runs)
                for percentile in ['median', 'p95', 'p99', 'max']
            } for metric, value in runs[0]['metrics'].items() if isinstance(value, dict)},
            'droppedSimulationMs': [r['droppedSimulationMs'] for r in runs],
            'processRssBytes': [r['processRssBytes'] for r in runs],
        }
    (directory / 'summary.json').write_text(json.dumps(summary, indent=2) + '\n')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--executable', default='build/linux/x64/profile/bundle/protocol106_client')
    parser.add_argument('--output', type=Path, default=Path('/tmp/protocol106-benchmark'))
    parser.add_argument('--scenarios', nargs='+', choices=SCENARIOS + ['smoke'], default=SCENARIOS)
    parser.add_argument('--repetitions', type=int, default=3)
    parser.add_argument('--warmup', type=float, default=10)
    parser.add_argument('--seconds', type=float, default=60)
    parser.add_argument('--allow-debug', action='store_true', help='smoke checks only; never a performance baseline')
    args = parser.parse_args()
    if args.repetitions < 1 or args.warmup <= 0 or args.seconds <= 0:
        parser.error('repetitions, warmup and seconds must be positive')
    output = args.output.resolve()
    output.mkdir(parents=True, exist_ok=True)
    executable = (ROOT / args.executable).resolve()
    if not executable.is_file():
        parser.error('Build first: flutter build linux --profile -t tool/benchmark.dart')
    metadata = {
        'gitCommit': command(['git', 'rev-parse', 'HEAD']), 'sourceSha256': fingerprint(),
        'os': platform.platform(), 'cpu': platform.processor(),
        'gpuInventory': command(['lspci', '-mm']),
        'nvidia': command(['nvidia-smi', '--query-gpu=name,driver_version,memory.total', '--format=csv,noheader']),
        'flutter': command(['flutter', '--version']),
        'displayServer': os.environ.get('XDG_SESSION_TYPE'),
        'adapterEnvironment': {key: os.environ.get(key) for key in ['DRI_PRIME', '__NV_PRIME_RENDER_OFFLOAD', '__GLX_VENDOR_LIBRARY_NAME']},
    }
    (output / 'machine.json').write_text(json.dumps(metadata, indent=2) + '\n')
    for run in range(1, args.repetitions + 1):
        for scenario in args.scenarios:
            destination = output / f'{scenario}-run{run}.json'
            if destination.exists():
                parser.error(f'Refusing to overwrite evidence: {destination}; use a fresh output folder')
            env = dict(os.environ, P106_BENCHMARK_SCENARIO=scenario,
                       P106_BENCHMARK_SECONDS=str(args.seconds), P106_BENCHMARK_WARMUP=str(args.warmup),
                       P106_BENCHMARK_OUTPUT=str(destination), P106_BENCHMARK_METADATA=json.dumps(metadata),
                       P106_BENCHMARK_CAPTURE='1' if run == 1 and scenario == 'stationary' else '0')
            print(f'{scenario} run {run}/{args.repetitions}', flush=True)
            with destination.with_suffix('.log').open('w') as log:
                try:
                    result = subprocess.run([str(executable)], cwd=ROOT, env=env, stdout=log, stderr=subprocess.STDOUT,
                                            timeout=args.warmup + args.seconds + 240)
                except subprocess.TimeoutExpired:
                    raise SystemExit(f'Benchmark timed out: {destination.with_suffix(".log")}')
            if result.returncode != 0 or not destination.exists():
                raise SystemExit(f'Benchmark failed; inspect {destination.with_suffix(".log")}')
            data = json.loads(destination.read_text())
            if not args.allow_debug and data['buildMode'] != 'profile':
                raise SystemExit('Performance measurements require a profile build')
            if data['settings']['adaptiveQuality']:
                raise SystemExit('Adaptive quality invalidates the fixed-settings baseline')
            if fingerprint() != metadata['sourceSha256']:
                raise SystemExit('Source changed during capture; start a fresh baseline')
            summarize(output)
    print(f'Complete: {output / "summary.json"}', flush=True)


if __name__ == '__main__':
    main()
