"""Gestes de Rato : transpose de vrais mouvements humains sur son squelette -> game/assets/models/gestes.json
Sources (dans build/mocap, voir docs/GESTES.md) : captures CMU (.bvh) et packs Quaternius (.glb).
python tools/persos/gestes.py [planche.png geste ...]"""
import json, struct, sys, os, numpy as np
sys.path.insert(0, os.path.dirname(__file__)); from bvh import lire
B = 'build/mocap/'; UAL1 = B + 'ual1/x/Animation Library[Standard]/Godot/AnimationLibrary_Godot_Standard.glb'; UAL2 = B + 'ual2/x/Universal Animation Library 2 [Standard]/Unreal-Godot/UAL2_Standard.glb'
FPS = 30; H = np.diag([-1., 1., -1.]); CHEV = 0.088
b = open('game/assets/models/p_rato.vprs', 'rb').read(); PAR = []; J = []
for i in range(23): r = struct.unpack('<ifff', b[8 + i * 16:24 + i * 16]); PAR.append(r[0]); J.append(r[1:])
J = np.array(J); ORT = np.array([0.106, 0.026, -0.083])
# --- quaternions (x, y, z, w) et rotations ---
def rot(u, v):  # plus courte rotation de u vers v
    u = u / np.linalg.norm(u); v = v / np.linalg.norm(v); w = np.cross(u, v); c = u @ v; K = np.array([[0, -w[2], w[1]], [w[2], 0, -w[0]], [-w[1], w[0], 0]]); return np.eye(3) + K + K @ K / (1 + c)
def m2q(M):
    M = M.reshape(-1, 3, 3); q = np.empty((len(M), 4)); t = np.stack([1 + M[:, 0, 0] - M[:, 1, 1] - M[:, 2, 2], 1 - M[:, 0, 0] + M[:, 1, 1] - M[:, 2, 2], 1 - M[:, 0, 0] - M[:, 1, 1] + M[:, 2, 2], 1 + M[:, 0, 0] + M[:, 1, 1] + M[:, 2, 2]], 1); k = t.argmax(1)
    for n in range(len(M)):
        m = M[n]; s = np.sqrt(t[n, k[n]]) * 2
        q[n] = [(s / 4, (m[0, 1] + m[1, 0]) / s, (m[0, 2] + m[2, 0]) / s, (m[2, 1] - m[1, 2]) / s), ((m[0, 1] + m[1, 0]) / s, s / 4, (m[1, 2] + m[2, 1]) / s, (m[0, 2] - m[2, 0]) / s), ((m[0, 2] + m[2, 0]) / s, (m[1, 2] + m[2, 1]) / s, s / 4, (m[1, 0] - m[0, 1]) / s), ((m[2, 1] - m[1, 2]) / s, (m[0, 2] - m[2, 0]) / s, (m[1, 0] - m[0, 1]) / s, s / 4)][k[n]]
    return q
def q2m(q):
    q = q / np.linalg.norm(q, axis=-1, keepdims=True); x, y, z, w = np.moveaxis(q, -1, 0); return np.stack([1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w), 2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w), 2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)], -1).reshape(q.shape[:-1] + (3, 3))
def suite(q):  # même signe d'une image à l'autre
    for n in range(1, len(q)): s = np.sign((q[n] * q[n - 1]).sum(-1, keepdims=True)); s[s == 0] = 1; q[n] *= s
    return q
