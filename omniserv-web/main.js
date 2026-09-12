import './style.css';
import { 
  createIcons, 
  Store, 
  ShoppingBag, 
  Calendar, 
  Users, 
  Package, 
  TrendingUp, 
  LogOut, 
  CreditCard, 
  Banknote, 
  CheckCircle2, 
  AlertCircle,
  Plus,
  Minus,
  Trash2,
  RefreshCw,
  Lock,
  DollarSign,
  ShieldCheck,
  Zap
} from 'lucide';

const API_BASE = 'http://localhost:8080/api/v1';

// Application State
let state = {
  token: localStorage.getItem('omniserv_token') || null,
  user: JSON.parse(localStorage.getItem('omniserv_user') || 'null'),
  currentShift: null,
  catalog: [],
  cart: [],
  activeTab: 'pos', // 'pos', 'sales', 'catalog'
  salesHistory: [],
  notification: null
};

// Initial Render
const app = document.querySelector('#app');

function showToast(msg, type = 'success') {
  state.notification = { msg, type };
  render();
  setTimeout(() => {
    state.notification = null;
    render();
  }, 3500);
}

// API Helpers
async function apiCall(endpoint, method = 'GET', body = null) {
  const headers = { 'Content-Type': 'application/json' };
  if (state.token) {
    headers['Authorization'] = `Bearer ${state.token}`;
  }
  try {
    const res = await fetch(`${API_BASE}${endpoint}`, {
      method,
      headers,
      body: body ? JSON.stringify(body) : null
    });
    const data = await res.json();
    if (!res.ok) {
      throw new Error(data.message || 'Error en la petición');
    }
    return data;
  } catch (err) {
    console.error('API Error:', err);
    throw err;
  }
}

// Fetch Initial Data
async function loadAppData() {
  if (!state.token) return;
  try {
    // 1. Fetch current shift
    try {
      state.currentShift = await apiCall('/pos/shifts/current');
    } catch (e) {
      state.currentShift = null;
    }

    // 2. Fetch Catalog Snapshot
    const catRes = await apiCall('/sync/catalog');
    state.catalog = catRes.items || [];
  } catch (err) {
    showToast(err.message, 'error');
  }
  render();
}

// Auth Handlers
window.handleLogin = async (e) => {
  e.preventDefault();
  const email = document.getElementById('login-email').value;
  const password = document.getElementById('login-password').value;
  try {
    const data = await apiCall('/auth/login', 'POST', {
      email,
      password,
      audience: 'web'
    });
    state.token = data.access_token;
    state.user = data.user;
    localStorage.setItem('omniserv_token', state.token);
    localStorage.setItem('omniserv_user', JSON.stringify(state.user));
    showToast(`¡Bienvenido de nuevo, ${data.user.full_name}!`);
    await loadAppData();
  } catch (err) {
    showToast(err.message || 'Credenciales inválidas', 'error');
  }
};

window.handleLogout = () => {
  state.token = null;
  state.user = null;
  state.cart = [];
  state.currentShift = null;
  localStorage.removeItem('omniserv_token');
  localStorage.removeItem('omniserv_user');
  render();
};

// POS Handlers
window.openShift = async () => {
  const amountStr = prompt('Monto inicial de fondo de caja:', '500.00');
  if (!amountStr) return;
  const amount = parseFloat(amountStr);
  if (isNaN(amount) || amount < 0) {
    alert('Monto inválido');
    return;
  }
  try {
    await apiCall('/pos/shifts/open', 'POST', { opening_amount: amount });
    showToast('Turno de caja abierto correctamente');
    await loadAppData();
  } catch (err) {
    showToast(err.message, 'error');
  }
};

window.addToCart = (itemId) => {
  const item = state.catalog.find(i => i.id === itemId);
  if (!item) return;
  const existing = state.cart.find(c => c.item.id === itemId);
  if (existing) {
    existing.quantity++;
  } else {
    state.cart.push({ item, quantity: 1, discountPct: 0 });
  }
  render();
};

window.updateQty = (itemId, delta) => {
  const existing = state.cart.find(c => c.item.id === itemId);
  if (!existing) return;
  existing.quantity += delta;
  if (existing.quantity <= 0) {
    state.cart = state.cart.filter(c => c.item.id !== itemId);
  }
  render();
};

