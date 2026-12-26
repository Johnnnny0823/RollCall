import os,subprocess,sys
from PIL import Image
d='D:/AI-Workspace/screenshots/RollCall/v05/ui2/'
r=subprocess.run(['python','tools/dev/sbx.py','t4','--no-import','--timeout','170','--','--resolution','1280x720','--audio-driver','Dummy','-s','res://tests/ui_shot.gd','++',d[:-1],sys.argv[1]],capture_output=True,text=True,encoding='utf-8',errors='replace')
print([l for l in r.stdout.splitlines() if 'rror' in l][:5])
f=[d+n+'_720.png' for n in sys.argv[2].split(',')]; f=[q for q in f if os.path.exists(q)]
im=Image.new('RGB',(1920,540*((len(f)+1)//2)))
for i,q in enumerate(f): im.paste(Image.open(q).convert('RGB').resize((960,540)),((i%2)*960,(i//2)*540))
im.save('D:/AI-Workspace/screenshots/RollCall/v05/_ui2.png'); print(len(f))