def rx(a): c, s = np.cos(a), np.sin(a); return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])
# --- sources : positions P et rotations R du monde (depuis la pose de repos), positions de repos ---
NC = ['Hips', 'Spine', 'Spine1', 'Neck1', 'Head', 'LeftArm', 'LeftForeArm', 'LeftHand', 'RightArm', 'RightForeArm', 'RightHand', 'LeftUpLeg', 'LeftLeg', 'LeftFoot', 'RightUpLeg', 'RightLeg', 'RightFoot', 'LeftToeBase', 'RightToeBase', 'LeftFingerBase', 'RightFingerBase']
NU = ['pelvis', 'spine_02', 'spine_03', 'neck_01', 'Head', 'upperarm_l', 'lowerarm_l', 'hand_l', 'upperarm_r', 'lowerarm_r', 'hand_r', 'thigh_l', 'calf_l', 'foot_l', 'thigh_r', 'calf_r', 'foot_r', 'ball_l', 'ball_r', 'middle_01_l', 'middle_01_r']
NV = ['DEF-hips', 'DEF-spine.002', 'DEF-spine.003', 'DEF-neck', 'DEF-head'] + [f'DEF-{x}.{c}' for c in 'LR' for x in ('upper_arm', 'forearm', 'hand')] + [f'DEF-{x}.{c}' for c in 'LR' for x in ('thigh', 'shin', 'foot')] + ['DEF-toe.L', 'DEF-toe.R', 'DEF-f_middle.01.L', 'DEF-f_middle.01.R']
_c = {}
def cmu(n):
    m = lire(f'{B}cmu/bvh/{n}.bvh', 4); I = [m['N'].index(x) for x in NC]; Z = np.zeros((len(m['N']), 3))
    for k, p in enumerate(m['par']): Z[k] = m['off'][k] + (Z[p] if p >= 0 else 0)
    if Z[I[19]] @ Z[I[19]] == 0 or np.allclose(Z[I[19]], Z[I[7]]): I[19] += 1; I[20] += 1
    return m['P'][:, I], m['R'][:, I], Z[I]
def gltf(f, nom):
    if f not in _c:
        d = open(f, 'rb').read(); l = struct.unpack('<I', d[12:16])[0]; _c[f] = json.loads(d[20:20 + l]), d[28 + l:]
    j, bn = _c[f]; N = j['nodes']; par = [-1] * len(N)
    for i, n in enumerate(N):
        for c in n.get('children', []): par[c] = i
    def acc(a): a = j['accessors'][a]; v = j['bufferViews'][a['bufferView']]; k = {'SCALAR': 1, 'VEC3': 3, 'VEC4': 4}[a['type']]; return np.frombuffer(bn, '<f4', a['count'] * k, v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, k)
    A = next(a for a in j['animations'] if a['name'] == nom); D = {}; fin = 0
    for c in A['channels']: s = A['samplers'][c['sampler']]; t = acc(s['input'])[:, 0]; D[c['target']['node'], c['target']['path']] = t, acc(s['output']); fin = max(fin, t[-1])
    T = np.arange(0, fin + 1e-4, 1 / FPS)
    def ech(i, p, d):
        if (i, p) not in D: return np.broadcast_to(np.array(d, float), (len(T), len(d)))
        t, v = D[i, p]; v = suite(v.copy()) if p == 'rotation' else v; o = np.stack([np.interp(T, t, v[:, k]) for k in range(v.shape[1])], 1); return o
    def monde(ani):
        G = {}
        def g(i):
            if i in G: return G[i]
            n = N[i]; q = np.array(n.get('rotation', [0, 0, 0, 1]), float); t = np.array(n.get('translation', [0, 0, 0]), float); s = np.array(n.get('scale', [1, 1, 1]), float); R = q2m(ech(i, 'rotation', q) if ani else np.broadcast_to(q, (len(T), 4))); t = ech(i, 'translation', t) if ani else np.broadcast_to(t, (len(T), 3))
            if par[i] >= 0: Rp, tp, sp = g(par[i]); t = tp + np.einsum('nij,nj->ni', Rp, t * sp); R = Rp @ R; s = s * sp
            G[i] = R, t, s; return G[i]
        nm = [n.get('name', '') for n in N]; I = [nm.index(x) for x in (NU if 'pelvis' in nm else NV)]; return np.stack([g(i)[1] for i in I], 1), np.stack([g(i)[0] for i in I], 1)
    # repos : pose « bras en T » du pack ; ses os ont chacun leur orientation, on ne garde que l'écart
    if nom != 'A_TPose': _, _, Z, R0 = gltf(f, 'A_TPose')
    P, R = monde(True)
    if nom == 'A_TPose': return P, R, P[-1], R[-1]
    return P, R @ np.swapaxes(R0, -1, -2), Z, R0
