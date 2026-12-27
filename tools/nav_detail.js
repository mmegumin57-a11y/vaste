// Mesure du temps de la puce graphique dessin par dessin (nav.mjs, DETAIL=1). DICO : nom de shader -> ses paramètres.
{
	const P = WebGL2RenderingContext.prototype, S = new Map(), pr = new Map();
	const ss = P.shaderSource; P.shaderSource = function (s, t) { S.set(s, t); return ss.call(this, s, t); };
	const as = P.attachShader; P.attachShader = function (p, s) { (pr.get(p) || pr.set(p, []).get(p)).push(s); return as.call(this, p, s); };
	const up = P.useProgram; P.useProgram = function (p) { this.pc_ = p; return up.call(this, p); };
	const nom = p => {
		if (!p) return '?'; if (p.nom_) return p.nom_;
		const t = (pr.get(p) || []).map(s => S.get(s) || '').join(''), u = new Set((t.match(/\bm_[A-Za-z_0-9]+/g) || []).map(x => x.slice(2)));
		let b = 'interne', bs = 0; for (const [f, L] of Object.entries(DICO)) { const n = L.filter(x => u.has(x)).length, sc = n * n / Math.max(L.length, 1); if (n && sc > bs) { bs = sc; b = f; } }
		return p.nom_ = b + (/#define USE_INSTANCING/.test(t) ? '*' : '');
	};
	let F = null, vp = [0, 0], fb = null; const R = window.requestAnimationFrame.bind(window), EN = [];
	const bf = P.bindFramebuffer; P.bindFramebuffer = function (t, f) { if (t !== this.READ_FRAMEBUFFER) { fb = f; } return bf.call(this, t, f); };
	const v0 = P.viewport; P.viewport = function (x, y, w, h) { vp = [w, h]; return v0.call(this, x, y, w, h); };
	const dessin = (gl, tri, f) => {
		if (!F) return f(); const ex = gl.ex_ ??= gl.getExtension('EXT_disjoint_timer_query_webgl2'); const q = gl.createQuery();
		gl.beginQuery(ex.TIME_ELAPSED_EXT, q); f(); gl.endQuery(ex.TIME_ELAPSED_EXT); F.push([q, vp.join('x'), nom(gl.pc_), tri]); F.gl = gl;
	};
	const de = P.drawElements; P.drawElements = function (m, n, t, o) { dessin(this, n / 3, () => de.call(this, m, n, t, o)); };
	const di = P.drawElementsInstanced; P.drawElementsInstanced = function (m, n, t, o, k) { dessin(this, n / 3 * k, () => di.call(this, m, n, t, o, k)); };
	const da = P.drawArrays; P.drawArrays = function (m, o, n) { dessin(this, n / 3, () => da.call(this, m, o, n)); };
	const dn = P.drawArraysInstanced; P.drawArraysInstanced = function (m, o, n, k) { dessin(this, n / 3 * k, () => dn.call(this, m, o, n, k)); };
	window.requestAnimationFrame = f => R(t => {
		if (EN.length) { const D = EN[0], gl = D.gl; if (gl.getQueryParameter(D.at(-1)[0], gl.QUERY_RESULT_AVAILABLE)) { for (const d of D) { d[4] = gl.getQueryParameter(d[0], gl.QUERY_RESULT) / 1e6; gl.deleteQuery(d[0]); } (window.det_ ??= []).push(D); EN.shift(); } f(t); return; }
		if (window.detail_ > 0) { window.detail_--; F = []; f(t); if (F.length) EN.push(F); F = null; return; }
		f(t);
	});
	window.releve_ = async n => {
		window.det_ = []; window.detail_ = n; const fin = performance.now() + 6000; while (window.det_.length < n && performance.now() < fin) await new Promise(r => setTimeout(r, 100));
		const g = {}, im = window.det_.length; for (const D of window.det_) for (const d of D) { const z = g[d[1].padEnd(11) + d[2]] ??= [0, 0, 0, 0]; z[0] += d[4]; z[1]++; z[2] += d[3]; z[3] = Math.max(z[3], d[4]); }
		return im + ' images\n' + Object.entries(g).sort((a, b) => b[1][0] - a[1][0]).filter(e => e[1][0] / im > 0.04).map(([l, v]) => (v[0] / im).toFixed(2).padStart(7) + ' ms  ' + l.padEnd(34) + (v[1] / im).toFixed(0).padStart(4) + ' dessins ' + (v[2] / im / 1000).toFixed(0).padStart(5) + ' k triangles   pire ' + v[3].toFixed(2)).join('\n') + '\n  plus lourds : ' + window.det_.at(-1).slice().sort((a, b) => b[4] - a[4]).slice(0, 12).map(d => d[2] + ' ' + d[4].toFixed(2) + ' ms/' + (d[3] / 1000).toFixed(0) + 'k').join(', ') + '\n  total : ' + (window.det_.reduce((s, D) => s + D.reduce((a, d) => a + d[4], 0), 0) / im).toFixed(1) + ' ms';
	};
}