window.removeFromCart = (itemId) => {
  state.cart = state.cart.filter(c => c.item.id !== itemId);
  render();
};

window.setTab = (tab) => {
  state.activeTab = tab;
  render();
};

window.processSale = async (paymentMethod) => {
  if (state.cart.length === 0) {
    showToast('El carrito está vacío', 'error');
    return;
  }
  if (!state.currentShift) {
    showToast('Debes abrir turno de caja primero', 'error');
    return;
  }

  // Calculate totals
  let total = 0;
  const itemsPayload = state.cart.map(c => {
    const discountedPrice = c.item.base_price * (1 - c.discountPct / 100);
    const lineTotal = (discountedPrice * (1 + (c.item.tax_rate_pct || 16) / 100)) * c.quantity;
    total += lineTotal;
    return {
      item_id: c.item.id,
      quantity: c.quantity,
      discount_pct: c.discountPct
    };
  });

  const salePayload = {
    event_id: crypto.randomUUID(),
    shift_id: state.currentShift.id,
    items: itemsPayload,
    payments: [
      {
        method: paymentMethod,
        amount: Math.round(total * 100) / 100
      }
    ],
    notes: 'Venta realizada desde POS Web'
  };

  try {
    const res = await apiCall('/pos/sales', 'POST', salePayload);
    showToast(`¡Venta #${res.sale_id.slice(-6)} registrada exitosamente!`);
    state.cart = [];
    render();
  } catch (err) {
    showToast(err.message, 'error');
  }
};

// Render Functions
function renderLogin() {
  return `
    <div style="min-height: 100vh; display: flex; align-items: center; justify-content: center; padding: 20px;">
      <div class="glass-panel" style="max-width: 440px; width: 100%; padding: 40px; box-shadow: var(--shadow-glow);">
        <div style="display: flex; align-items: center; gap: 12px; margin-bottom: 24px;">
          <div style="width: 46px; height: 46px; border-radius: 12px; background: linear-gradient(135deg, var(--accent-primary), var(--accent-cyan)); display: flex; align-items: center; justify-content: center;">
            <i data-lucide="zap" style="color: white; width: 24px; height: 24px;"></i>
          </div>
          <div>
            <h1 style="font-size: 24px; font-weight: 800; letter-spacing: -0.5px;">OmniServ</h1>
            <p style="font-size: 13px; color: var(--text-secondary);">POS & Gestión Multitenant</p>
          </div>
        </div>

        <div style="background: rgba(99, 102, 241, 0.1); border: 1px solid rgba(99, 102, 241, 0.25); border-radius: var(--radius-sm); padding: 12px 14px; margin-bottom: 24px; font-size: 12px; line-height: 1.5; color: #c7d2fe;">
          <strong>Demo credentials:</strong><br/>
          👤 Owner: <code>admin@demo.com</code> / <code>OmniServ2026!</code><br/>
          👤 Cajero: <code>cajero@demo.com</code> / <code>Cajero123!</code>
        </div>

        <form onsubmit="handleLogin(event)" style="display: flex; flex-direction: column; gap: 16px;">
          <div>
            <label style="display: block; font-size: 13px; font-weight: 600; margin-bottom: 6px; color: var(--text-secondary);">Correo Electrónico</label>
            <input type="email" id="login-email" value="admin@demo.com" required style="width: 100%;" />
          </div>
          <div>
            <label style="display: block; font-size: 13px; font-weight: 600; margin-bottom: 6px; color: var(--text-secondary);">Contraseña</label>
            <input type="password" id="login-password" value="OmniServ2026!" required style="width: 100%;" />
          </div>
          <button type="submit" style="margin-top: 10px; background: linear-gradient(135deg, var(--accent-primary), var(--accent-hover)); color: white; padding: 14px; border-radius: var(--radius-sm); font-weight: 700; font-size: 15px; box-shadow: 0 4px 14px var(--accent-glow);">
            Iniciar Sesión
          </button>
        </form>
      </div>
    </div>
  `;
}