# --- transposition ---
def poser(P, R, Z):
    """rotations locales (n, 23, 3, 3) et position du bassin (n, 3), repère de Rato (-z devant)"""
    P = P @ H; Z = Z @ H; R = H @ R @ H; n = len(P); G = np.zeros((n, 17, 3, 3)); sui = {5: 6, 6: 7, 8: 9, 9: 10, 11: 12, 12: 13, 14: 15, 15: 16}
    for i in range(17):
        A = np.eye(3)
        if i in sui: A = rot(J[sui[i]] - J[i], Z[sui[i]] - Z[i])
        elif i in (7, 10): A = rot(J[i] - J[i - 1], Z[i] - Z[i - 1])
        elif i in (13, 16): o = ORT * [(-1 if i == 13 else 1), 1, 1] - J[i]; v = Z[17 + (i > 13)] - Z[i]; o[0] = v[0] = 0; A = rot(o, v)
        G[:, i] = R[:, i] @ A
    e = (np.linalg.norm(J[12] - J[11]) + np.linalg.norm(J[13] - J[12])) / (np.linalg.norm(Z[12] - Z[11]) + np.linalg.norm(Z[13] - Z[12])); L = G.copy()
    for i in range(1, 17): L[:, i] = np.swapaxes(G[:, PAR[i]], -1, -2) @ G[:, i]
    hj = (P[:, 11] + P[:, 14]) / 2 * e; hj = hj - np.einsum('nij,j->ni', G[:, 0], np.array([0, -0.03, 0])); return L, hj
def fk(L, T):
    n = len(L); G = np.zeros((n, 17, 3, 3)); Q = np.zeros((n, 17, 3))
    for i in range(17):
        if i == 0: G[:, 0] = L[:, 0]; Q[:, 0] = T
        else: p = PAR[i]; G[:, i] = G[:, p] @ L[:, i]; Q[:, i] = Q[:, p] + np.einsum('nij,j->ni', G[:, p], J[i] - J[p])
    return G, Q
def semelle(G, Q, g):  # points bas du pied : talon, bout
    i = 13 + 3 * g; return np.stack([Q[:, i] + np.einsum('nij,j->ni', G[:, i], np.array([0, -CHEV, z])) for z in (0.05, -0.15)], 1)
def cap(L, T, a0=0, a1=-1, dirige=True):  # tourne le tout pour avancer vers -z, départ en 0 ; dirige : True le trajet, False le bassin, 'tete' le corps couché, 'fin' la dernière image
    d = T[a1] - T[a0]
    if dirige == 'tete': Q = fk(L, T)[1]; d = (Q[a0:a1, 4] - Q[a0:a1, 0]).mean(0); dirige = True; d = d / np.hypot(d[0], d[2])
    if dirige == 'fin': d = -L[a1, 0, :, 2]; d = d / np.hypot(d[0], d[2]); dirige = True
    if not dirige or np.hypot(d[0], d[2]) < 0.4: f = -np.mean(L[a0:(a1 if a1 > 0 else None), 0, :, 2], 0); d = f
    a = np.arctan2(-d[0], -d[2]); c, s = np.cos(-a), np.sin(-a); M = np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]]); L = L.copy(); L[:, 0] = M @ L[:, 0]; T = (T - T[a0] * [1, 0, 1]) @ M.T; return L, T
def boucle(L, T, n0, n1, fond=6):  # raccorde la fin au début
    q = suite(m2q(L[n0:n1 + fond]).reshape(-1, 17, 4)); T = T[n0:n1 + fond].copy(); n = n1 - n0; av = T[n] - T[0]; av[1] = 0; T -= np.arange(len(T))[:, None] / n * av
    for k in range(fond):
        w = 1 - (k + 0.5) / fond; w = w * w * (3 - 2 * w); s = np.sign((q[k] * q[n + k]).sum(-1, keepdims=True)); q[k] = q[k] * (1 - w) + s * q[n + k] * w; T[k] = T[k] * (1 - w) + T[n + k] * w
    q = q[:n] / np.linalg.norm(q[:n], axis=-1, keepdims=True); return q, T[:n], av
