
import subprocess,sys
from PIL import Image
S='D:/AI-Workspace/screenshots/RollCall/v05/'; n=sys.argv[1:] or 'room next lounge bath games net corridor court fever awake dawn lobby'.split()
a=[]
P={q: q if '_' in q else 'eve_'+q for q in n}
for q in n: a+= [P[q],S+P[q]+'.png']
r=subprocess.run(['python','tools/dev/sbx.py','t4','--timeout','170','--','--resolution','1280x720','--audio-driver','Dummy','-s','res://tests/view_shot.gd','++']+a,capture_output=True,text=True,encoding='utf-8',errors='replace')
print([l for l in r.stdout.splitlines() if 'rror' in l][:8])
for k in range(0,len(n),6):
    im=Image.new('RGB',(1920,1620))
    for i,q in enumerate(n[k:k+6]): im.paste(Image.open(S+P[q]+'.png').convert('RGB').resize((960,540)),((i%2)*960,(i//2)*540))
    im.save(S+f'sheet{k//6}.png')
