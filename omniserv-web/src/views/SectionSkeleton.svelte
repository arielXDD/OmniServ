<script lang="ts">
  let { kind = 'inicio', frame = false }: { kind?: string; frame?: boolean } = $props();
</script>

<div class="sk-root" class:frame aria-busy="true">
  <p class="sr">Cargando la sección</p>
  {#if frame}
    <aside class="sk-side" aria-hidden="true">
      <div class="sk brand"></div>
      {#each [1, 2, 3, 4, 5] as n (n)}
        <div class="sk nav"></div>
      {/each}
    </aside>
  {/if}
  <div class="sk-main" aria-hidden="true">
    {#if kind !== 'pos'}
      <div class="sk-head">
        <div>
          <div class="sk t"></div>
          <div class="sk s"></div>
        </div>
        <div class="sk btn"></div>
      </div>
    {/if}

    {#if kind === 'pos'}
      <div class="pos">
        <div class="catalog">
          <div class="sk search"></div>
          <div class="grid">
            {#each [1, 2, 3, 4, 5, 6, 7, 8] as n (n)}
              <div class="sk card"></div>
            {/each}
          </div>
        </div>
        <div class="sk cart"></div>
      </div>
    {:else if kind === 'citas'}
      <div class="sk form"></div>
      {#each [1, 2, 3, 4, 5] as n (n)}
        <div class="sk row"></div>
      {/each}
    {:else if kind === 'clientes' || kind === 'inventario' || kind === 'reportes'}
      <div class="stats">
        {#each [1, 2, 3, 4] as n (n)}
          <div class="sk stat"></div>
        {/each}
      </div>
      <div class="sk table"></div>
    {:else if kind === 'config'}
      {#each [1, 2, 3] as n (n)}
        <div class="sk panel"></div>
      {/each}
    {:else}
      <div class="sk gate"></div>
      <div class="stats">
        {#each [1, 2, 3] as n (n)}
          <div class="sk stat"></div>
        {/each}
      </div>
      <div class="split">
        <div class="col">
          {#each [1, 2, 3, 4] as n (n)}
            <div class="sk row"></div>
          {/each}
        </div>
        <div class="sk side"></div>
      </div>
    {/if}
  </div>
</div>

<style>
  .sr {
    position: absolute;
    width: 1px;
    height: 1px;
    overflow: hidden;
    clip: rect(0 0 0 0);
  }
  .sk-root { position: relative; min-height: 100%; }
  .sk-root.frame {
    display: flex;
    min-height: 100vh;
    background: #fff;
  }
  .sk-side {
    width: 230px;
    flex: none;
    border-right: 1px solid #8b97a8;
    padding: 20px 14px;
    display: flex;
    flex-direction: column;
    gap: 10px;
  }
  .sk-main { flex: 1; min-width: 0; padding: 22px 24px 32px; display: flex; flex-direction: column; gap: 14px; }
  .sk {
    background: linear-gradient(90deg, #e7edf4 0%, #f8fafc 42%, #e7edf4 80%);
    background-size: 220% 100%;
    animation: shine 1.15s ease-in-out infinite;
    border-radius: 4px;
  }
  .brand { height: 42px; width: 70%; }
  .nav { height: 36px; }
  .sk-head { display: flex; justify-content: space-between; align-items: center; gap: 16px; }
  .t { height: 22px; width: 180px; }
  .s { height: 12px; width: 120px; margin-top: 8px; }
  .btn { height: 40px; width: 128px; }
  .gate { height: 112px; }
  .stats { display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 12px; }
  .stat { height: 92px; }
  .split { display: grid; grid-template-columns: 1.4fr 0.8fr; gap: 14px; }
  .col { display: flex; flex-direction: column; gap: 8px; }
  .row { height: 56px; }
  .side { min-height: 240px; }
  .form { height: 168px; }
  .table { height: 320px; }
  .panel { height: 140px; }
  .pos { display: grid; grid-template-columns: minmax(0, 1fr) 300px; gap: 14px; min-height: 70vh; }
  .search { height: 44px; margin-bottom: 12px; }
  .grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(140px, 1fr)); gap: 10px; }
  .card { height: 108px; }
  .cart { min-height: 420px; }
  @keyframes shine {
    0% { background-position: 100% 0; }
    100% { background-position: -100% 0; }
  }
  @media (max-width: 800px) {
    .sk-root.frame { flex-direction: column; }
    .sk-side { width: 100%; flex-direction: row; overflow: hidden; border-right: 0; border-bottom: 1px solid #8b97a8; }
    .nav { width: 88px; flex: none; }
    .stats, .split, .pos { grid-template-columns: 1fr; }
  }
  @media (prefers-reduced-motion: reduce) {
    .sk { animation: none; background: #e7edf4; }
  }
</style>