def periode(L, a, b, mi, ma):  # meilleur raccord : (début, fin) en images
    q = L[a:b, :, :, :].reshape(b - a, -1); v = np.gradient(q, axis=0) * 3; q = np.concatenate([q, v], 1); m = (9e9, 0, 0)
    for l in range(mi, ma):
        e = ((q[l:] - q[:-l]) ** 2).sum(1)
        if len(e): k = e.argmin(); m = min(m, (e[k], a + k, a + k + l))
    return m
# --- nettoyage ---
def regle(L, T, pied=True, tete=None, sol=True, mini=-0.45):
    """genoux et coudes jamais à l'envers, semelle à plat à l'appui, tête d'aplomb, sol à 0"""
    L = L.copy(); T = T.copy()
    for i in (6, 9, 12, 15):  # genou et coude ne plient que dans un sens : le reste de la rotation passe à la cuisse et au pied (bras et main)
        w1 = L[:, i - 1] @ L[:, i]; w2 = w1 @ L[:, i + 1]; v = -L[:, i, :, 1]; fl = np.arctan2(np.hypot(v[:, 0], v[:, 2]), -v[:, 1]); sg = 1.0 if i < 11 else -1.0; ph = np.arctan2(-sg * v[:, 0], -sg * v[:, 2]) * np.clip((fl - 0.10) / 0.25, 0, 1); ph = np.unwrap(ph)
        for n in range(len(L)): c, s_ = np.cos(ph[n]), np.sin(ph[n]); L[n, i - 1] = L[n, i - 1] @ np.array([[c, 0, s_], [0, 1, 0], [-s_, 0, c]]); L[n, i] = rx(sg * fl[n]); L[n, i + 1] = (L[n, i - 1] @ L[n, i]).T @ w2[n]
    for n in range(len(L)):  # le dos se courbe sur toute sa longueur, pas en un seul point
        q = m2q(L[n, 1:3]).reshape(2, 4); t = [2 * np.arccos(min(abs(x[3]), 1)) for x in q]
        if max(t) > 0.55: M = L[n, 1] @ L[n, 2]; q = m2q(M[None]).reshape(4); q = q * (1 if q[3] >= 0 else -1); an = 2 * np.arccos(min(q[3], 1)); ax = q[:3] / max(np.linalg.norm(q[:3]), 1e-6); L[n, 1] = L[n, 2] = q2m(np.append(ax * np.sin(an / 4), np.cos(an / 4))[None])[0]
    for i in (6, 9, 12, 15):  # charnière : la flexion reste du bon côté
        a = np.arctan2(L[:, i, 2, 1], L[:, i, 2, 2]); c = np.maximum(a, 0.06) if i < 11 else np.minimum(a, -0.05)
        for n in np.where(np.abs(c - a) > 1e-4)[0]:
            if abs(a[n]) < 1.2: L[n, i] = L[n, i] @ rx(c[n] - a[n])
    G, Q = fk(L, T)
    if pied:
        for g in (0, 1):
            s = semelle(G, Q, g); bas = s[..., 1].min(1); k = np.where(bas < np.percentile(bas, 12) + 0.03)[0]; p = np.median(np.arctan2(-G[k, 13 + 3 * g, 1, 2], np.hypot(G[k, 13 + 3 * g, 0, 2], G[k, 13 + 3 * g, 2, 2]))); L[:, 13 + 3 * g] = L[:, 13 + 3 * g] @ rx(-np.clip(p, -0.35, 0.35))
    if tete is not None: G, Q = fk(L, T); p = np.arctan2(-G[:, 4, 1, 2], np.hypot(G[:, 4, 0, 2], G[:, 4, 2, 2])).mean() - tete; L[:, 3] = L[:, 3] @ rx(-p * 0.45); L[:, 4] = L[:, 4] @ rx(-p * 0.55)
    G, Q = fk(L, T); p = np.arctan2(-G[:, 4, 1, 2], np.hypot(G[:, 4, 0, 2], G[:, 4, 2, 2])); m = np.clip(mini - p, 0, 1.15) * (np.abs(G[:, 0, 1, 1]) > -9)
    for _ in range(4): m[1:-1] = (m[:-2] + 2 * m[1:-1] + m[2:]) / 4
    for n in np.where(m > 0.01)[0]: L[n, 3] = L[n, 3] @ rx(m[n] * 0.5); L[n, 4] = L[n, 4] @ rx(m[n] * 0.5)
    if sol: G, Q = fk(L, T); T[:, 1] -= np.percentile(np.concatenate([semelle(G, Q, 0), semelle(G, Q, 1)], 1)[..., 1].min(1), 10)
    return L, T
