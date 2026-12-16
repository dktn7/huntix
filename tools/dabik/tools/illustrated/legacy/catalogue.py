"""Index tracked Legacy art and local project source art, excluding exports and caches."""
import csv, hashlib, pathlib, subprocess, sys
from collections import Counter
base = pathlib.Path(__file__).resolve().parents[3]
out = base / 'docs/dabik/legacy-polish/artwork.csv'
images = {'.png','.jpeg','.jpg','.gif','.svg','.webp','.tga','.psd','.aseprite'}
legacy = pathlib.Path(sys.argv[1])
rows = []
def add(origin, name, oid, size):
    path = pathlib.PurePosixPath(name)
    if path.suffix.lower() in images:
        rows.append((origin,str(path.parent),path.name,size,oid))
for item in subprocess.check_output(['git','-C',str(legacy),'ls-tree','-rz','b02d573']).decode().split('\0'):
    if not item: continue
    header, name = item.split('\t',1)
    _,_,oid = header.split()
    add('Legacy b02d573',name,oid,'')
for root in ('art','tools'):
    for path in (base/root).rglob('*'):
        if path.suffix.lower() not in images or {'node_modules','dist','.godot','__pycache__'}.intersection(path.parts): continue
        data = path.read_bytes()
        add('Godot project',path.relative_to(base).as_posix(),hashlib.sha1(b'blob %d\0'%len(data)+data).hexdigest(),len(data))
counts = Counter(r[-1] for r in rows)
with out.open('w',newline='',encoding='utf-8') as handle:
    writer=csv.writer(handle,lineterminator="\n")
    writer.writerow(['Collection','Directory','File','Bytes','Git blob ID','Copies across collections'])
    for row in sorted(rows):
        writer.writerow((*row,counts[row[-1]]))
print(Counter(r[0] for r in rows),len(counts),'distinct blobs')
