# L'antivirus tient parfois un gros fichier quelques secondes : l'écriture réessaie avant d'abandonner. Il suffit d'importer ce module en premier.
import builtins, time
_ouvrir = builtins.open
def _patient(f, mode='r', *a, **k):
    for t in range(12):
        try: return _ouvrir(f, mode, *a, **k)
        except OSError as e:
            if t == 11 or isinstance(e, FileNotFoundError) or not set(mode) & set('wa+'): raise
            time.sleep(.5 + t * .3)
builtins.open = _patient