def appuis(L, T, av, seuil=0.030):  # début et fin d'appui de chaque pied, en fraction du cycle
    G, Q = fk(L, T); n = len(L); o = []
    for g in (0, 1):
        s = semelle(G, Q, g)[..., 1].min(1); vz = np.roll(Q[:, 13 + 3 * g, 2], -1) - np.roll(Q[:, 13 + 3 * g, 2], 1); c = (s < s.min() + seuil) & (vz > 0.25 * np.percentile(vz, 85)); d = np.where(c & ~np.roll(c, 1))[0]
        if len(d) == 0: o.append([0.0, 1.0]); continue
        m = max(((next(k for k in range(1, n + 1) if not c[(a + k) % n]), a) for a in d)); o.append([m[1] / n, m[0] / n])
    return o
OUT = {}
def ranger(nom, q, T, boucle, av=0.0, app=None, duree=None, cles=None):
    q = suite(q.copy()); OUT[nom] = dict(n=len(q), b=int(boucle), d=round(duree or len(q) / FPS, 4), av=round(float(av), 4), app=app or [], q=np.round(q * 10000).astype(int).ravel().tolist(), t=np.round((T - J[0]) * 10000).astype(int).ravel().tolist(), **(cles or {}))
def cycle(nom, src, a, b, mi, ma, tete=0.0, pied=True, mur=False, sol=True, dirige=True, avance=None, pas=True, seuil=0.030, flotte=False):
    L, T = poser(*src[:3]); b = min(b, len(L)); L, T = cap(L, T, a, b - 1, dirige); L, T = regle(L, T, pied, tete, sol); place = np.hypot(*(T[b - 1] - T[a])[[0, 2]]) < 0.25
    if place and b - a <= ma + 2 and mi == ma: n0, n1 = a, b - 1; q = suite(m2q(L[n0:n1]).reshape(-1, 17, 4)); t = T[n0:n1]; av = np.zeros(3)
    else: e, n0, n1 = periode(L, a, b - 7, mi, ma); q, t, av = boucle(L, T, n0, n1)
    t = t - t.mean(0) * [1, 0, 1]; t = t - (t.mean(0) - J[0]) * [0, 1, 0] if flotte else t; l = np.hypot(av[0], av[2]); M = q2m(q); app = appuis(M, t, av, seuil) if pas else []
    if pas:
        if avance is None and l < 0.25:  # sur place : la vitesse du pied posé donne celle de la marche
            G, Q = fk(M, t); v = []
            for g in (0, 1): z = Q[:, 13 + 3 * g, 2]; k = (int(app[g][0] * len(q)) + np.arange(0, max(int(app[g][1] * len(q)), 2) + 1)) % len(q); v += list(np.diff(z[k])[np.diff(k) == 1])
            l = abs(np.median(v)) * len(q)
        r = int(round(app[0][0] * len(q))); q = np.roll(q, -r, 0); t = np.roll(t, -r, 0); app = [[float((x[0] - r / len(q)) % 1), float(x[1])] for x in app]
    ranger(nom, q, t, True, avance or l, [[round(y, 3) for y in x] for x in app]); print(f'{nom:12s} {len(q) / FPS:.2f} s, avance {l:.2f} m ({l / len(q) * FPS:.2f} m/s), appuis {OUT[nom]["app"]}')
