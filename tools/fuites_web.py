# Godot 4.8 sur le web donne un nouveau numéro à chaque objet WebGL et ne le réutilise jamais : les tables grandissent à chaque image, jusqu'à ce que Safari recharge la page.
# Cette correction rend les numéros libérés réutilisables. python tools/fuites_web.py <dossier exporté> ; appelé tout seul par paquet_web.py. S'arrête si le moteur a changé.
import sys, pathlib
TABLES = ["buffers", "framebuffers", "programs", "queries", "renderbuffers", "shaders", "syncs", "textures", "vaos"]
CORR = [("getNewId:table=>{var ret=GL.counter++;", "getNewId:table=>{var L=table.libres;if(L&&L.length)return L.pop();var ret=GL.counter++;")]
CORR += [(f"GL.{n}[id]=null", f"GL.{n}[id]&&(GL.{n}.libres||(GL.{n}.libres=[])).push(id),GL.{n}[id]=null") for n in TABLES]
def corrige(js):
    for a, b in CORR:
        if b in js: continue
        if js.count(a) != 1: sys.exit(f"fuites_web : « {a} » introuvable ou en double, vérifier la version de Godot")
        js = js.replace(a, b)
    return js
if __name__ == "__main__":
    f = pathlib.Path(sys.argv[1]) / "index.js"; f.write_text(corrige(f.read_text(encoding="utf8")), encoding="utf8", newline="\n"); print(f"  fuites_web : {len(CORR)} corrections dans {f}")
