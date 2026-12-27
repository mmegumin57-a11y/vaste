#!/bin/bash
# bash tools/shots/run.sh <liste.json> [moteur] : captures + planche. Deux instances en parallèle (SOLO=1 pour mesurer les performances)
D="$(cd "$(dirname "$0")/../.." && pwd)"; . "$D/tools/godot.sh"; S="$(cygpath -m "$D")/build/shots"; mkdir -p "$D/build/shots"; T0=$SECONDS
python - "$1" "$S" ${SOLO:-0} <<'P'
import json,sys
L=json.load(open(sys.argv[1],encoding='utf8'))
for s in L: s['out']=sys.argv[2]+'/'+s['n']+'.png'
json.dump(L,open(sys.argv[2]+'/_list.json','w')); n=len(L) if sys.argv[3]!='0' or len(L)<4 else (len(L)+1)//2
json.dump(L[:n],open(sys.argv[2]+'/_l0.json','w')); json.dump(L[n:],open(sys.argv[2]+'/_l1.json','w'))
P
C="$D/game/.godot/global_script_class_cache.cfg"; if [ -n "$(find "$D/game/scripts" "$D/game/assets" "$D/game/shaders" -newer "$C" -type f \( -name "*.gd" -o -name "*.png" -o -name "*.glb" -o -name "*.wav" -o -name "*.ogg" -o -name "*.import" \) 2>/dev/null | head -1)" ]; then timeout 200 "$G" --headless --path "$(cygpath -w "$D/game")" --import > /tmp/import.log 2>&1; grep -E "SCRIPT ERROR|SHADER ERROR|Parse Error|ERROR: .*(Failed|import)" -A 1 /tmp/import.log | head -16; touch "$C"; if grep -q "SCRIPT ERROR" /tmp/import.log; then echo "ARRET : erreurs de script"; touch -d "2000-01-01" "$C"; exit 1; fi; echo "import $((SECONDS-T0)) s"; fi
shot() { timeout ${T:-100} "$G" --path "$(cygpath -w "$D/game")" ${2:+--rendering-method $2} --audio-driver Dummy --position -4000,100 --disable-vsync --quit-after ${QA:-2500} -- --shots="$S/$1" 2>&1 | grep -v "^$\|^Vulkan\|^Godot Eng\|^OpenGL\|BUG: Unref\|string_name.cpp" | head -${LINES_MAX:-40}; }
shot _l0.json $2 & if [ "$(head -c 3 "$S/_l1.json")" != "[]" ]; then shot _l1.json $2 & fi; wait
python - "$S" ${COLS:-2} <<'P'
import json,sys
from PIL import Image,ImageDraw
d=sys.argv[1]; c=int(sys.argv[2]); L=json.load(open(d+'/_list.json')); w,h=(960,540) if c==2 else (1280,720) if c==1 else (640,360); im=Image.new('RGB',(w*min(c,len(L)),h*((len(L)+c-1)//c)))
for i,s in enumerate(L):
    try: a=Image.open(s['out']).convert('RGB').resize((w,h),Image.LANCZOS)
    except Exception as e: print('manque',s['n'],e); continue
    ImageDraw.Draw(a).text((8,6),s['n'],fill=(255,255,0)); im.paste(a,((i%c)*w,(i//c)*h))
im.save(d+'/_sheet.jpg',quality=90)
P
echo "total $((SECONDS-T0)) s"