def melange(a, b, w):  # pose entre deux poses
    a, b = a.reshape(-1, 4), b.reshape(-1, 4); s = np.sign((a * b).sum(1, keepdims=True)); s[s == 0] = 1; r = a * (1 - w) + s * b * w; return (r / np.linalg.norm(r, axis=1, keepdims=True)).reshape(17, 4)
def prise(src, a, b, tete=None, pied=True, sol=True, dirige=True, mini=-0.45):
    L, T = poser(*src[:3]); b = min(b, len(L)); L, T = cap(L, T, a, b - 1, dirige); L, T = regle(L, T, pied, tete, sol, mini); return suite(m2q(L[a:b]).reshape(-1, 17, 4)), T[a:b]
def geste(nom, src, a, b, **k): c = k.pop('cles', None); q, t = prise(src, a, b, **k); t = t - t[0] * [1, 0, 1]; ranger(nom, q, t, False, abs(t[-1][2]), cles=c); print(f'{nom:12s} {len(q) / FPS:.2f} s, avance {-t[-1][2]:.2f} m, monte {t[-1][1] - t[0][1]:.2f} m')
def echelle():  # CMU 13_33 : d'un appui du pied gauche au suivant, deux barreaux plus haut
    L, T = poser(*cmu('13_33')); L, T = cap(L, T, 60, 150, False); L, T = regle(L, T, True, 0.12); n0, n1 = 60, 155; G, Q = fk(L, T); m = Q[n1:n1 + 12, 13, 1].mean() - Q[n0 + 10:n1 - 60, 13, 1].mean(); t = T.copy(); t[:, 1] -= Q[n0 + 10:n0 + 40, 13, 1].mean() + (np.arange(len(t)) - n0) / (n1 - n0) * m
    q, t2, _ = boucle(L, t, n0, n1, 8); b = Q[n0:n1, [13, 16]] + np.stack([np.einsum('nij,j->ni', G[n0:n1, i], np.array([0, -CHEV, -0.11])) for i in (13, 16)], 1); d = np.median(T[n0:n1, 2] - b[:, 0, 2]); t2 = t2 - t2.mean(0) * [1, 0, 1]; ranger('echelle', q, t2, True, 0.6, cles=dict(ecart=round(float(d), 3), haut=round(float(t2[:, 1].mean()), 3))); print('echelle', len(q) / FPS, 's, monte', round(m, 2), 'bassin au-dessus du pied', t2[:, 1].min().round(2), t2[:, 1].max().round(2), 'à', d.round(2), 'des barreaux')
