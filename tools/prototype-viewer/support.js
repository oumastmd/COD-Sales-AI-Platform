/*
 * Minimal local runtime for Claude Design ".dc.html" boards.
 * Viewer only: it replaces the canvas runtime so the prototype can run in a plain browser.
 * Supports what prototype/canvas uses: {{a.b}} bindings, <sc-if>, <sc-for>, <helmet>,
 * <dc-import>, on* handlers, and a React-like `class Component extends DCLogic`.
 */
(() => {
  'use strict';

  const SVG_NS = 'http://www.w3.org/2000/svg';
  const VOID = new Set(['area', 'base', 'br', 'col', 'embed', 'hr', 'img', 'input', 'link', 'meta', 'source', 'track', 'wbr']);
  const RAW = new Set(['script', 'style', 'textarea', 'title']);
  const BOOL_ATTRS = new Set(['disabled', 'checked', 'selected', 'hidden', 'readonly', 'required', 'multiple', 'open']);
  const VALUE_TAGS = new Set(['input', 'textarea', 'select']);
  const BIND = /\{\{\s*([^}]*?)\s*\}\}/g;
  const LOOKAHEAD = 64;

  // The board source is fetched and parsed below; stop the browser from parsing it as live DOM
  // (it would log errors for unresolved attributes such as d="{{ic.home}}").
  if (document.readyState === 'loading') document.write('<plaintext id="dc-source" style="display:none">');

  class DCLogic {
    constructor() {
      this.props = {};
      this.state = {};
      this.__dcRender = null;
    }
    setState(patch) {
      const next = typeof patch === 'function' ? patch(this.state) : patch;
      this.state = Object.assign({}, this.state, next);
      if (this.__dcRender) this.__dcRender();
    }
    renderVals() {
      return {};
    }
  }

  // ---------- Parsing (own tokenizer: the HTML parser would move <sc-for> out of <tbody>/<select>) ----------

  const decoder = document.createElement('textarea');
  function decode(s) {
    if (s.indexOf('&') < 0) return s;
    decoder.innerHTML = s;
    return decoder.value;
  }

  function parse(src) {
    const lowerSrc = src.toLowerCase();
    const root = { tag: '#root', attrs: [], children: [] };
    const stack = [root];
    const top = () => stack[stack.length - 1];
    const pushText = (t) => {
      if (t) top().children.push({ text: decode(t) });
    };
    let i = 0;
    while (i < src.length) {
      const lt = src.indexOf('<', i);
      if (lt < 0) {
        pushText(src.slice(i));
        break;
      }
      pushText(src.slice(i, lt));
      if (src.startsWith('<!--', lt)) {
        const end = src.indexOf('-->', lt + 4);
        i = end < 0 ? src.length : end + 3;
        continue;
      }
      if (src[lt + 1] === '/') {
        const gt = src.indexOf('>', lt);
        const name = src.slice(lt + 2, gt).trim().toLowerCase();
        for (let k = stack.length - 1; k > 0; k--) {
          if (stack[k].tag.toLowerCase() === name) {
            stack.length = k;
            break;
          }
        }
        i = gt + 1;
        continue;
      }
      if (src[lt + 1] === '!' || src[lt + 1] === '?') {
        i = src.indexOf('>', lt) + 1;
        continue;
      }
      const m = /^<([A-Za-z][\w:-]*)/.exec(src.slice(lt, lt + 64));
      if (!m) {
        pushText('<');
        i = lt + 1;
        continue;
      }
      const tag = m[1];
      const attrs = [];
      let selfClose = false;
      let j = lt + m[0].length;
      while (j < src.length) {
        while (/\s/.test(src[j])) j++;
        if (src[j] === '>') {
          j++;
          break;
        }
        if (src[j] === '/' && src[j + 1] === '>') {
          selfClose = true;
          j += 2;
          break;
        }
        const am = /^[^\s=>/]+/.exec(src.slice(j, j + 128));
        if (!am) {
          j++;
          continue;
        }
        const name = am[0];
        j += name.length;
        while (/\s/.test(src[j])) j++;
        let value = '';
        if (src[j] === '=') {
          j++;
          while (/\s/.test(src[j])) j++;
          const q = src[j];
          if (q === '"' || q === "'") {
            const end = src.indexOf(q, j + 1);
            value = src.slice(j + 1, end);
            j = end + 1;
          } else {
            const vm = /^[^\s>]+/.exec(src.slice(j, j + 4096));
            value = vm ? vm[0] : '';
            j += value.length;
          }
        }
        attrs.push([name, decode(value)]);
      }
      const node = { tag, attrs, children: [] };
      top().children.push(node);
      i = j;
      const lower = tag.toLowerCase();
      if (RAW.has(lower) && !selfClose) {
        const close = lowerSrc.indexOf('</' + lower, i);
        const end = close < 0 ? src.length : close;
        const raw = src.slice(i, end);
        if (raw) node.children.push({ text: lower === 'textarea' || lower === 'title' ? decode(raw) : raw });
        const gt = src.indexOf('>', end);
        i = gt < 0 ? src.length : gt + 1;
        continue;
      }
      if (!selfClose && !VOID.has(lower)) stack.push(node);
    }
    return root;
  }

  function between(src, open, close) {
    const a = src.indexOf(open);
    if (a < 0) return null;
    const start = src.indexOf('>', a) + 1;
    const end = src.lastIndexOf(close);
    return { head: src.slice(a, start), body: src.slice(start, end) };
  }

  async function loadDef(url, cache) {
    const key = new URL(url, location.href).href;
    if (cache.has(key)) return cache.get(key);
    const promise = (async () => {
      const src = await (await fetch(key)).text();
      const markup = between(src, '<x-dc', '</x-dc>');
      const script = between(src, '<script type="text/x-dc"', '</script>');
      const template = parse(markup ? markup.body : '');
      const defaults = {};
      if (script) {
        const pm = /data-props='([^']*)'/.exec(script.head);
        if (pm) {
          const spec = JSON.parse(decode(pm[1]));
          for (const [k, v] of Object.entries(spec)) {
            if (k[0] !== '$' && v && 'default' in v) defaults[k] = v.default;
          }
        }
      }
      const code = script ? script.body : '';
      const Component = new Function('DCLogic', code + '\n;return typeof Component === "undefined" ? DCLogic : Component;')(DCLogic);
      const def = { url: key, template, defaults, Component, imports: new Map() };
      for (const name of importNames(template)) {
        def.imports.set(name, await loadDef(new URL(name + '.dc.html', key).href, cache));
      }
      return def;
    })();
    cache.set(key, promise);
    return promise;
  }

  function importNames(node, out = new Set()) {
    if (node.tag && node.tag.toLowerCase() === 'dc-import') out.add(attr(node, 'name'));
    for (const c of node.children || []) importNames(c, out);
    return out;
  }

  // ---------- Bindings ----------

  function attr(t, name) {
    const a = t.attrs.find((x) => x[0] === name);
    return a ? a[1] : null;
  }

  function single(str) {
    const m = /^\{\{\s*([^}]*?)\s*\}\}$/.exec(str || '');
    return m ? m[1] : null;
  }

  function lookup(expr, scope) {
    if (expr == null || expr === '') return undefined;
    if (expr === 'true') return true;
    if (expr === 'false') return false;
    if (expr === 'null') return null;
    if (/^-?\d+(\.\d+)?$/.test(expr)) return Number(expr);
    if (/^(['"]).*\1$/.test(expr)) return expr.slice(1, -1);
    const parts = expr.split('.');
    let v = scope[parts[0]];
    for (let k = 1; k < parts.length && v != null; k++) v = v[parts[k]];
    return v;
  }

  function show(v) {
    return v == null || typeof v === 'boolean' ? '' : String(v);
  }

  function interp(str, scope) {
    return str.indexOf('{{') < 0 ? str : str.replace(BIND, (_, e) => show(lookup(e, scope)));
  }

  function eventType(name, tag, t) {
    if (name === 'onChange') {
      const type = (attr(t, 'type') || 'text').toLowerCase();
      if (tag === 'textarea' || (tag === 'input' && !['checkbox', 'radio', 'file'].includes(type))) return 'input';
      return 'change';
    }
    if (name === 'onDoubleClick') return 'dblclick';
    return name.slice(2).toLowerCase();
  }

  // ---------- Rendering: build a fresh tree, then morph it into the live DOM ----------

  function build(tnodes, scope, svg, ctx, out) {
    for (const t of tnodes) {
      if (t.text !== undefined) {
        const n = document.createTextNode(interp(t.text, scope));
        n.__dcT = t;
        out.push(n);
        continue;
      }
      const tag = t.tag;
      const lower = tag.toLowerCase();
      if (lower === 'sc-if') {
        if (lookup(single(attr(t, 'value')), scope)) build(t.children, scope, svg, ctx, out);
        continue;
      }
      if (lower === 'sc-for') {
        const list = lookup(single(attr(t, 'list')), scope);
        const as = attr(t, 'as') || 'item';
        if (Array.isArray(list)) {
          for (const item of list) {
            const sc = Object.create(scope);
            sc[as] = item;
            build(t.children, sc, svg, ctx, out);
          }
        }
        continue;
      }
      if (lower === 'helmet') continue;
      if (lower === 'dc-import') {
        out.push(ctx.importHost(t, scope));
        continue;
      }
      const isSvg = svg || lower === 'svg';
      const el = isSvg ? document.createElementNS(SVG_NS, tag) : document.createElement(tag);
      el.__dcT = t;
      el.__dcH = {};
      for (const [name, raw] of t.attrs) {
        if (name.startsWith('hint-')) continue;
        if (/^on[A-Z]/.test(name)) {
          const fn = lookup(single(raw), scope);
          if (typeof fn === 'function') el.__dcH[eventType(name, lower, t)] = fn;
          continue;
        }
        const ex = single(raw);
        const v = ex !== null ? lookup(ex, scope) : interp(raw, scope);
        if (name === 'value' && VALUE_TAGS.has(lower)) {
          el.__dcValue = show(v);
          continue;
        }
        if (BOOL_ATTRS.has(name.toLowerCase())) {
          if (ex === null || (v && v !== 'false')) el.setAttribute(name, '');
          continue;
        }
        if (ex !== null && (v == null || (v === false && !name.startsWith('aria-')))) continue;
        el.setAttribute(name, ex !== null ? String(v) : v);
      }
      const kids = [];
      build(t.children, scope, isSvg && lower !== 'foreignObject', ctx, kids);
      for (const k of kids) el.appendChild(k);
      out.push(el);
    }
  }

  function dispatch(e) {
    const fn = this.__dcH && this.__dcH[e.type];
    if (fn) fn(e);
  }

  function listen(el) {
    el.__dcL = el.__dcL || new Set();
    for (const type of Object.keys(el.__dcH || {})) {
      if (!el.__dcL.has(type)) {
        el.addEventListener(type, dispatch);
        el.__dcL.add(type);
      }
    }
  }

  function wire(el) {
    if (el.nodeType !== 1) return;
    listen(el);
    if (el.__dcKeep) return;
    for (const c of el.childNodes) wire(c);
    if ('__dcValue' in el && el.value !== el.__dcValue) el.value = el.__dcValue;
  }

  function same(a, b) {
    return a.nodeType === b.nodeType && a.__dcT === b.__dcT;
  }

  function morph(parent, kids) {
    for (let i = 0; i < kids.length; i++) {
      const nw = kids[i];
      let old = parent.childNodes[i];
      if (old === nw) continue;
      if (old && !same(old, nw)) {
        let cand = null;
        let n = 0;
        for (let c = old.nextSibling; c && n < LOOKAHEAD; c = c.nextSibling, n++) {
          if (c === nw || same(c, nw)) {
            cand = c;
            break;
          }
        }
        if (cand) {
          parent.insertBefore(cand, old);
          old = cand;
        } else {
          parent.insertBefore(nw, old);
          wire(nw);
          continue;
        }
      }
      if (!old) {
        parent.appendChild(nw);
        wire(nw);
        continue;
      }
      if (old !== nw) update(old, nw);
    }
    while (parent.childNodes.length > kids.length) parent.removeChild(parent.lastChild);
  }

  function update(old, nw) {
    if (old.nodeType === 3) {
      if (old.nodeValue !== nw.nodeValue) old.nodeValue = nw.nodeValue;
      return;
    }
    if (old.__dcKeep) return;
    for (const a of Array.from(old.attributes)) {
      if (!nw.hasAttribute(a.name)) old.removeAttribute(a.name);
    }
    for (const a of Array.from(nw.attributes)) {
      if (old.getAttribute(a.name) !== a.value) old.setAttribute(a.name, a.value);
    }
    old.__dcH = nw.__dcH;
    listen(old);
    morph(old, Array.from(nw.childNodes));
    if ('__dcValue' in nw) {
      old.__dcValue = nw.__dcValue;
      if (old.value !== nw.__dcValue) old.value = nw.__dcValue;
    }
  }

  // ---------- Mounting ----------

  const helmets = new Set();
  function addHelmet(def) {
    if (helmets.has(def.url)) return;
    helmets.add(def.url);
    const h = def.template.children.find((c) => c.tag && c.tag.toLowerCase() === 'helmet');
    if (!h) return;
    const nodes = [];
    build(h.children, {}, false, null, nodes);
    for (const n of nodes) {
      if (n.nodeType === 1) document.head.appendChild(n);
    }
  }

  function mount(def, props, host) {
    addHelmet(def);
    const inst = new def.Component();
    inst.props = props;
    const children = new Map();
    const ctx = {
      importHost(t, scope) {
        const name = attr(t, 'name');
        const childProps = {};
        for (const [k, raw] of t.attrs) {
          if (k === 'name' || k.startsWith('hint-')) continue;
          const ex = single(raw);
          childProps[k] = ex !== null ? lookup(ex, scope) : interp(raw, scope);
        }
        let entry = children.get(t);
        if (!entry) {
          const el = document.createElement('div');
          el.style.display = 'contents';
          el.__dcT = t;
          el.__dcKeep = true;
          const childDef = def.imports.get(name);
          entry = { el, inst: mount(childDef, Object.assign({}, childDef.defaults, childProps), el) };
          children.set(t, entry);
        } else {
          entry.inst.props = Object.assign({}, entry.inst.props, childProps);
          entry.inst.__dcRender();
        }
        return entry.el;
      },
    };
    let queued = false;
    const render = () => {
      queued = false;
      let vals;
      try {
        vals = inst.renderVals() || {};
      } catch (err) {
        console.error('[dc] renderVals failed', err);
        return;
      }
      const out = [];
      build(def.template.children, vals, false, ctx, out);
      morph(host, out);
    };
    inst.__dcRender = () => {
      if (!queued) {
        queued = true;
        queueMicrotask(render);
      }
    };
    render();
    if (typeof inst.componentDidMount === 'function') inst.componentDidMount();
    return inst;
  }

  function urlProps() {
    const out = {};
    for (const [k, v] of new URLSearchParams(location.search)) out[k] = v;
    return out;
  }

  async function boot() {
    try {
      const def = await loadDef(location.href.split('#')[0], new Map());
      const host = document.createElement('div');
      host.id = 'dc-root';
      document.body.appendChild(host);
      const source = document.getElementById('dc-source');
      if (source) source.remove();
      window.__dc = mount(def, Object.assign({}, def.defaults, urlProps()), host);
      document.documentElement.setAttribute('data-dc-ready', '');
    } catch (err) {
      console.error('[dc] boot failed', err);
      document.body.insertAdjacentHTML('beforeend', '<pre style="color:#bc3832;padding:16px">' + String(err && err.stack || err) + '</pre>');
    }
  }

  window.DCLogic = DCLogic;
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', boot);
  else boot();
})();