function renderDashboard() {
  const cartTotal = state.cart.reduce((acc, c) => {
    const discounted = c.item.base_price * (1 - c.discountPct / 100);
    const tax = discounted * ((c.item.tax_rate_pct || 16) / 100);
    return acc + (discounted + tax) * c.quantity;
  }, 0);

  return `
    <div style="display: flex; height: 100vh; overflow: hidden;">
      <!-- Sidebar -->
      <aside class="glass-panel" style="width: 260px; border-radius: 0; border-top: none; border-bottom: none; border-left: none; display: flex; flex-direction: column; padding: 24px 16px;">
        <div style="display: flex; align-items: center; gap: 10px; padding: 0 8px 24px; border-bottom: 1px solid var(--border-color);">
          <div style="width: 38px; height: 38px; border-radius: 10px; background: linear-gradient(135deg, var(--accent-primary), var(--accent-cyan)); display: flex; align-items: center; justify-content: center;">
            <i data-lucide="zap" style="color: white; width: 20px; height: 20px;"></i>
          </div>
          <div>
            <h2 style="font-size: 18px; font-weight: 800;">OmniServ</h2>
            <span style="font-size: 11px; color: var(--accent-cyan); font-weight: 600;">Demo Salon & Spa</span>
          </div>
        </div>

        <nav style="margin-top: 20px; display: flex; flex-direction: column; gap: 8px; flex: 1;">
          <button onclick="setTab('pos')" style="display: flex; align-items: center; gap: 12px; padding: 12px 14px; border-radius: var(--radius-sm); font-size: 14px; font-weight: 600; text-align: left; background: ${state.activeTab === 'pos' ? 'var(--accent-primary)' : 'transparent'}; color: ${state.activeTab === 'pos' ? '#fff' : 'var(--text-secondary)'};">
            <i data-lucide="store" style="width: 18px; height: 18px;"></i> Punto de Venta (POS)
          </button>
          <button onclick="setTab('catalog')" style="display: flex; align-items: center; gap: 12px; padding: 12px 14px; border-radius: var(--radius-sm); font-size: 14px; font-weight: 600; text-align: left; background: ${state.activeTab === 'catalog' ? 'var(--accent-primary)' : 'transparent'}; color: ${state.activeTab === 'catalog' ? '#fff' : 'var(--text-secondary)'};">
            <i data-lucide="package" style="width: 18px; height: 18px;"></i> Catálogo de Ítems
          </button>
        </nav>

        <!-- User profile footer -->
        <div style="padding-top: 16px; border-top: 1px solid var(--border-color); display: flex; align-items: center; justify-content: space-between;">
          <div>
            <div style="font-size: 13px; font-weight: 700;">${state.user.full_name}</div>
            <div style="font-size: 11px; color: var(--text-muted); text-transform: uppercase;">Rol: ${state.user.role}</div>
          </div>
          <button onclick="handleLogout()" title="Cerrar Sesión" style="background: rgba(244, 63, 94, 0.15); color: var(--accent-rose); padding: 8px; border-radius: 8px;">
            <i data-lucide="log-out" style="width: 16px; height: 16px;"></i>
          </button>
        </div>
      </aside>

      <!-- Main Content Area -->
      <main style="flex: 1; display: flex; flex-direction: column; overflow: hidden;">
        <!-- Top Navigation Bar -->
        <header style="height: 64px; border-bottom: 1px solid var(--border-color); display: flex; align-items: center; justify-content: space-between; padding: 0 28px; background: rgba(11, 15, 25, 0.6); backdrop-filter: blur(8px);">
          <div style="display: flex; align-items: center; gap: 16px;">
            <span class="live-badge">
              <span class="live-dot"></span> Backend Online (PostgreSQL 16 RLS)
            </span>
            ${state.currentShift ? `
              <span style="font-size: 12px; background: rgba(99, 102, 241, 0.15); color: #818cf8; padding: 4px 10px; border-radius: 20px; border: 1px solid rgba(99, 102, 241, 0.3);">
                Turno Abierto: <strong>$${state.currentShift.opening_amount.toFixed(2)}</strong>
              </span>
            ` : `
              <button onclick="openShift()" style="background: var(--accent-amber); color: #000; font-size: 12px; font-weight: 700; padding: 5px 12px; border-radius: 20px; display: flex; align-items: center; gap: 6px;">
                <i data-lucide="lock" style="width: 14px; height: 14px;"></i> Abrir Turno de Caja
              </button>
            `}
          </div>

          <div style="font-family: var(--font-mono); font-size: 13px; color: var(--text-secondary);">
            Tenant: <code>${state.user.tenant_id.slice(0, 8)}...</code>
          </div>
        </header>

        <!-- Dynamic Body -->
        <div style="flex: 1; display: flex; overflow: hidden;">
          <!-- Items Catalog Column -->
          <div style="flex: 1; padding: 24px; overflow-y: auto; display: flex; flex-direction: column; gap: 20px;">
            <div style="display: flex; justify-content: space-between; align-items: center;">
              <div>
                <h2 style="font-size: 20px; font-weight: 800;">Catálogo de Servicios y Productos</h2>
                <p style="font-size: 13px; color: var(--text-secondary);">Selecciona ítems para cobrar en caja</p>
              </div>
              <button onclick="loadAppData()" style="background: var(--bg-tertiary); color: var(--text-primary); padding: 8px 14px; border-radius: var(--radius-sm); font-size: 13px; font-weight: 600; display: flex; align-items: center; gap: 6px; border: 1px solid var(--border-color);">
                <i data-lucide="refresh-cw" style="width: 14px; height: 14px;"></i> Sincronizar
              </button>
            </div>

            <div style="display: grid; grid-template-columns: repeat(auto-fill, minmax(220px, 1fr)); gap: 16px;">
              ${state.catalog.map(item => `
                <div class="glass-card" style="display: flex; flex-direction: column; justify-content: space-between; min-height: 150px;">
                  <div>
                    <div style="display: flex; justify-content: space-between; align-items: start; margin-bottom: 8px;">
                      <span style="font-size: 10px; font-weight: 700; text-transform: uppercase; padding: 2px 8px; border-radius: 6px; background: ${item.type === 'service' ? 'rgba(6, 182, 212, 0.15)' : 'rgba(245, 158, 11, 0.15)'}; color: ${item.type === 'service' ? 'var(--accent-cyan)' : 'var(--accent-amber)'};">
                        ${item.type === 'service' ? 'Servicio' : 'Producto'}
                      </span>
                      <span style="font-family: var(--font-mono); font-size: 11px; color: var(--text-muted);">${item.sku || 'N/A'}</span>
                    </div>
                    <h4 style="font-size: 15px; font-weight: 700; margin-bottom: 4px;">${item.name}</h4>
                  </div>
                  <div style="display: flex; justify-content: space-between; align-items: center; margin-top: 12px; padding-top: 12px; border-top: 1px solid var(--border-color);">
                    <div style="font-size: 17px; font-weight: 800; color: var(--accent-emerald); font-family: var(--font-mono);">
                      $${parseFloat(item.base_price).toFixed(2)}
                    </div>
                    <button onclick="addToCart('${item.id}')" style="background: var(--accent-primary); color: white; width: 34px; height: 34px; border-radius: 8px; display: flex; align-items: center; justify-content: center;">
                      <i data-lucide="plus" style="width: 18px; height: 18px;"></i>
                    </button>
                  </div>
                </div>
              `).join('')}
            </div>
          </div>

          <!-- Checkout / Cart Right Column -->
          <div class="glass-panel" style="width: 380px; border-radius: 0; border-top: none; border-bottom: none; border-right: none; display: flex; flex-direction: column; padding: 24px;">
            <div style="display: flex; align-items: center; justify-content: space-between; margin-bottom: 18px;">
              <h3 style="font-size: 18px; font-weight: 800; display: flex; align-items: center; gap: 8px;">
                <i data-lucide="shopping-bag" style="width: 20px; height: 20px; color: var(--accent-primary);"></i> Carrito de Venta
              </h3>
              <span style="font-size: 12px; color: var(--text-muted);">${state.cart.length} ítems</span>
            </div>

            <!-- Cart Items List -->
            <div style="flex: 1; overflow-y: auto; display: flex; flex-direction: column; gap: 12px; padding-right: 4px;">
              ${state.cart.length === 0 ? `
                <div style="flex: 1; display: flex; flex-direction: column; align-items: center; justify-content: center; color: var(--text-muted); gap: 10px;">
                  <i data-lucide="shopping-bag" style="width: 48px; height: 48px; stroke-width: 1;"></i>
                  <p style="font-size: 13px;">No hay ítems en la venta actual</p>
                </div>
              ` : state.cart.map(c => {
                const lineTotal = (c.item.base_price * (1 + (c.item.tax_rate_pct || 16) / 100)) * c.quantity;
                return `
                  <div style="background: var(--bg-tertiary); border: 1px solid var(--border-color); border-radius: var(--radius-sm); padding: 12px; display: flex; flex-direction: column; gap: 8px;">
                    <div style="display: flex; justify-content: space-between; align-items: start;">
                      <span style="font-size: 13px; font-weight: 700;">${c.item.name}</span>
                      <span style="font-family: var(--font-mono); font-size: 14px; font-weight: 800; color: var(--accent-emerald);">$${lineTotal.toFixed(2)}</span>
                    </div>
                    <div style="display: flex; justify-content: space-between; align-items: center;">
                      <div style="display: flex; align-items: center; gap: 8px;">
                        <button onclick="updateQty('${c.item.id}', -1)" style="background: var(--bg-secondary); color: white; width: 24px; height: 24px; border-radius: 4px; display: flex; align-items: center; justify-content: center;">
                          <i data-lucide="minus" style="width: 12px; height: 12px;"></i>
                        </button>
                        <span style="font-family: var(--font-mono); font-size: 13px; font-weight: 700; width: 20px; text-align: center;">${c.quantity}</span>
                        <button onclick="updateQty('${c.item.id}', 1)" style="background: var(--bg-secondary); color: white; width: 24px; height: 24px; border-radius: 4px; display: flex; align-items: center; justify-content: center;">
                          <i data-lucide="plus" style="width: 12px; height: 12px;"></i>
                        </button>
                      </div>
                      <button onclick="removeFromCart('${c.item.id}')" style="background: transparent; color: var(--accent-rose); padding: 4px;">
                        <i data-lucide="trash-2" style="width: 14px; height: 14px;"></i>
                      </button>
                    </div>
                  </div>
                `;
              }).join('')}
            </div>

            <!-- Cart Summary & Actions -->
            <div style="padding-top: 18px; border-top: 1px solid var(--border-color); display: flex; flex-direction: column; gap: 14px;">
              <div style="display: flex; justify-content: space-between; align-items: center;">
                <span style="font-size: 14px; color: var(--text-secondary);">Total a Cobrar (Inc. IVA)</span>
                <span style="font-family: var(--font-mono); font-size: 24px; font-weight: 800; color: var(--accent-emerald);">$${cartTotal.toFixed(2)}</span>
              </div>

              <div style="display: grid; grid-template-columns: 1fr 1fr; gap: 8px;">
                <button onclick="processSale('cash')" style="background: var(--accent-emerald); color: #022c22; font-weight: 800; padding: 12px; border-radius: var(--radius-sm); display: flex; align-items: center; justify-content: center; gap: 6px; font-size: 13px;">
                  <i data-lucide="banknote" style="width: 16px; height: 16px;"></i> Efectivo
                </button>
                <button onclick="processSale('card')" style="background: var(--accent-primary); color: white; font-weight: 800; padding: 12px; border-radius: var(--radius-sm); display: flex; align-items: center; justify-content: center; gap: 6px; font-size: 13px;">
                  <i data-lucide="credit-card" style="width: 16px; height: 16px;"></i> Tarjeta
                </button>
              </div>
            </div>
          </div>
        </div>
      </main>
    </div>
  `;
}

function render() {
  let content = '';
  if (!state.token) {
    content = renderLogin();
  } else {
    content = renderDashboard();
  }

  // Toast notification overlay
  if (state.notification) {
    content += `
      <div style="position: fixed; bottom: 24px; right: 24px; z-index: 999; background: ${state.notification.type === 'error' ? 'var(--accent-rose)' : 'var(--accent-emerald)'}; color: ${state.notification.type === 'error' ? '#fff' : '#022c22'}; padding: 12px 20px; border-radius: var(--radius-sm); font-weight: 700; font-size: 14px; display: flex; align-items: center; gap: 10px; box-shadow: var(--shadow-subtle);">
        <i data-lucide="${state.notification.type === 'error' ? 'alert-circle' : 'check-circle-2'}" style="width: 18px; height: 18px;"></i>
        ${state.notification.msg}
      </div>
    `;
  }

  app.innerHTML = content;
  createIcons({ icons: { Store, ShoppingBag, Calendar, Users, Package, TrendingUp, LogOut, CreditCard, Banknote, CheckCircle2, AlertCircle, Plus, Minus, Trash2, RefreshCw, Lock, DollarSign, ShieldCheck, Zap } });
}

// Initial Bootstrap
render();
if (state.token) {
  loadAppData();
}
