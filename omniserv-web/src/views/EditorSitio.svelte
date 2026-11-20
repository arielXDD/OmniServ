<script lang="ts">
  import {
    ArrowLeft, Undo2, Redo2, Monitor, Tablet, Smartphone, Eye, PenLine, Plus, Layers, Palette, Copy, Trash2,
    ChevronUp, ChevronDown, GripVertical, Upload, Image as ImageIcon, X, Download, FileUp, RotateCcw, EyeOff, Check,
  } from 'lucide-svelte';
  import BlockView from '../lib/builder/BlockView.svelte';
  import {
    blockDefs, defOf, newBlock, uid, appBlockTypes, headingFonts, bodyFonts, fontsHref, themePresets, libraryPhotos, compressImage,
    type Block, type BlockType, type Page, type Field,
  } from '../lib/builder/model';
  import { presets } from '../lib/builder/presets';
  import * as siteApi from '../lib/builder/api';
  import { Globe } from 'lucide-svelte';

  // Editor visual de sitios por bloques (estilo WordPress): agregar, arrastrar, editar sobre la página,
  // subir imágenes, cambiar el diseño global, deshacer y guardar en este navegador.
  let { onBack }: { onBack?: () => void } = $props();

  const initialPreset = new URLSearchParams(location.search).get('editor') ?? 'panaderia';
  const startId = presets.some((p) => p.id === initialPreset) ? initialPreset : 'panaderia';
  let presetId = $state(startId);
  const storeKey = (id: string) => `omniserv.editor.${id}`;

  function load(id: string): Page {
    try {
      const raw = localStorage.getItem(storeKey(id));
      if (raw) return JSON.parse(raw) as Page;
    } catch { /* sin almacenamiento o dato dañado: se usa el punto de partida */ }
    return presets.find((p) => p.id === id)!.make();
  }

  let page = $state<Page>(load(startId));
  let past = $state<string[]>([]);
  let future = $state<string[]>([]);
  let selected = $state<string | null>(null);
  let device = $state<'desktop' | 'tablet' | 'phone'>('desktop');
  let preview = $state(false);
  let leftTab = $state<'add' | 'layers' | 'theme'>('add');
  let saveMsg = $state('Guardado');
  let saveError = $state('');
  let picker = $state<{ path: (string | number)[] } | null>(null);
  let confirmReset = $state(false);
  let showStarts = $state(false);

  const snap = () => JSON.stringify($state.snapshot(page));
  // Toda modificación pasa por aquí: guarda el estado anterior para deshacer y persiste.
  function commit(fn: (p: Page) => void) {
    past = [...past.slice(-59), snap()];
    future = [];
    fn(page);
    persist();
  }
  function undo() {
    if (!past.length) return;
    future = [snap(), ...future];
    page = JSON.parse(past[past.length - 1]);
    past = past.slice(0, -1);
    persist();
  }
  function redo() {
    if (!future.length) return;
    past = [...past, snap()];
    page = JSON.parse(future[0]);
    future = future.slice(1);
    persist();
  }
  let saveTimer: ReturnType<typeof setTimeout> | undefined;
  function persist() {
    saveMsg = 'Guardando…';
    clearTimeout(saveTimer);
    saveTimer = setTimeout(() => {
      try {
        localStorage.setItem(storeKey(presetId), snap());
        saveMsg = 'Guardado';
        saveError = '';
      } catch {
        saveMsg = 'Sin guardar';
        saveError = 'El navegador ya no tiene espacio. Usa imágenes más ligeras o exporta el sitio para no perderlo.';
      }
    }, 350);
  }

  const sel = $derived(page.blocks.find((b) => b.id === selected) ?? null);
  const selIndex = $derived(page.blocks.findIndex((b) => b.id === selected));
  const hfont = $derived(headingFonts.find((f) => f.id === page.theme.heading)?.family ?? headingFonts[0].family);
  const bfont = $derived(bodyFonts.find((f) => f.id === page.theme.body)?.family ?? bodyFonts[0].family);
  const btnRadius = $derived(page.theme.buttons === 'pill' ? '999px' : page.theme.buttons === 'soft' ? '10px' : '0px');
  const maxw = $derived(page.theme.width === 'narrow' ? '960px' : page.theme.width === 'wide' ? '1280px' : '1120px');
  const widths = { desktop: '100%', tablet: '820px', phone: '390px' };
  const libGroups = [
    { name: 'Secciones', defs: blockDefs.filter((x) => !appBlockTypes.includes(x.type)) },
    { name: 'Funciones', defs: blockDefs.filter((x) => appBlockTypes.includes(x.type)) },
  ];

  // ── Operaciones sobre bloques ──────────────────────────────────────────────
  function addBlock(type: BlockType, at = selIndex >= 0 ? selIndex + 1 : page.blocks.length) {
    const b = newBlock(type);
    commit((p) => p.blocks.splice(at, 0, b));
    selected = b.id;
    requestAnimationFrame(() => document.getElementById(`slot-${b.id}`)?.scrollIntoView({ behavior: 'smooth', block: 'center' }));
  }
  function move(id: string, to: number) {
    const from = page.blocks.findIndex((b) => b.id === id);
    if (from < 0 || to < 0 || to > page.blocks.length) return;
    commit((p) => {
      const [b] = p.blocks.splice(from, 1);
      p.blocks.splice(to > from ? to - 1 : to, 0, b);
    });
  }
  function duplicate(id: string) {
    const i = page.blocks.findIndex((b) => b.id === id);
    const copy: Block = { ...JSON.parse(JSON.stringify($state.snapshot(page.blocks[i]))), id: uid() };
    commit((p) => p.blocks.splice(i + 1, 0, copy));
    selected = copy.id;
  }
  function remove(id: string) {
    const i = page.blocks.findIndex((b) => b.id === id);
    commit((p) => p.blocks.splice(i, 1));
    selected = page.blocks[Math.min(i, page.blocks.length - 1)]?.id ?? null;
  }
  function setPath(obj: any, path: (string | number)[], value: any) {
    let o = obj;
    for (const k of path.slice(0, -1)) o = o[k];
    o[path[path.length - 1]] = value;
  }
  function setData(id: string, path: (string | number)[], value: any) {
    const b = page.blocks.find((x) => x.id === id);
    if (!b) return;
    let cur: any = b.data;
    for (const k of path) cur = cur?.[k];
    if (cur === value) return;
    commit(() => setPath(b.data, path, value));
  }
  function setStyle<K extends keyof Block['style']>(key: K, value: Block['style'][K]) {
    if (!sel) return;
    const id = sel.id;
    commit((p) => { p.blocks.find((b) => b.id === id)!.style[key] = value; });
  }
  function setTheme<K extends keyof Page['theme']>(key: K, value: Page['theme'][K]) {
    commit((p) => { p.theme[key] = value; });
  }
  function listOp(field: string, op: 'add' | 'up' | 'down' | 'del', i = 0, add?: Record<string, string>) {
    if (!sel) return;
    const id = sel.id;
    commit((p) => {
      const arr: any[] = p.blocks.find((b) => b.id === id)!.data[field];
      if (op === 'add') arr.push({ ...add });
      if (op === 'del') arr.splice(i, 1);
      if (op === 'up' && i > 0) [arr[i - 1], arr[i]] = [arr[i], arr[i - 1]];
      if (op === 'down' && i < arr.length - 1) [arr[i + 1], arr[i]] = [arr[i], arr[i + 1]];
    });
  }

  // ── Imágenes ───────────────────────────────────────────────────────────────
  let uploadErr = $state('');
  async function upload(e: Event, path: (string | number)[]) {
    const input = e.currentTarget as HTMLInputElement;
    const file = input.files?.[0];
    input.value = '';
    uploadErr = '';
    if (!file || !sel) return;
    if (!file.type.startsWith('image/')) { uploadErr = 'Elige un archivo de imagen (JPG, PNG o WebP).'; return; }
    if (file.size > 12_000_000) { uploadErr = 'La imagen pesa más de 12 MB.'; return; }
    try { setData(sel.id, path, await compressImage(file)); }
    catch { uploadErr = 'No se pudo leer la imagen.'; }
  }
  function pickLibrary(src: string) {
    if (sel && picker) setData(sel.id, picker.path, src);
    picker = null;
  }

  // ── Arrastrar y soltar ─────────────────────────────────────────────────────
  let drag = $state<{ kind: 'new'; type: BlockType } | { kind: 'move'; id: string } | null>(null);
  let dropAt = $state<number | null>(null);
  function dragStart(e: DragEvent, d: NonNullable<typeof drag>) {
    drag = d;
    e.dataTransfer?.setData('text/plain', d.kind === 'new' ? d.type : d.id);
    if (e.dataTransfer) e.dataTransfer.effectAllowed = d.kind === 'new' ? 'copy' : 'move';
  }
  function overSlot(e: DragEvent, i: number) {
    if (!drag) return;
    e.preventDefault();
    const r = (e.currentTarget as HTMLElement).getBoundingClientRect();
    dropAt = e.clientY < r.top + r.height / 2 ? i : i + 1;
  }
  function drop(e: DragEvent) {
    e.preventDefault();
    if (drag && dropAt !== null) {
      if (drag.kind === 'new') addBlock(drag.type, dropAt);
      else move(drag.id, dropAt);
    }
    drag = null;
    dropAt = null;
  }
  const dragEnd = () => { drag = null; dropAt = null; };

  // ── Archivo: exportar, importar y reiniciar ────────────────────────────────
  function exportJson() {
    const blob = new Blob([snap()], { type: 'application/json' });
    const a = document.createElement('a');
    a.href = URL.createObjectURL(blob);
    a.download = `${(page.theme.name || 'sitio').toLowerCase().replace(/\W+/g, '-')}.json`;
    a.click();
    URL.revokeObjectURL(a.href);
  }
  let importErr = $state('');
  async function importJson(e: Event) {
    const input = e.currentTarget as HTMLInputElement;
    const file = input.files?.[0];
    input.value = '';
    importErr = '';
    if (!file) return;
    try {
      const data = JSON.parse(await file.text());
      if (!data?.theme || !Array.isArray(data.blocks) || !data.blocks.every((b: any) => blockDefs.some((d) => d.type === b?.type))) throw new Error();
      commit((p) => { p.theme = data.theme; p.blocks = data.blocks.map((b: any) => ({ ...b, id: uid() })); });
      selected = null;
    } catch { importErr = 'Ese archivo no es un sitio exportado de este editor.'; }
  }
  function startFrom(id: string) {
    presetId = id;
    history.replaceState(history.state, '', `?editor=${id}`);
    page = load(id);
    past = []; future = []; selected = null; showStarts = false; saveMsg = 'Guardado';
  }
  function resetPage() {
    commit((p) => { const fresh = presets.find((x) => x.id === presetId)!.make(); p.theme = fresh.theme; p.blocks = fresh.blocks; });
    selected = null;
    confirmReset = false;
  }

  // ── Publicar en el sitio del negocio ─────────────────────────────────────
  // El token vive solo en memoria de esta pestaña; nunca se guarda en el navegador.
  let pub = $state<{
    open: boolean; step: 'login' | 'mfa' | 'ready'; email: string; pass: string; code: string; mfaToken: string;
    token: string; slug: string; hasDraft: boolean; published: boolean; busy: string; error: string; done: string;
  }>({ open: false, step: 'login', email: '', pass: '', code: '', mfaToken: '', token: '', slug: '', hasDraft: false, published: false, busy: '', error: '', done: '' });
  const siteUrl = $derived(pub.slug ? `${location.origin}/?sitio=${pub.slug}` : '');
  async function afterLogin(token: string) {
    const info = await siteApi.getSite(token);
    pub.token = token; pub.slug = info.slug; pub.hasDraft = !!info.draft; pub.published = info.published; pub.step = 'ready'; pub.pass = ''; pub.code = '';
  }
  async function pubLogin(e: SubmitEvent) {
    e.preventDefault();
    pub.error = ''; pub.busy = 'Entrando…';
    try {
      const r = await siteApi.login(pub.email.trim(), pub.pass);
      if ('token' in r) await afterLogin(r.token);
      else if ('mfaToken' in r) { pub.mfaToken = r.mfaToken; pub.step = 'mfa'; }
      else pub.error = 'Tu cuenta debe activar la verificación en dos pasos desde el punto de venta antes de publicar.';
    } catch (x) {
      const err = x as siteApi.ApiError;
      pub.error = err.status === 403 ? 'Tu plan no incluye Escaparate o tu usuario no es dueño ni administrador.' : err.message;
    } finally { pub.busy = ''; }
  }
  async function pubMfa(e: SubmitEvent) {
    e.preventDefault();
    pub.error = ''; pub.busy = 'Verificando…';
    try { await afterLogin(await siteApi.loginMfa(pub.mfaToken, pub.code.trim())); }
    catch (x) { pub.error = (x as Error).message; }
    finally { pub.busy = ''; }
  }
  async function pubPublish() {
    pub.error = ''; pub.done = '';
    try {
      pub.busy = 'Subiendo imágenes…';
      const ready = await siteApi.uploadImages(pub.token, $state.snapshot(page) as Page, (d, t) => { if (t) pub.busy = `Subiendo imágenes ${d} de ${t}…`; });
      // Las imágenes ya viven en el servidor: el diseño local se queda con sus direcciones (pesa menos).
      commit((p) => { p.theme = ready.theme; p.blocks = ready.blocks; });
      pub.busy = 'Guardando…';
      await siteApi.saveDraft(pub.token, ready);
      pub.busy = 'Publicando…';
      await siteApi.publish(pub.token);
      pub.published = true; pub.hasDraft = true;
      pub.done = 'Tu sitio está publicado.';
    } catch (x) {
      const err = x as siteApi.ApiError;
      pub.error = err.status === 401 ? 'La sesión expiró: vuelve a iniciar sesión.' : err.message;
      if (err.status === 401) pub.step = 'login';
    } finally { pub.busy = ''; }
  }
  async function pubLoad() {
    pub.error = ''; pub.busy = 'Cargando…';
    try {
      const info = await siteApi.getSite(pub.token);
      if (info.draft) { commit((p) => { p.theme = info.draft!.theme; p.blocks = info.draft!.blocks; }); selected = null; pub.done = 'Se cargó el sitio guardado de tu negocio.'; }
    } catch (x) { pub.error = (x as Error).message; }
    finally { pub.busy = ''; }
  }
  async function pubUnpublish() {
    pub.error = ''; pub.busy = 'Despublicando…';
    try { await siteApi.unpublish(pub.token); pub.published = false; pub.done = 'El sitio ya no es visible para tus clientes.'; }
    catch (x) { pub.error = (x as Error).message; }
    finally { pub.busy = ''; }
  }

  function onKey(e: KeyboardEvent) {
    const t = e.target as HTMLElement;
    const typing = t.isContentEditable || ['INPUT', 'TEXTAREA', 'SELECT'].includes(t.tagName);
    const mod = e.ctrlKey || e.metaKey;
    if (mod && e.key.toLowerCase() === 'z' && !typing) { e.preventDefault(); e.shiftKey ? redo() : undo(); }
    else if (mod && e.key.toLowerCase() === 'y' && !typing) { e.preventDefault(); redo(); }
    else if (mod && e.key.toLowerCase() === 'd' && sel && !typing) { e.preventDefault(); duplicate(sel.id); }
    else if ((e.key === 'Delete' || e.key === 'Backspace') && sel && !typing) { e.preventDefault(); remove(sel.id); }
    else if (e.key === 'Escape' && !typing) { selected = null; picker = null; }
  }
  const fieldValue = (f: Field) => (sel ? sel.data[f.key] : '');
