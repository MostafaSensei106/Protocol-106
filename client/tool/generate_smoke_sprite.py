"""Generate an absorbing smoke sprite with genuine alpha, independent of art assets."""
import math, struct, zlib
from pathlib import Path
size=128
rows=[]
for y in range(size):
 row=bytearray([0])
 for x in range(size):
  px=(x+.5)/size*2-1;py=(y+.5)/size*2-1
  radius=math.hypot(px,py)
  noise=.78+.10*math.sin(px*19+math.sin(py*13))+.08*math.sin(py*27+px*12)
  alpha=round(max(0,1-radius)**1.4*noise*255)
  row.extend((255,255,255,alpha))
 rows.append(row)
def chunk(tag,data):return struct.pack('>I',len(data))+tag+data+struct.pack('>I',zlib.crc32(tag+data)&0xffffffff)
path=Path(__file__).resolve().parents[1]/'assets/resources/particles/smoke_volume.png'
path.write_bytes(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',size,size,8,6,0,0,0))+chunk(b'IDAT',zlib.compress(b''.join(rows)))+chunk(b'IEND',b''))
