"""Fetch the selected round and killstreak voice recordings, with provenance."""
import hashlib
import json
import subprocess
import wave
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
FILES = {
 'announcer_first_blood': ('https://opengameart.org/sites/default/files/08._first_blood.wav', 'VoiceBosch', 'CC-BY-SA-4.0'),
 'announcer_double_kill': ('https://opengameart.org/sites/default/files/03._double_kill.wav', 'VoiceBosch', 'CC-BY-SA-4.0'),
 'announcer_triple_kill': ('https://opengameart.org/sites/default/files/04._triple_kill.wav', 'VoiceBosch', 'CC-BY-SA-4.0'),
 'announcer_multi_kill': ('https://opengameart.org/sites/default/files/02._rampage.wav', 'VoiceBosch', 'CC-BY-SA-4.0'),
 'announcer_dominating': ('https://opengameart.org/sites/default/files/05._dominating.wav', 'VoiceBosch', 'CC-BY-SA-4.0'),
 'announcer_unstoppable': ('https://opengameart.org/sites/default/files/06._unstoppable.wav', 'VoiceBosch', 'CC-BY-SA-4.0'),
 'announcer_headshot': ('https://opengameart.org/sites/default/files/09._headshot.wav', 'VoiceBosch', 'CC-BY-SA-4.0'),
 'announcer_killshot': ('https://opengameart.org/sites/default/files/10._killshot.wav', 'VoiceBosch', 'CC-BY-SA-4.0'),
 'announcer_precision_kill': ('https://opengameart.org/sites/default/files/16._precision_kill.wav', 'VoiceBosch', 'CC-BY-SA-4.0'),
 'announcer_enemy_eliminated': ('https://opengameart.org/sites/default/files/18._enemy_eliminated.wav', 'VoiceBosch', 'CC-BY-SA-4.0'),
 'announcer_tango_down': ('https://opengameart.org/sites/default/files/21._tango_down.wav', 'VoiceBosch', 'CC-BY-SA-4.0'),
 'announcer_annihilation': ('https://opengameart.org/sites/default/files/24._annihilation.wav', 'VoiceBosch', 'CC-BY-SA-4.0'),
 'announcer_eradication': ('https://opengameart.org/sites/default/files/26._eradication.wav', 'VoiceBosch', 'CC-BY-SA-4.0'),
 'announcer_round_winner': ('https://opengameart.org/sites/default/files/19._round_winner.wav', 'VoiceBosch', 'CC-BY-SA-4.0'),
 'announcer_mission_failed': ('https://opengameart.org/sites/default/files/20._mission_failed.wav', 'VoiceBosch', 'CC-BY-SA-4.0'),
 'terrorists_win': ('https://raw.githubusercontent.com/sourcesounds/cstrike/master/sound/radio/terwin.wav', 'Valve', 'Proprietary; no redistribution licence supplied by mirror'),
 'counter_terrorists_win': ('https://raw.githubusercontent.com/sourcesounds/cstrike/master/sound/radio/ctwin.wav', 'Valve', 'Proprietary; no redistribution licence supplied by mirror'),
}

def main():
 records = []
 for name,(url,author,licence) in FILES.items():
  path = ROOT/'assets/resources/audio/source'/f'{name}.wav'
  if not path.exists(): subprocess.run(['curl','-fsSL','--retry','3',url,'-o',str(path)],check=True)
  data=path.read_bytes()
  with wave.open(str(path)) as sound:
   duration = sound.getnframes()/sound.getframerate()
  records.append(dict(name=name,url=url,author=author,license=licence,sha256=hashlib.sha256(data).hexdigest(),bytes=len(data),durationSeconds=duration,modifications='None; original recording'))
 (ROOT/'assets/resources/licenses/announcer-sources.json').write_text(json.dumps(records,indent=2)+'\n')
 print('Recorded',len(records),'voice files')
if __name__=='__main__': main()