</script>

<svelte:head><link rel="stylesheet" href={fontsHref} /></svelte:head>
<svelte:window onkeydown={onKey} />

<div class="ed" class:previewing={preview}>
  <header class="bar">
    <div class="bar-l">
      <button type="button" class="ib" onclick={() => onBack?.()} title="Volver a plantillas" aria-label="Volver a plantillas"><ArrowLeft size={18} /></button>
      <input class="name" value={page.theme.name} aria-label="Nombre del sitio" onchange={(e) => setTheme('name', (e.currentTarget as HTMLInputElement).value)} />
      <span class="save" class:err={!!saveError} title={saveError}>{#if saveMsg === 'Guardado'}<Check size={14} />{/if}{saveMsg}</span>
    </div>
    <div class="bar-c" role="radiogroup" aria-label="Tamaño de pantalla">
      <button type="button" role="radio" aria-checked={device === 'desktop'} onclick={() => (device = 'desktop')} title="Escritorio"><Monitor size={17} /></button>
      <button type="button" role="radio" aria-checked={device === 'tablet'} onclick={() => (device = 'tablet')} title="Tablet"><Tablet size={17} /></button>
      <button type="button" role="radio" aria-checked={device === 'phone'} onclick={() => (device = 'phone')} title="Celular"><Smartphone size={17} /></button>
    </div>
    <div class="bar-r">
      <button type="button" class="ib" onclick={undo} disabled={!past.length} title="Deshacer (Ctrl+Z)" aria-label="Deshacer"><Undo2 size={17} /></button>
      <button type="button" class="ib" onclick={redo} disabled={!future.length} title="Rehacer (Ctrl+Shift+Z)" aria-label="Rehacer"><Redo2 size={17} /></button>
      <div class="menu-wrap">
        <button type="button" class="tb" onclick={() => (showStarts = !showStarts)} aria-expanded={showStarts}>Empezar desde…</button>
        {#if showStarts}
          <div class="menu" role="menu">
            {#each presets as p (p.id)}
              <button type="button" role="menuitem" class:on={presetId === p.id} onclick={() => startFrom(p.id)}><strong>{p.label}</strong><small>{p.hint}</small></button>
            {/each}
          </div>
        {/if}
      </div>
      <button type="button" class="tb" onclick={() => (pub.open = true)}><Globe size={15} /> Publicar</button>
      <button type="button" class="tb primary" onclick={() => { preview = !preview; selected = null; }}>
        {#if preview}<PenLine size={16} /> Editar{:else}<Eye size={16} /> Vista previa{/if}
      </button>
    </div>
  </header>

  <div class="body">
    {#if !preview}
      <aside class="left" aria-label="Herramientas">
        <div class="tabs" role="tablist">
          <button type="button" role="tab" aria-selected={leftTab === 'add'} onclick={() => (leftTab = 'add')}><Plus size={15} /> Agregar</button>
          <button type="button" role="tab" aria-selected={leftTab === 'layers'} onclick={() => (leftTab = 'layers')}><Layers size={15} /> Capas</button>
          <button type="button" role="tab" aria-selected={leftTab === 'theme'} onclick={() => (leftTab = 'theme')}><Palette size={15} /> Diseño</button>
        </div>

        {#if leftTab === 'add'}
          <p class="help">Arrastra un bloque a la página o tócalo para agregarlo {sel ? 'debajo del seleccionado' : 'al final'}.</p>
          {#each libGroups as g (g.name)}
          <h3 class="lib-h">{g.name}</h3>
          <div class="lib">
            {#each g.defs as d (d.type)}
              <button type="button" class="tile" draggable="true" ondragstart={(e) => dragStart(e, { kind: 'new', type: d.type })} ondragend={dragEnd} onclick={() => addBlock(d.type)}>
                <span class="tile-ico ico-{d.type}" aria-hidden="true"></span>
                <strong>{d.label}</strong>
                <small>{d.hint}</small>
              </button>
            {/each}
          </div>
          {/each}
        {:else if leftTab === 'layers'}
          <p class="help">Arrastra para cambiar el orden. El ojo oculta el bloque en celular.</p>
          <ol class="layers">
            {#each page.blocks as b, i (b.id)}
              <li class:on={selected === b.id} class:drop-before={drag?.kind === 'move' && dropAt === i} class:drop-after={drag?.kind === 'move' && dropAt === i + 1 && i === page.blocks.length - 1}
                draggable="true" ondragstart={(e) => dragStart(e, { kind: 'move', id: b.id })} ondragend={dragEnd} ondragover={(e) => overSlot(e, i)} ondrop={drop}>
                <span class="grip" aria-hidden="true"><GripVertical size={14} /></span>
                <button type="button" class="ly-name" onclick={() => { selected = b.id; document.getElementById(`slot-${b.id}`)?.scrollIntoView({ behavior: 'smooth', block: 'center' }); }}>
                  {defOf(b.type).label}<small>{b.data.title || b.data.place || b.data.text || ''}</small>
                </button>
                <button type="button" class="mini" onclick={() => { selected = b.id; setStyle('hidePhone', !b.style.hidePhone); }} title={b.style.hidePhone ? 'Mostrar en celular' : 'Ocultar en celular'} aria-label="Ocultar en celular">
                  {#if b.style.hidePhone}<EyeOff size={14} />{:else}<Eye size={14} />{/if}
                </button>
                <button type="button" class="mini" onclick={() => move(b.id, i - 1)} disabled={i === 0} aria-label="Subir"><ChevronUp size={14} /></button>
                <button type="button" class="mini" onclick={() => move(b.id, i + 2)} disabled={i === page.blocks.length - 1} aria-label="Bajar"><ChevronDown size={14} /></button>
              </li>
            {/each}
          </ol>
        {:else}
          <div class="group">
            <h3>Colores</h3>
            <div class="swatches">
              {#each themePresets as t (t.id)}
                <button type="button" class="sw" class:on={page.theme.ink === t.ink && page.theme.paper === t.paper && page.theme.accent === t.accent}
                  onclick={() => commit((p) => { p.theme.ink = t.ink; p.theme.paper = t.paper; p.theme.accent = t.accent; })} title={t.label}>
                  <span style="background: {t.paper}"></span><span style="background: {t.ink}"></span><span style="background: {t.accent}"></span>
                  <small>{t.label}</small>
                </button>
              {/each}
            </div>
            <div class="pickers">
              <label><input type="color" value={page.theme.ink} onchange={(e) => setTheme('ink', (e.currentTarget as HTMLInputElement).value)} />Texto</label>
              <label><input type="color" value={page.theme.paper} onchange={(e) => setTheme('paper', (e.currentTarget as HTMLInputElement).value)} />Fondo</label>
              <label><input type="color" value={page.theme.accent} onchange={(e) => setTheme('accent', (e.currentTarget as HTMLInputElement).value)} />Acento</label>
            </div>
          </div>
          <div class="group">
            <h3>Tipografía</h3>
            <label class="f"><span>Títulos</span>
              <select value={page.theme.heading} onchange={(e) => setTheme('heading', (e.currentTarget as HTMLSelectElement).value)}>
                {#each headingFonts as f (f.id)}<option value={f.id}>{f.label}</option>{/each}
              </select>
            </label>
            <label class="f"><span>Texto</span>
              <select value={page.theme.body} onchange={(e) => setTheme('body', (e.currentTarget as HTMLSelectElement).value)}>
                {#each bodyFonts as f (f.id)}<option value={f.id}>{f.label}</option>{/each}
              </select>
            </label>
            <p class="font-demo" style="font-family: {hfont}">Aa Pan de masa madre</p>
          </div>
          <div class="group">
            <h3>Formas</h3>
            <label class="f"><span>Esquinas · {page.theme.radius}px</span><input type="range" min="0" max="24" value={page.theme.radius} onchange={(e) => setTheme('radius', +(e.currentTarget as HTMLInputElement).value)} /></label>
            <div class="seg" role="radiogroup" aria-label="Botones">
              {#each [['pill', 'Píldora'], ['soft', 'Suave'], ['square', 'Recto']] as [v, l] (v)}
                <button type="button" role="radio" aria-checked={page.theme.buttons === v} onclick={() => setTheme('buttons', v as Page['theme']['buttons'])}>{l}</button>
              {/each}
            </div>
            <div class="seg" role="radiogroup" aria-label="Ancho del contenido">
              {#each [['narrow', 'Angosto'], ['normal', 'Normal'], ['wide', 'Amplio']] as [v, l] (v)}
                <button type="button" role="radio" aria-checked={page.theme.width === v} onclick={() => setTheme('width', v as Page['theme']['width'])}>{l}</button>
              {/each}
            </div>
          </div>
          <div class="group">
            <h3>Archivo</h3>
            <button type="button" class="row-btn" onclick={exportJson}><Download size={15} /> Exportar sitio (.json)</button>
            <label class="row-btn"><FileUp size={15} /> Importar sitio<input type="file" accept="application/json" onchange={importJson} hidden /></label>
            {#if importErr}<p class="err-msg">{importErr}</p>{/if}
            {#if confirmReset}
              <div class="confirm"><span>¿Volver al diseño original? Se pierden tus cambios.</span><button type="button" class="tb danger" onclick={resetPage}>Sí, restablecer</button><button type="button" class="tb" onclick={() => (confirmReset = false)}>Cancelar</button></div>
            {:else}
              <button type="button" class="row-btn" onclick={() => (confirmReset = true)}><RotateCcw size={15} /> Restablecer diseño original</button>
            {/if}
          </div>
        {/if}
        {#if saveError}<p class="err-msg">{saveError}</p>{/if}
      </aside>
    {/if}

    <main class="stage" ondragover={(e) => { if (drag) e.preventDefault(); }} ondrop={drop}>
      <div
        class="page"
        style="width: {widths[device]}; --ink: {page.theme.ink}; --paper: {page.theme.paper}; --accent: {page.theme.accent}; --hfont: {hfont}; --bfont: {bfont}; --radius: {page.theme.radius}px; --btn-radius: {btnRadius}; --maxw: {maxw}; --hweight: {page.theme.heading === 'archivo' || page.theme.heading === 'bricolage' ? 650 : 500};"
      >
        <div class="page-in" class:arch={page.theme.heading === 'archivo'}>
          {#each page.blocks as b, i (b.id)}
            {#if !preview}
              <!-- svelte-ignore a11y_click_events_have_key_events, a11y_no_static_element_interactions -->
              <div id="slot-{b.id}" class="slot" class:on={selected === b.id} class:dim-phone={b.style.hidePhone} class:dim-desk={b.style.hideDesktop}
                class:drop-before={drag && dropAt === i} class:drop-after={drag && dropAt === i + 1 && i === page.blocks.length - 1}
                ondragover={(e) => overSlot(e, i)} onclick={() => (selected = b.id)}>
                <div class="tools" role="toolbar" aria-label="Acciones de {defOf(b.type).label}">
                  <span class="t-name" draggable="true" ondragstart={(e) => dragStart(e, { kind: 'move', id: b.id })} ondragend={dragEnd} title="Arrastra para mover"><GripVertical size={13} />{defOf(b.type).label}</span>
                  <button type="button" onclick={(e) => { e.stopPropagation(); move(b.id, i - 1); }} disabled={i === 0} title="Subir" aria-label="Subir"><ChevronUp size={15} /></button>
                  <button type="button" onclick={(e) => { e.stopPropagation(); move(b.id, i + 2); }} disabled={i === page.blocks.length - 1} title="Bajar" aria-label="Bajar"><ChevronDown size={15} /></button>
                  <button type="button" onclick={(e) => { e.stopPropagation(); duplicate(b.id); }} title="Duplicar (Ctrl+D)" aria-label="Duplicar"><Copy size={14} /></button>
                  <button type="button" onclick={(e) => { e.stopPropagation(); remove(b.id); }} title="Eliminar (Supr)" aria-label="Eliminar"><Trash2 size={14} /></button>
                </div>
                <BlockView block={b} editing onText={(path, v) => setData(b.id, path, v)} />
              </div>
            {:else}
              <BlockView block={b} />
            {/if}
          {/each}
          {#if !preview}
            <div class="end" class:drop-before={drag && dropAt === page.blocks.length && page.blocks.length === 0}>
              <button type="button" onclick={() => { selected = null; leftTab = 'add'; }}><Plus size={16} /> Agregar bloque</button>
            </div>
          {/if}
          <footer class="site-foot">{page.theme.name} · Hecho con OmniServ</footer>
        </div>
      </div>
    </main>

    {#if !preview}
      <aside class="right" aria-label="Propiedades">
        {#if sel}
          <div class="r-head">
            <h2>{defOf(sel.type).label}</h2>
            <button type="button" class="ib" onclick={() => (selected = null)} aria-label="Cerrar propiedades"><X size={17} /></button>
          </div>
          <p class="help">También puedes escribir directo sobre la página.</p>
          {#each defOf(sel.type).fields as f (f.key)}
            {#if f.kind === 'list'}
              <div class="group">
                <h3>{f.label}</h3>
                {#each (fieldValue(f) as Record<string, string>[]) as it, i (i)}
                  <details class="item" open={i === 0}>
                    <summary>{it.title || it.name || it.q || it.day || it.label || it.alt || `Elemento ${i + 1}`}</summary>
                    {#each f.item as sf (sf.key)}
                      {#if sf.kind === 'image'}
                        <div class="f">
                          <span>{sf.label}</span>
                          <div class="img-field">
                            {#if it[sf.key]}<img src={it[sf.key]} alt="" />{:else}<span class="noimg"><ImageIcon size={18} /></span>{/if}
                            <div class="img-actions">
                              <label class="tb"><Upload size={14} /> Subir<input type="file" accept="image/*" hidden onchange={(e) => upload(e, [f.key, i, sf.key])} /></label>
                              <button type="button" class="tb" onclick={() => (picker = { path: [f.key, i, sf.key] })}>Biblioteca</button>
                            </div>
                          </div>
                        </div>
                      {:else}
                        <label class="f"><span>{sf.label}</span>
                          {#if sf.kind === 'textarea'}<textarea rows="2" value={it[sf.key]} onchange={(e) => setData(sel!.id, [f.key, i, sf.key], (e.currentTarget as HTMLTextAreaElement).value)}></textarea>
                          {:else}<input value={it[sf.key]} onchange={(e) => setData(sel!.id, [f.key, i, sf.key], (e.currentTarget as HTMLInputElement).value)} />{/if}
                        </label>
                      {/if}
                    {/each}
                    <div class="item-actions">
                      <button type="button" class="mini" onclick={() => listOp(f.key, 'up', i)} disabled={i === 0} aria-label="Subir"><ChevronUp size={14} /></button>
                      <button type="button" class="mini" onclick={() => listOp(f.key, 'down', i)} aria-label="Bajar"><ChevronDown size={14} /></button>
                      <button type="button" class="mini danger" onclick={() => listOp(f.key, 'del', i)} aria-label="Quitar"><Trash2 size={14} /></button>
                    </div>
                  </details>
                {/each}
                <button type="button" class="row-btn" onclick={() => listOp(f.key, 'add', 0, f.add)}><Plus size={15} /> Agregar</button>
              </div>
            {:else if f.kind === 'image'}
              <div class="f">
                <span>{f.label}</span>
                <div class="img-field">
                  {#if fieldValue(f)}<img src={fieldValue(f)} alt="" />{:else}<span class="noimg"><ImageIcon size={18} /></span>{/if}
                  <div class="img-actions">
                    <label class="tb"><Upload size={14} /> Subir<input type="file" accept="image/*" hidden onchange={(e) => upload(e, [f.key])} /></label>
                    <button type="button" class="tb" onclick={() => (picker = { path: [f.key] })}>Biblioteca</button>
                    {#if fieldValue(f)}<button type="button" class="tb" onclick={() => setData(sel!.id, [f.key], '')}>Quitar</button>{/if}
                  </div>
                </div>
              </div>
            {:else if f.kind === 'select'}
              <label class="f"><span>{f.label}</span>
                <select value={fieldValue(f)} onchange={(e) => setData(sel!.id, [f.key], (e.currentTarget as HTMLSelectElement).value)}>
                  {#each f.options as o (o.value)}<option value={o.value}>{o.label}</option>{/each}
                </select>
              </label>
            {:else}
              <label class="f"><span>{f.label}</span>
                {#if f.kind === 'textarea'}<textarea rows="3" value={fieldValue(f)} onchange={(e) => setData(sel!.id, [f.key], (e.currentTarget as HTMLTextAreaElement).value)}></textarea>
                {:else}<input type={f.kind === 'url' ? 'url' : 'text'} value={fieldValue(f)} onchange={(e) => setData(sel!.id, [f.key], (e.currentTarget as HTMLInputElement).value)} />{/if}
              </label>
            {/if}
          {/each}
          {#if uploadErr}<p class="err-msg">{uploadErr}</p>{/if}

          <div class="group">
            <h3>Estilo del bloque</h3>
            <span class="lbl">Fondo</span>
            <div class="seg four" role="radiogroup" aria-label="Fondo">
              {#each [['page', 'Página'], ['soft', 'Suave'], ['ink', 'Oscuro'], ['accent', 'Acento']] as [v, l] (v)}
                <button type="button" role="radio" aria-checked={sel.style.bg === v} onclick={() => setStyle('bg', v as Block['style']['bg'])}>{l}</button>
              {/each}
            </div>
            <span class="lbl">Alineación</span>
            <div class="seg" role="radiogroup" aria-label="Alineación">
              <button type="button" role="radio" aria-checked={sel.style.align === 'left'} onclick={() => setStyle('align', 'left')}>Izquierda</button>
              <button type="button" role="radio" aria-checked={sel.style.align === 'center'} onclick={() => setStyle('align', 'center')}>Centro</button>
            </div>
            <span class="lbl">Espacio</span>
            <div class="seg" role="radiogroup" aria-label="Espacio">
              {#each [['s', 'Poco'], ['m', 'Normal'], ['l', 'Mucho']] as [v, l] (v)}
                <button type="button" role="radio" aria-checked={sel.style.space === v} onclick={() => setStyle('space', v as Block['style']['space'])}>{l}</button>
              {/each}
            </div>
            <label class="check"><input type="checkbox" checked={sel.style.hidePhone} onchange={(e) => setStyle('hidePhone', (e.currentTarget as HTMLInputElement).checked)} /> Ocultar en celular</label>
            <label class="check"><input type="checkbox" checked={sel.style.hideDesktop} onchange={(e) => setStyle('hideDesktop', (e.currentTarget as HTMLInputElement).checked)} /> Ocultar en computadora</label>
          </div>
          <div class="r-actions">
            <button type="button" class="tb" onclick={() => duplicate(sel!.id)}><Copy size={14} /> Duplicar</button>
            <button type="button" class="tb danger" onclick={() => remove(sel!.id)}><Trash2 size={14} /> Eliminar</button>
          </div>
        {:else}
          <div class="r-empty">
            <h2>Nada seleccionado</h2>
            <p>Toca un bloque de la página para editar su contenido, sus imágenes y su estilo.</p>
            <ul>
              <li><kbd>Ctrl</kbd> + <kbd>Z</kbd> deshace</li>
              <li><kbd>Ctrl</kbd> + <kbd>D</kbd> duplica el bloque</li>
              <li><kbd>Supr</kbd> elimina el bloque</li>
              <li><kbd>Esc</kbd> quita la selección</li>
            </ul>
            <p class="fine">Los cambios se guardan solos en este navegador. Exporta el sitio para llevarlo a otro equipo.</p>
          </div>
        {/if}
      </aside>
    {/if}
  </div>

  {#if pub.open}
    <div class="overlay" role="presentation" onclick={() => (pub.open = false)}>
      <!-- svelte-ignore a11y_click_events_have_key_events, a11y_no_noninteractive_element_interactions -->
      <div class="dialog narrow" role="dialog" aria-modal="true" aria-labelledby="pub-t" tabindex="-1" onclick={(e) => e.stopPropagation()}>
        <div class="r-head"><h2 id="pub-t">Publicar el sitio de tu negocio</h2><button type="button" class="ib" onclick={() => (pub.open = false)} aria-label="Cerrar"><X size={17} /></button></div>
        {#if pub.step === 'login'}
          <p class="help">Entra con la cuenta de dueño o administrador de tu negocio en OmniServ.</p>
          <form class="pub-form" onsubmit={pubLogin}>
            <label class="f"><span>Correo</span><input type="email" bind:value={pub.email} autocomplete="username" required /></label>
            <label class="f"><span>Contraseña</span><input type="password" bind:value={pub.pass} autocomplete="current-password" required /></label>
            <button type="submit" class="tb primary big" disabled={!!pub.busy}>{pub.busy || 'Entrar'}</button>
          </form>
        {:else if pub.step === 'mfa'}
          <p class="help">Escribe el código de 6 dígitos de tu app de verificación.</p>
          <form class="pub-form" onsubmit={pubMfa}>
            <label class="f"><span>Código</span><input bind:value={pub.code} inputmode="numeric" autocomplete="one-time-code" maxlength="8" required /></label>
            <button type="submit" class="tb primary big" disabled={!!pub.busy}>{pub.busy || 'Verificar'}</button>
          </form>
        {:else}
          <dl class="pub-info">
            <div><dt>Dirección</dt><dd><a href={siteUrl} target="_blank" rel="noopener">{siteUrl}</a></dd></div>
            <div><dt>Estado</dt><dd>{pub.published ? 'Publicado' : 'Sin publicar'}</dd></div>
          </dl>
          <div class="pub-actions">
            <button type="button" class="tb primary big" onclick={pubPublish} disabled={!!pub.busy}>{pub.busy || 'Guardar y publicar este diseño'}</button>
            {#if pub.hasDraft}<button type="button" class="tb" onclick={pubLoad} disabled={!!pub.busy}>Traer el sitio guardado de mi negocio</button>{/if}
            {#if pub.published}<button type="button" class="tb danger" onclick={pubUnpublish} disabled={!!pub.busy}>Despublicar</button>{/if}
          </div>
          <p class="fine">Las imágenes que subiste se guardan en el servidor de OmniServ. Las solicitudes de tus formularios llegan a tu panel.</p>
        {/if}
        {#if pub.error}<p class="err-msg" role="alert">{pub.error}</p>{/if}
        {#if pub.done}<p class="ok-msg" role="status">{pub.done} {#if pub.published}<a href={siteUrl} target="_blank" rel="noopener">Ver sitio</a>{/if}</p>{/if}
      </div>
    </div>
  {/if}

  {#if picker}
    <div class="overlay" role="presentation" onclick={() => (picker = null)}>
      <!-- svelte-ignore a11y_click_events_have_key_events, a11y_no_noninteractive_element_interactions -->
      <div class="dialog" role="dialog" aria-modal="true" aria-labelledby="lib-t" tabindex="-1" onclick={(e) => e.stopPropagation()}>
        <div class="r-head"><h2 id="lib-t">Biblioteca de fotos</h2><button type="button" class="ib" onclick={() => (picker = null)} aria-label="Cerrar"><X size={17} /></button></div>
        <div class="lib-grid">
          {#each libraryPhotos as src (src)}<button type="button" onclick={() => pickLibrary(src)}><img src={src} alt="" loading="lazy" /></button>{/each}
        </div>
        <p class="fine">Fotos de ejemplo con licencia libre (Wikimedia Commons). Para tu sitio, sube las tuyas.</p>
      </div>
    </div>
  {/if}
</div>

<style>
  .ed { --ui: 'Inter Tight', system-ui, sans-serif; --l: #e4e4e0; --t2: #5d5f63; --hi: #2563eb; position: fixed; inset: 0; display: flex; flex-direction: column; background: #e9e9e6; color: #18191b; font-family: var(--ui); font-size: 14px; }
  :is(button, input, select, textarea, label):focus-visible { outline: 2px solid var(--hi); outline-offset: 2px; }
  button { font-family: inherit; }
  .bar { display: grid; grid-template-columns: 1fr auto 1fr; align-items: center; gap: 12px; height: 56px; padding: 0 12px; background: #fff; border-bottom: 1px solid var(--l); flex: none; }
  .bar-l, .bar-r { display: flex; align-items: center; gap: 6px; min-width: 0; }
  .bar-r { justify-content: flex-end; }
  .name { min-width: 0; width: 200px; min-height: 36px; padding: 0 8px; border: 1px solid transparent; border-radius: 8px; background: transparent; font: 600 15px var(--ui); color: inherit; box-shadow: none; }
  .name:hover { border-color: var(--l); }
  .name:focus { border-color: var(--hi); box-shadow: none; }
  .save { display: inline-flex; align-items: center; gap: 4px; font-size: 12.5px; color: var(--t2); white-space: nowrap; }
  .save.err { color: #b42318; }
  .bar-c { display: inline-flex; gap: 2px; padding: 3px; border-radius: 10px; background: #f1f1ee; }
  .bar-c button { display: grid; place-items: center; width: 40px; height: 32px; border: 0; border-radius: 8px; background: transparent; color: var(--t2); cursor: pointer; }
  .bar-c button[aria-checked='true'] { background: #fff; color: #18191b; box-shadow: 0 1px 2px rgba(0, 0, 0, 0.12); }
  .ib { display: grid; place-items: center; width: 36px; height: 36px; border: 0; border-radius: 8px; background: transparent; color: inherit; cursor: pointer; }
  .ib:hover:not(:disabled) { background: #f1f1ee; }
  .ib:disabled { opacity: 0.35; cursor: not-allowed; }
  .tb { display: inline-flex; align-items: center; gap: 6px; min-height: 34px; padding: 0 12px; border: 1px solid var(--l); border-radius: 8px; background: #fff; color: inherit; font: 500 13px var(--ui); cursor: pointer; white-space: nowrap; }
  .tb:hover { border-color: #c9c9c4; }
  .tb.primary { background: #18191b; border-color: #18191b; color: #fff; }
  .tb.primary:hover { background: #303235; }
  .tb.danger { color: #b42318; }
  .menu-wrap { position: relative; }
  .menu { position: absolute; right: 0; top: calc(100% + 6px); z-index: 30; display: grid; width: 260px; padding: 6px; background: #fff; border: 1px solid var(--l); border-radius: 12px; box-shadow: 0 20px 40px -20px rgba(0, 0, 0, 0.35); }
  .menu button { display: flex; flex-direction: column; align-items: flex-start; padding: 10px 12px; border: 0; border-radius: 8px; background: transparent; text-align: left; cursor: pointer; }
  .menu button:hover, .menu button.on { background: #f1f1ee; }
  .menu small { color: var(--t2); font-size: 12px; }

  .body { flex: 1; min-height: 0; display: grid; grid-template-columns: 290px minmax(0, 1fr) 320px; }
  .previewing .body { grid-template-columns: minmax(0, 1fr); }
  .left, .right { min-height: 0; overflow-y: auto; padding: 14px; background: #fff; scrollbar-width: thin; }
  .left { border-right: 1px solid var(--l); }
  .right { border-left: 1px solid var(--l); }
  .tabs { display: grid; grid-template-columns: repeat(3, 1fr); gap: 2px; padding: 3px; margin-bottom: 12px; border-radius: 10px; background: #f1f1ee; }
  .tabs button { display: inline-flex; align-items: center; justify-content: center; gap: 5px; min-height: 34px; border: 0; border-radius: 8px; background: transparent; color: var(--t2); font: 500 12.5px var(--ui); cursor: pointer; }
  .tabs button[aria-selected='true'] { background: #fff; color: #18191b; box-shadow: 0 1px 2px rgba(0, 0, 0, 0.12); }
  .help { margin: 0 0 12px; font-size: 12.5px; line-height: 1.45; color: var(--t2); }
  .lib { display: grid; grid-template-columns: 1fr 1fr; gap: 8px; }
  .tile { display: flex; flex-direction: column; align-items: flex-start; gap: 3px; padding: 10px; border: 1px solid var(--l); border-radius: 10px; background: #fff; text-align: left; cursor: grab; transition: border-color 150ms, transform 120ms, box-shadow 150ms; }
  .tile:hover { border-color: #c9c9c4; transform: translateY(-1px); box-shadow: 0 6px 14px -10px rgba(0, 0, 0, 0.35); }
  .tile:active { cursor: grabbing; }
  .tile strong { font-size: 13px; }
  .tile small { font-size: 11.5px; line-height: 1.3; color: var(--t2); }
  /* Miniatura esquemática de cada tipo de bloque. */
  .tile-ico { width: 100%; height: 44px; margin-bottom: 4px; border-radius: 6px; background: #f3f3f0; position: relative; overflow: hidden; }
  .tile-ico::before, .tile-ico::after { content: ''; position: absolute; background: #cfd0cb; border-radius: 2px; }
  .ico-hero::before { left: 6px; top: 9px; width: 42%; height: 6px; box-shadow: 0 10px 0 #cfd0cb, 0 22px 0 -1px #9fa19b; }
  .ico-hero::after { right: 6px; top: 6px; width: 40%; bottom: 6px; }
  .ico-text::before { left: 8px; top: 9px; width: 50%; height: 6px; }
  .ico-text::after { left: 8px; right: 8px; top: 21px; height: 3px; box-shadow: 0 6px 0 #cfd0cb, 0 12px 0 #cfd0cb; }
  .ico-image::before { inset: 6px; }
  .ico-gallery::before { left: 6px; top: 8px; width: 28%; bottom: 8px; box-shadow: 36px 0 0 #cfd0cb, 72px 0 0 #cfd0cb; }
  .ico-features::before { left: 6px; top: 12px; width: 26%; height: 3px; box-shadow: 0 6px 0 #cfd0cb, 0 12px 0 #cfd0cb, 40px 0 0 #cfd0cb, 40px 6px 0 #cfd0cb, 80px 0 0 #cfd0cb, 80px 6px 0 #cfd0cb; }
  .ico-menu::before { left: 8px; right: 8px; top: 10px; height: 3px; box-shadow: 0 9px 0 #cfd0cb, 0 18px 0 #cfd0cb; }
  .ico-cards::before { left: 8px; top: 6px; width: 38%; bottom: 6px; box-shadow: 50px 0 0 #cfd0cb; }
  .ico-stats::before { left: 8px; top: 14px; width: 18%; height: 14px; box-shadow: 34px 0 0 #9fa19b, 68px 0 0 #cfd0cb; }
  .ico-cta { background: #3a3c40; }
  .ico-cta::before { left: 8px; top: 18px; width: 40%; height: 6px; background: #8a8c90; }
  .ico-cta::after { right: 8px; top: 15px; width: 26%; height: 14px; background: #fff; border-radius: 99px; }
  .ico-visit::before { left: 8px; top: 10px; width: 46%; height: 14px; }
  .ico-visit::after { right: 8px; top: 12px; width: 32%; height: 3px; box-shadow: 0 8px 0 #cfd0cb, 0 16px 0 #cfd0cb; }
  .ico-faq::before { left: 8px; right: 8px; top: 10px; height: 4px; box-shadow: 0 10px 0 #cfd0cb, 0 20px 0 #cfd0cb; }
  .ico-form::before { left: 8px; top: 8px; width: 40%; height: 9px; box-shadow: 0 13px 0 #cfd0cb; }
  .ico-form::after { right: 8px; top: 8px; width: 38%; height: 22px; background: #9fa19b; }
  .ico-quote::before { content: '“'; left: 50%; top: 2px; transform: translateX(-50%); background: none; font: 600 30px Georgia, serif; color: #9fa19b; }
  .ico-video::before { inset: 6px; background: #3a3c40; }
  .ico-video::after { left: 50%; top: 50%; width: 0; height: 0; transform: translate(-30%, -50%); border-left: 10px solid #fff; border-top: 7px solid transparent; border-bottom: 7px solid transparent; background: none; border-radius: 0; }
  .ico-spacer::before { left: 10px; right: 10px; top: 21px; height: 1.5px; }
  .lib-h { margin: 14px 0 8px; font-size: 12px; font-weight: 600; letter-spacing: 0.04em; text-transform: uppercase; color: var(--t2); }
  .lib-h:first-of-type { margin-top: 0; }
  .ico-shop::before { left: 8px; top: 6px; width: 26%; height: 22px; box-shadow: 34px 0 0 #cfd0cb, 68px 0 0 #cfd0cb; }
  .ico-shop::after { right: 8px; bottom: 5px; width: 34%; height: 9px; background: #3a3c40; border-radius: 99px; }
  .ico-booking::before { left: 8px; top: 7px; width: 13%; height: 13px; box-shadow: 22px 0 0 #3a3c40, 44px 0 0 #cfd0cb, 66px 0 0 #cfd0cb, 88px 0 0 #cfd0cb; }
  .ico-booking::after { left: 8px; top: 26px; width: 20%; height: 9px; box-shadow: 34px 0 0 #cfd0cb, 68px 0 0 #cfd0cb; }
  .ico-stock::before { left: 8px; right: 8px; top: 7px; height: 11px; border: 2px solid #3a3c40; background: #fff; }
  .ico-stock::after { left: 8px; top: 26px; width: 22%; height: 9px; background: #8fd19e; box-shadow: 40px 0 0 #f3d37a, 80px 0 0 #f2a7a0; }
  .ico-wholesale::before { left: 8px; right: 8px; top: 8px; height: 3px; box-shadow: 0 8px 0 #9fa19b, 0 16px 0 #cfd0cb; }
  .ico-wholesale::after { right: 8px; bottom: 6px; width: 28%; height: 9px; background: #3a3c40; border-radius: 99px; }
  .ico-order::before { left: 8px; right: 30px; top: 9px; height: 3px; box-shadow: 0 11px 0 #cfd0cb, 0 22px 0 #cfd0cb; }
  .ico-order::after { right: 8px; top: 7px; width: 12px; height: 12px; background: #3a3c40; border-radius: 99px; box-shadow: 0 16px 0 #3a3c40; }

  .layers { list-style: none; margin: 0; padding: 0; display: grid; gap: 4px; }
  .layers li { display: flex; align-items: center; gap: 2px; padding: 4px; border: 1px solid var(--l); border-radius: 10px; background: #fff; cursor: grab; }
  .layers li.on { border-color: var(--hi); box-shadow: inset 0 0 0 1px var(--hi); }
  .grip { display: grid; place-items: center; width: 20px; color: #a5a6a2; }
  .ly-name { flex: 1; display: flex; flex-direction: column; align-items: flex-start; min-width: 0; padding: 4px; border: 0; background: transparent; text-align: left; font: 600 13px var(--ui); cursor: pointer; }
  .ly-name small { max-width: 100%; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; font-weight: 400; font-size: 11.5px; color: var(--t2); }
  .mini { display: grid; place-items: center; width: 28px; height: 28px; border: 0; border-radius: 6px; background: transparent; color: var(--t2); cursor: pointer; }
  .mini:hover:not(:disabled) { background: #f1f1ee; color: #18191b; }
  .mini:disabled { opacity: 0.3; }
  .mini.danger:hover { color: #b42318; }

  .group { padding: 14px 0; border-top: 1px solid var(--l); display: grid; gap: 10px; }
  .group h3 { margin: 0; font-size: 12px; font-weight: 600; letter-spacing: 0.04em; text-transform: uppercase; color: var(--t2); }
  .swatches { display: grid; grid-template-columns: repeat(3, 1fr); gap: 6px; }
  .sw { display: grid; grid-template-columns: repeat(3, 1fr); gap: 0; padding: 4px; border: 1px solid var(--l); border-radius: 10px; background: #fff; cursor: pointer; }
  .sw span { height: 22px; }
  .sw span:first-child { border-radius: 6px 0 0 6px; box-shadow: inset 0 0 0 1px rgba(0, 0, 0, 0.08); }
  .sw span:nth-child(3) { border-radius: 0 6px 6px 0; }
  .sw small { grid-column: 1 / -1; margin-top: 4px; font-size: 11px; color: var(--t2); text-align: left; }
  .sw.on { border-color: var(--hi); box-shadow: inset 0 0 0 1px var(--hi); }
  .pickers { display: grid; grid-template-columns: repeat(3, 1fr); gap: 6px; }
  .pickers label { display: flex; flex-direction: column; align-items: center; gap: 4px; font-size: 11.5px; color: var(--t2); cursor: pointer; }
  .pickers input { width: 100%; height: 30px; padding: 0; border: 1px solid var(--l); border-radius: 8px; background: none; cursor: pointer; }
  .f { display: flex; flex-direction: column; gap: 5px; font-size: 12.5px; font-weight: 600; }
  .f > span, .lbl { font-size: 12px; font-weight: 600; color: #3b3d41; }
  .f input:not([type='range']), .f select, .f textarea { width: 100%; min-height: 36px; padding: 7px 10px; border: 1px solid var(--l); border-radius: 8px; background: #fff; color: inherit; font: 400 13.5px var(--ui); box-shadow: none; resize: vertical; }
  .f :is(input, select, textarea):focus { border-color: var(--hi); box-shadow: none; }
  .f input[type='range'] { accent-color: #18191b; }
  .font-demo { margin: 0; padding: 10px 12px; border-radius: 8px; background: #f6f6f3; font-size: 22px; }
  .seg { display: grid; grid-auto-flow: column; grid-auto-columns: 1fr; gap: 2px; padding: 3px; border-radius: 9px; background: #f1f1ee; }
  .seg button { min-height: 30px; border: 0; border-radius: 7px; background: transparent; color: var(--t2); font: 500 12px var(--ui); cursor: pointer; }
  .seg button[aria-checked='true'] { background: #fff; color: #18191b; box-shadow: 0 1px 2px rgba(0, 0, 0, 0.12); }
  .check { display: flex; align-items: center; gap: 8px; font-size: 13px; cursor: pointer; }
  .check input { accent-color: #18191b; width: 16px; height: 16px; }
  .row-btn { display: flex; align-items: center; gap: 8px; min-height: 38px; padding: 0 12px; border: 1px dashed #c9c9c4; border-radius: 9px; background: transparent; color: inherit; font: 500 13px var(--ui); cursor: pointer; }
  .row-btn:hover { border-style: solid; background: #fafaf8; }
  .confirm { display: grid; gap: 8px; padding: 10px; border-radius: 9px; background: #fbeeec; font-size: 12.5px; }
  .err-msg { margin: 6px 0 0; font-size: 12.5px; line-height: 1.45; color: #b42318; }

  .r-head { display: flex; align-items: center; justify-content: space-between; }
  .r-head h2 { margin: 0; font-size: 17px; }
  .right > .f { margin-bottom: 12px; }
  .item { margin: 0; border: 1px solid var(--l); border-radius: 10px; }
  .item summary { padding: 9px 12px; font-size: 13px; font-weight: 600; cursor: pointer; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
  .item[open] { padding-bottom: 8px; }
  .item[open] summary { border-bottom: 1px solid var(--l); margin-bottom: 8px; }
  .item .f { padding: 0 12px 8px; }
  .item-actions { display: flex; justify-content: flex-end; gap: 2px; padding: 0 8px; }
  .img-field { display: flex; gap: 10px; align-items: center; }
  .img-field img, .noimg { width: 72px; height: 54px; flex: none; border-radius: 8px; object-fit: cover; background: #f1f1ee; display: grid; place-items: center; color: #a5a6a2; }
  .img-actions { display: flex; flex-wrap: wrap; gap: 4px; }
  .img-actions .tb { min-height: 30px; padding: 0 9px; font-size: 12px; }
  .r-actions { display: flex; gap: 6px; padding-top: 14px; border-top: 1px solid var(--l); }
  .r-empty h2 { margin: 8px 0 6px; font-size: 17px; }
  .r-empty p { margin: 0 0 12px; font-size: 13px; line-height: 1.5; color: var(--t2); }
  .r-empty ul { list-style: none; margin: 0 0 16px; padding: 0; display: grid; gap: 8px; font-size: 13px; }
  kbd { display: inline-block; min-width: 22px; padding: 1px 6px; border: 1px solid var(--l); border-bottom-width: 2px; border-radius: 5px; background: #fafaf8; font: 500 11.5px var(--ui); text-align: center; }
  .fine { font-size: 12px !important; color: var(--t2); }

  /* Lienzo: la página es un contenedor para que sus bloques respondan a su propio ancho. */
  .stage { min-width: 0; overflow: auto; padding: 24px; display: flex; justify-content: center; align-items: flex-start; }
  .previewing .stage { padding: 0; background: #fff; }
  .page { container: page / inline-size; flex: none; max-width: 100%; background: var(--paper); box-shadow: 0 1px 2px rgba(0, 0, 0, 0.06), 0 30px 60px -40px rgba(0, 0, 0, 0.4); transition: width 300ms cubic-bezier(0.2, 0.7, 0.2, 1); }
  .previewing .page { box-shadow: none; }
  .page-in { font-family: var(--bfont); color: var(--ink); background: var(--paper); min-height: 100%; }
  .page-in.arch :global(:is(h1, h2, h3)) { font-variation-settings: 'wdth' 75; }
  .slot { position: relative; outline: 2px solid transparent; outline-offset: -2px; transition: outline-color 120ms; }
  .slot:hover { outline-color: rgba(37, 99, 235, 0.45); }
  .slot.on { outline-color: var(--hi); }
  .slot.dim-phone, .slot.dim-desk { background-image: repeating-linear-gradient(135deg, transparent 0 10px, rgba(37, 99, 235, 0.05) 10px 20px); }
  .drop-before { box-shadow: inset 0 3px 0 var(--hi); }
  .drop-after { box-shadow: inset 0 -3px 0 var(--hi); }
  .layers li.drop-before { box-shadow: 0 -3px 0 var(--hi); }
  .layers li.drop-after { box-shadow: 0 3px 0 var(--hi); }
  .tools { position: absolute; top: 8px; right: 8px; z-index: 5; display: none; align-items: center; gap: 1px; padding: 3px; border-radius: 9px; background: #18191b; color: #fff; box-shadow: 0 8px 20px -8px rgba(0, 0, 0, 0.5); font-family: var(--ui); }
  .slot:hover .tools, .slot.on .tools { display: flex; }
  .tools button { display: grid; place-items: center; width: 30px; height: 30px; border: 0; border-radius: 6px; background: transparent; color: inherit; cursor: pointer; }
  .tools button:hover:not(:disabled) { background: rgba(255, 255, 255, 0.14); }
  .tools button:disabled { opacity: 0.35; }
  .t-name { display: inline-flex; align-items: center; gap: 4px; padding: 0 8px 0 4px; font-size: 12px; font-weight: 600; cursor: grab; }
  .end { padding: 20px; display: grid; place-items: center; }
  .end button { display: inline-flex; align-items: center; gap: 6px; min-height: 44px; padding: 0 18px; border: 1.5px dashed color-mix(in srgb, var(--ink) 30%, transparent); border-radius: 12px; background: transparent; color: var(--ink); font: 500 14px var(--ui); cursor: pointer; }
  .end button:hover { border-style: solid; }
  .site-foot { padding: 28px 24px; text-align: center; font-size: 13px; opacity: 0.6; border-top: 1px solid color-mix(in srgb, var(--ink) 12%, transparent); }

  .overlay { position: fixed; inset: 0; z-index: 80; display: grid; place-items: center; padding: 20px; background: rgba(0, 0, 0, 0.4); }
  .dialog { width: min(760px, 100%); max-height: calc(100vh - 40px); overflow: auto; padding: 18px; background: #fff; border-radius: 14px; box-shadow: 0 30px 80px -30px rgba(0, 0, 0, 0.5); }
  .dialog.narrow { width: min(460px, 100%); }
  .pub-form, .pub-actions { display: grid; gap: 10px; margin-top: 12px; }
  .tb.big { min-height: 42px; justify-content: center; font-size: 14px; }
  .pub-info { margin: 14px 0 0; display: grid; gap: 8px; }
  .pub-info div { display: grid; gap: 2px; }
  .pub-info dt { font-size: 12px; color: var(--t2); }
  .pub-info dd { margin: 0; font-weight: 600; word-break: break-all; }
  .pub-info a, .ok-msg a { color: var(--hi); }
  .ok-msg { margin: 10px 0 0; padding: 10px 12px; border-radius: 9px; background: #e8f3ec; color: #1f5a37; font-size: 13px; }
  .lib-grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(130px, 1fr)); gap: 8px; margin: 14px 0; }
  .lib-grid button { padding: 0; aspect-ratio: 4 / 3; overflow: hidden; border: 2px solid transparent; border-radius: 10px; background: #f1f1ee; cursor: pointer; }
  .lib-grid button:hover { border-color: var(--hi); }
  .lib-grid img { display: block; width: 100%; height: 100%; object-fit: cover; }

  @media (max-width: 1100px) {
    .body { grid-template-columns: 250px minmax(0, 1fr) 280px; }
    .lib { grid-template-columns: 1fr; }
  }
  @media (max-width: 860px) {
    .body { grid-template-columns: minmax(0, 1fr); grid-template-rows: auto minmax(0, 1fr) auto; }
    .left, .right { max-height: 34vh; border: 0; border-top: 1px solid var(--l); }
    .left { order: 2; }
    .right { order: 3; }
    .bar { grid-template-columns: 1fr auto; }
    .bar-c { display: none; }
    .name { width: 120px; }
    .save, .menu-wrap { display: none; }
    .stage { padding: 12px; }
  }
  @media (prefers-reduced-motion: reduce) { .page, .tile, .slot { transition: none; } }
</style>
