#!/bin/bash
# WIN=1280x720 bash tools/film.sh liste.json [gl_compatibility] : scènes de jeu en mouvement, captures dans build/film + planche
cd "$(dirname "$0")/.."; . tools/godot.sh; P="$(cygpath -w "$PWD/game")"; S="$(cygpath -m "$PWD")/build/film"; mkdir -p build/film; T0=$SECONDS
C=game/.godot/global_script_class_cache.cfg; if [ -n "$(find game/scripts game/assets game/shaders -newer $C -type f 2>/dev/null | head -1)" ]; then timeout 120 "$G" --headless --path "$P" --import > /tmp/imp.log 2>&1; touch $C; E=$(timeout 60 "$G" --headless --path "$P" res://scenes/verif.tscn 2>&1 | grep -E "Parse Error|Compile Error|gd:[0-9]+\)" | head -14); if [ -n "$E" ]; then echo "ERREURS DE SCRIPT"; echo "$E" | cut -c1-240; exit 1; fi; fi
python - "$1" "$S" ${SOLO:-0} <<'P'
import json,sys
L=json.load(open(sys.argv[1],encoding='utf8')); S=sys.argv[2]
for s in L: s['out']=S+'/'+s['n']+'.png'
k=1 if sys.argv[3]!='0' else min(2,len(L)); [json.dump(L[i::k] if i<k else [],open(f'{S}/_l{i}.json','w')) for i in range(2)]; json.dump(L,open(S+'/_list.json','w'))
P
shot() { [ "$(head -c 2 "$S/$1")" = "[]" ] && return; timeout ${T:-100} "$G" --path "$P" ${2:+--rendering-method $2} --audio-driver Dummy --position -4000,100 --disable-vsync --fixed-fps 60 -- --film="$S/$1" 2>&1 | grep -v "^$\|^Vulkan\|^Godot Eng\|^OpenGL\|BUG: Unref\|string_name\|at: " | cut -c1-260 | head -${N:-24}; }
shot _l0.json $2 & shot _l1.json $2 & wait
python - "$S" ${COLS:-2} <<'P'
import json,sys,glob,os
from PIL import Image,ImageDraw
d=sys.argv[1]; c=int(sys.argv[2]); L=json.load(open(d+'/_list.json')); F=[(s['n']+f' {t}s',f"{d}/{s['n']}_{i}.png") for s in L for i,t in enumerate(s.get('t',[3]))]; w,h=(960,540) if c<=2 else (640,360); im=Image.new('RGB',(w*c,h*((len(F)+c-1)//c)))
for i,(n,f) in enumerate(F):
    try: a=Image.open(f).convert('RGB').resize((w,h),Image.LANCZOS)
    except Exception as e: print('manque',n); continue
    ImageDraw.Draw(a).text((8,6),n,fill=(255,255,0)); im.paste(a,((i%c)*w,(i//c)*h))
im.save(d+'/_sheet.jpg',quality=88)
P
echo "total $((SECONDS-T0)) s"