def mur():  # se hisser à deux mains : quatre prises raccordées ; bassin repéré par rapport au bord (u devant, y au-dessus), sauf l'élan, repéré au sol
    S = [('saut', cmu('16_03'), 36, 46, 0.0, 0.15, 'sol', False), ('pend', cmu('01_12'), 729, 705, 0.21, 0.36, 'mains', False), ('tire', cmu('01_02'), 483, 512, 0.40, 0.52, 'mains', False), ('appui', cmu('01_02'), 516, 540, 0.54, 0.62, 'mains', False), ('genou', cmu('81_14'), 438, 384, 0.66, 0.76, 'pose', False), ('leve', cmu('140_02'), 100, 160, 0.80, 1.0, 'pose', 'fin')]; N = 61; X = np.linspace(0, 1, N); PZ = []
    for nom, src, a, b, x0, x1, rep, di in S:
        L, T = poser(*src[:3]); lo, hi = min(a, b), min(max(a, b), len(L) - 1); L, T = cap(L, T, lo, hi, di); L, T = regle(L, T, nom != 'genou', None); G, Q = fk(L, T); q = suite(m2q(L).reshape(-1, 17, 4)); f = np.clip(a + (X - x0) / (x1 - x0) * (b - a), lo, hi).round().astype(int); mm = Q[:, [7, 10]].mean(1); t = T.copy()
        if rep == 'mains': t = T - mm + np.array([0, 0.045, 0.02])
        elif rep == 'pose': bas = np.minimum(np.minimum(Q[:, 12, 1], Q[:, 15, 1]) - 0.06, np.minimum(Q[:, 7, 1], Q[:, 10, 1]) - 0.05) if nom == 'genou' else 0; t[:, 1] = T[:, 1] - bas; t[:, 2] = T[:, 2] - (mm[a, 2] if nom == 'genou' else 0)
        PZ.append((x0, x1, q[f], t[f]))
    q = PZ[0][2].copy(); t = PZ[0][3].copy(); t[:, 2] = 0; bords = []
    for k in range(1, len(PZ)):
        x0 = PZ[k - 1][1]; x1 = PZ[k][0]; w = np.clip((X - x0) / (x1 - x0), 0, 1); w = w * w * (3 - 2 * w); tk = PZ[k][3].copy()
        if S[k][0] == 'leve': i = np.searchsorted(X, x1); tk[:, 2] += t[i, 2] - tk[i, 2]
        for i in range(N): q[i] = melange(q[i], PZ[k][2][i], w[i])
        if k == 1: t = tk * 1.0; sol = PZ[0][3]
        else: t = t * (1 - w[:, None]) + tk * w[:, None]
        bords.append((x0, x1))
    for _ in range(2): q[1:-1] = suite(q)[1:-1] * 0.5 + (suite(q)[:-2] + suite(q)[2:]) * 0.25; q /= np.linalg.norm(q, axis=-1, keepdims=True); t[1:-1] = t[1:-1] * 0.5 + (t[:-2] + t[2:]) * 0.25
    t[:, 0] -= np.linspace(t[0, 0], t[-1, 0], N)
    ranger('mur', q, t, False, 0, duree=1.7, cles=dict(sol=[round(float(v), 3) for v in sol[:, 1]])); print('mur : bassin', [(round(float(x), 2), t[i].round(2).tolist()) for i, x in enumerate(X) if i % 6 == 0])
def tout():
    u1 = lambda n: gltf(UAL1, n); u2 = lambda n: gltf(UAL2, n)
    cycle('attente', u1('Idle_Loop'), 0, 999, 60, 999, pas=False)
    cycle('marche', cmu('35_01'), 5, 90, 28, 40); cycle('presse', cmu('07_12'), 2, 66, 24, 36); cycle('course', cmu('09_01'), 1, 37, 16, 26); cycle('sprint', u1('Sprint_Loop'), 0, 21, 20, 20, seuil=0.075)
    cycle('accroupi', cmu('136_09'), 90, 270, 26, 60); cycle('tapi', u1('Crouch_Fwd_Loop'), 0, 61, 60, 60); cycle('tapi_fixe', u1('Crouch_Idle_Loop'), 0, 999, 60, 999, pas=False)
    cycle('rampe', cmu('133_02'), 128, 235, 28, 60, tete=0.25, pied=False, sol=False)
    cycle('brasse', cmu('125_01'), 365, 520, 36, 80, tete=None, pied=False, sol=False, dirige='tete', pas=False, flotte=True); cycle('crawl', cmu('126_12'), 60, 210, 28, 60, tete=None, pied=False, sol=False, dirige='tete', pas=False, flotte=True)
    cycle('sousleau', u1('Swim_Fwd_Loop'), 0, 41, 40, 40, tete=None, pied=False, sol=False, pas=False, flotte=True); cycle('surplace', u1('Swim_Idle_Loop'), 0, 999, 60, 999, tete=None, pied=False, sol=False, pas=False, flotte=True)
    cycle('assis', u2('Slide_Loop'), 0, 61, 60, 60, tete=None, pied=False, pas=False); cycle('vol', u1('Jump_Loop'), 0, 999, 60, 999, tete=None, pied=False, sol=False, pas=False)
    geste('haie', cmu('127_26'), 9, 45, tete=0.0); geste('bloc', u2('ClimbUp_1m_RM'), 0, 21, tete=None, pied=False); geste('roule', u1('Roll_RM'), 0, 45, pied=False)
    geste('saut', cmu('16_03'), 33, 66, dirige=False); geste('recoit', u1('Jump_Land'), 0, 38)
    geste('leve_ventre', cmu('140_02'), 42, 165, dirige='fin', tete=None); geste('leve_dos', cmu('140_08'), 36, 160, dirige='fin', tete=None)
    c = OUT['rampe']; q = np.array(c['q']).reshape(-1, 17, 4) / 1e4; T = np.array(c['t']).reshape(-1, 3) / 1e4 + J[0]; G, Q = fk(q2m(q), T); b = min(Q[:, 12, 1].min(), Q[:, 15, 1].min()) - 0.062; c['t'] = [v - int(b * 1e4) if k % 3 == 1 else v for k, v in enumerate(c['t'])]; c['app'] = []
    for i in (7, 10): y = Q[:, i, 1]; k = y < y.min() + 0.045; d = np.where(k & ~np.roll(k, 1))[0]; n = len(k); a = max(d, key=lambda a: next(z for z in range(1, n + 1) if not k[(a + z) % n])); c['app'].append([round(a / n, 3), round(next(z for z in range(1, n + 1) if not k[(a + z) % n]) / n, 3)])
    print('rampe, mains', c['app'], 'poignets', (Q[:, [7, 10], 1].min(0) - b).round(3)); echelle(); mur()
    json.dump(dict(fps=FPS, g=OUT), open('game/assets/models/gestes.json', 'w'), separators=(',', ':')); print(os.path.getsize('game/assets/models/gestes.json') // 1024, 'Ko')
def planche(out, noms):
    from PIL import Image, ImageDraw
    im = Image.new('RGB', (1960, 170 * len(noms)), (250, 250, 250)); d = ImageDraw.Draw(im)
    for r, n in enumerate(noms):
        c = OUT[n]; q = np.array(c['q']).reshape(-1, 17, 4) / 1e4; T = np.array(c['t']).reshape(-1, 3) / 1e4 + J[0]; G, Q = fk(q2m(q), T); y0 = min(0, Q[..., 1].min()); d.text((2, r * 170 + 2), f'{n} {c["d"]} s', fill=0); d.line((0, (r + 1) * 170 - 8 + y0 * 70, 1960, (r + 1) * 170 - 8 + y0 * 70), fill=(200, 200, 200))
        for k in range(16):
            i = (len(q) - 1) * k // 15; X = -(Q[i, :, 2] - Q[i, 0, 2]) * 70 + k * 120 + 80; Y = (r + 1) * 170 - 8 - (Q[i, :, 1] - y0) * 70
            for a in range(1, 17): p = PAR[a]; d.line((X[p], Y[p], X[a], Y[a]), fill=(200, 40, 40) if a in (5, 6, 7, 11, 12, 13) else (40, 60, 200) if a > 7 else (40, 40, 40), width=2)
            h = Q[i, 4] + G[i, 4] @ np.array([0, .06, -.2]); d.line((X[4], Y[4], -(h[2] - Q[i, 0, 2]) * 70 + k * 120 + 80, (r + 1) * 170 - 8 - (h[1] - y0) * 70), fill=(40, 40, 40), width=3)
            for e in (0, 1): d.line([(-(v[2] - Q[i, 0, 2]) * 70 + k * 120 + 80, (r + 1) * 170 - 8 - (v[1] - y0) * 70) for v in semelle(G[i:i + 1], Q[i:i + 1], e)[0]], fill=(200, 40, 40) if e == 0 else (40, 60, 200), width=2)
    im.save(out)
if __name__ == '__main__':
    tout()
    if len(sys.argv) > 1: planche(sys.argv[1], sys.argv[2:] or list(OUT))
