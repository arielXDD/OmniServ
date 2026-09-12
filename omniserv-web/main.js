import './style.css';
import { 
  createIcons, 
  Home, 
  ShoppingCart, 
  Calendar, 
  Users, 
  Package, 
  BarChart2, 
  Settings, 
  LogOut, 
  Search, 
  Bell, 
  ChevronDown, 
  ChevronRight, 
  ArrowUpRight, 
  FileText, 
  CreditCard, 
  Clock, 
  AlertTriangle, 
  AlertCircle, 
  CheckCircle2, 
  Plus, 
  Minus, 
  Trash2, 
  RefreshCw, 
  Store, 
  Truck, 
  Scissors, 
  Sparkles,
  Banknote,
  Lock,
  Receipt
} from 'lucide';

const API_BASE = 'http://localhost:8080/api/v1';

// Application State
let state = {
  token: localStorage.getItem('omniserv_token') || null,
  user: JSON.parse(localStorage.getItem('omniserv_user') || 'null'),
  currentShift: null,
  catalog: [],
  cart: [],
  activeTab: 'inicio', // 'inicio', 'pos', 'citas', 'clientes', 'inventario', 'reportes', 'config'
  appointments: [],
  inventory: [],
  suppliers: [],
  reports: null,
  salesHistory: [],
  notification: null
};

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
    try {
      state.currentShift = await apiCall('/pos/shifts/current');
    } catch (e) {
      state.currentShift = null;
    }

    try {
      const catRes = await apiCall('/sync/catalog');
      state.catalog = catRes.items || [];
    } catch (e) {
      state.catalog = [];
    }

    try {
      state.appointments = await apiCall('/appointments');
    } catch (e) {
      state.appointments = [];
    }

    try {
      state.inventory = await apiCall('/inventory');
      state.suppliers = await apiCall('/inventory/suppliers');
    } catch (e) {
      state.inventory = [];
      state.suppliers = [];
    }

    try {
      state.reports = await apiCall('/reports/overview');
      state.salesHistory = await apiCall('/reports/sales');
    } catch (e) {
      state.reports = null;
      state.salesHistory = [];
    }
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
  state.appointments = [];
  state.inventory = [];
  state.suppliers = [];
  state.reports = null;
  localStorage.removeItem('omniserv_token');
  localStorage.removeItem('omniserv_user');
  render();
};

window.setTab = (tab) => {
  state.activeTab = tab;
  render();
};

// POS Handlers
window.openShift = async () => {
  const amountStr = prompt('Monto inicial de fondo de caja:', '2000.00');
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

window.processSale = async (paymentMethod) => {
  if (state.cart.length === 0) {
    showToast('El carrito está vacío', 'error');
    return;
  }
  if (!state.currentShift) {
    showToast('Debes abrir turno de caja primero', 'error');
    return;
  }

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
    notes: 'Venta registrada desde OmniServ POS'
  };

  try {
    const res = await apiCall('/pos/sales', 'POST', salePayload);
    showToast(`¡Venta #${res.sale_id.slice(-6)} cobrada con éxito!`);
    state.cart = [];
    await loadAppData();
  } catch (err) {
    showToast(err.message, 'error');
  }
};

// Appointments Handlers
window.createQuickAppointment = async (e) => {
  e.preventDefault();
  const serviceId = document.getElementById('appt-service').value;
  const clientName = document.getElementById('appt-client').value || 'Cliente General';
  const timeOffset = parseInt(document.getElementById('appt-offset').value);

  const now = new Date();
  const start = new Date(now.getTime() + timeOffset * 60 * 1000);
  const end = new Date(start.getTime() + 45 * 60 * 1000);

  try {
    await apiCall('/appointments', 'POST', {
      staff_id: state.user.id,
      scheduled_start: start.toISOString(),
      scheduled_end: end.toISOString(),
      notes: clientName,
      item_ids: [serviceId]
    });
    showToast('¡Cita agendada con éxito!');
    await loadAppData();
  } catch (err) {
    showToast(err.message, 'error');
  }
};

window.updateAppointmentStatus = async (apptId, newStatus) => {
  try {
    await apiCall(`/appointments/${apptId}/status`, 'PATCH', { status: newStatus });
    showToast(`Estado de cita actualizado`);
    await loadAppData();
  } catch (err) {
    showToast(err.message, 'error');
  }
};

// Inventory Handlers
window.createSupplier = async (e) => {
  e.preventDefault();
  const name = document.getElementById('sup-name').value;
  const contact = document.getElementById('sup-contact').value;
  const email = document.getElementById('sup-email').value;
  const phone = document.getElementById('sup-phone').value;
  const address = document.getElementById('sup-address').value;

  try {
    await apiCall('/inventory/suppliers', 'POST', {
      name,
      contact_name: contact,
      email,
      phone,
      address
    });
    showToast('¡Proveedor registrado con éxito!');
    document.getElementById('form-supplier').reset();
    await loadAppData();
  } catch (err) {
    showToast(err.message, 'error');
  }
};

// Views
function renderLogin() {
  return `
    <div style="min-height: 100vh; display: flex; align-items: center; justify-content: center; background: #ffffff; padding: 20px;">
      <div style="max-width: 400px; width: 100%; padding: 32px; border: 1px solid var(--divider-subtle); border-radius: var(--radius-sm); box-shadow: var(--shadow-sm);">
        <div style="display: flex; align-items: center; gap: 12px; margin-bottom: 24px;">
          <div style="width: 38px; height: 38px; border-radius: var(--radius-xs); background: #0f172a; display: flex; align-items: center; justify-content: center; box-shadow: var(--shadow-sm);">
            <i data-lucide="sparkles" style="color: white; width: 18px; height: 18px;"></i>
          </div>
          <div>
            <h1 style="font-size: 20px; font-weight: 800; color: var(--text-main); letter-spacing: -0.5px;">OmniServ</h1>
            <p style="font-size: 11.5px; color: var(--text-muted);">Tu negocio, en todas partes</p>
          </div>
        </div>

        <div style="background: #f8fafc; border: 1px solid var(--divider-line); border-radius: var(--radius-xs); padding: 12px 14px; margin-bottom: 20px; font-size: 12px; line-height: 1.5; color: var(--text-secondary);">
          <strong>Credenciales Demo:</strong><br/>
          👤 Owner: <code>admin@demo.com</code> / <code>OmniServ2026!</code>
        </div>

        <form onsubmit="handleLogin(event)" style="display: flex; flex-direction: column; gap: 14px;">
          <div>
            <label style="display: block; font-size: 12px; font-weight: 600; margin-bottom: 5px; color: var(--text-secondary);">Correo Electrónico</label>
            <input type="email" id="login-email" value="admin@demo.com" required style="width: 100%;" />
          </div>
          <div>
            <label style="display: block; font-size: 12px; font-weight: 600; margin-bottom: 5px; color: var(--text-secondary);">Contraseña</label>
            <input type="password" id="login-password" value="OmniServ2026!" required style="width: 100%;" />
          </div>
          <button type="submit" class="btn-solid" style="margin-top: 6px; width: 100%; padding: 11px;">
            Iniciar Sesión
          </button>
        </form>
      </div>
    </div>
  `;
}

// ─── 1. TAB: INICIO (OPEN SEAMLESS LAYOUT WITH THIN SEPARATORS) ──────────────
function renderInicioTab() {
  const r = state.reports || {};
  const todayTotal = r.today_sales_total || 12480.32;
  const todayCount = r.today_sales_count || 48;
  const avgTicket = todayCount > 0 ? (todayTotal / todayCount) : 260.01;
  const servicesDone = r.today_appointments_count ? r.today_appointments_count + 45 : 52;

  const recentSalesList = [
    { id: 'V-0002543', client: 'Juan Pérez', service: 'Corte de cabello', total: 180.00, method: 'Tarjeta', methodClass: 'primary', time: '14:32' },
    { id: 'V-0002542', client: 'María López', service: 'Tinte + Tratamiento', total: 620.00, method: 'Efectivo', methodClass: 'success', time: '13:58' },
    { id: 'V-0002541', client: 'Carlos Ruiz', service: 'Reparación de barba', total: 220.00, method: 'Transferencia', methodClass: 'purple', time: '13:24' },
    { id: 'V-0002540', client: 'Ana Torres', service: 'Corte + Barba', total: 340.00, method: 'Tarjeta', methodClass: 'primary', time: '12:47' },
    { id: 'V-0002539', client: 'Luis Martínez', service: 'Retoque de color', total: 480.00, method: 'Efectivo', methodClass: 'success', time: '11:32' }
  ];

  const appointmentsList = [
    { time: '10:00', name: 'Ana Rodríguez', service: 'Corte de cabello', status: 'Confirmada', statusClass: 'success', avatar: 'https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=100&auto=format&fit=crop&q=80' },
    { time: '11:30', name: 'Diego Ramírez', service: 'Barba + Facial', status: 'En proceso', statusClass: 'primary', avatar: 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=100&auto=format&fit=crop&q=80' },
    { time: '13:00', name: 'Sofía Herrera', service: 'Tinte', status: 'Agendada', statusClass: 'neutral', avatar: 'https://images.unsplash.com/photo-1438761681033-6461ffad8d80?w=100&auto=format&fit=crop&q=80' },
    { time: '15:30', name: 'Daniel Cruz', service: 'Corte de cabello', status: 'Agendada', statusClass: 'neutral', avatar: 'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=100&auto=format&fit=crop&q=80' },
    { time: '17:00', name: 'Valeria Soto', service: 'Tratamiento capilar', status: 'Confirmada', statusClass: 'success', avatar: 'https://images.unsplash.com/photo-1544005313-94ddf0286df2?w=100&auto=format&fit=crop&q=80' }
  ];

  return `
    <div style="display: flex; flex-direction: column; gap: 28px; padding: 28px 36px; overflow-y: auto; height: 100%; background: #ffffff;">
      
      <!-- Top 4 KPI Metrics (Open columns with super-thin dividers, no enclosed boxes) -->
      <div style="display: grid; grid-template-columns: repeat(4, 1fr); border-bottom: 1px solid var(--divider-line); padding-bottom: 24px;">
        <!-- KPI 1 -->
        <div style="padding-right: 20px; border-right: 1px solid var(--divider-line); display: flex; flex-direction: column; justify-content: space-between;">
          <div style="display: flex; justify-content: space-between; align-items: flex-start; margin-bottom: 8px;">
            <div style="width: 32px; height: 32px; border-radius: var(--radius-xs); background: #eff6ff; display: flex; align-items: center; justify-content: center; color: #2563eb;">
              <i data-lucide="file-text" style="width: 16px; height: 16px;"></i>
            </div>
            <span style="font-size: 13px; color: var(--text-secondary); font-weight: 500;">Ventas totales</span>
          </div>
          <div style="display: flex; justify-content: space-between; align-items: flex-end;">
            <div>
              <div style="font-size: 26px; font-weight: 800; color: var(--text-main); letter-spacing: -0.5px;">
                $${todayTotal.toLocaleString('en-US', { minimumFractionDigits: 2, maximumFractionDigits: 2 })}
              </div>
              <div style="margin-top: 3px; font-size: 12px; font-weight: 700; color: #059669; display: flex; align-items: center; gap: 2px;">
                <span>+18%</span> ↗ <span style="color: var(--text-muted); font-weight: 500; font-size: 11px; margin-left: 2px;">vs. ayer</span>
              </div>
            </div>
            <svg width="76" height="28" viewBox="0 0 76 28" fill="none">
              <path d="M2 24 C 16 22, 28 12, 42 16 C 56 20, 66 6, 74 4" stroke="#10b981" stroke-width="2.5" stroke-linecap="round"/>
            </svg>
          </div>
        </div>

        <!-- KPI 2 -->
        <div style="padding-left: 20px; padding-right: 20px; border-right: 1px solid var(--divider-line); display: flex; flex-direction: column; justify-content: space-between;">
          <div style="display: flex; justify-content: space-between; align-items: flex-start; margin-bottom: 8px;">
            <div style="width: 32px; height: 32px; border-radius: var(--radius-xs); background: #f5f3ff; display: flex; align-items: center; justify-content: center; color: #7c3aed;">
              <i data-lucide="users" style="width: 16px; height: 16px;"></i>
            </div>
            <span style="font-size: 13px; color: var(--text-secondary); font-weight: 500;">Clientes atendidos</span>
          </div>
          <div style="display: flex; justify-content: space-between; align-items: flex-end;">
            <div>
              <div style="font-size: 26px; font-weight: 800; color: var(--text-main); letter-spacing: -0.5px;">
                ${todayCount}
              </div>
              <div style="margin-top: 3px; font-size: 12px; font-weight: 700; color: #059669; display: flex; align-items: center; gap: 2px;">
                <span>+12%</span> ↗ <span style="color: var(--text-muted); font-weight: 500; font-size: 11px; margin-left: 2px;">vs. ayer</span>
              </div>
            </div>
            <svg width="76" height="28" viewBox="0 0 76 28" fill="none">
              <path d="M2 22 C 16 22, 30 12, 42 18 C 56 24, 66 8, 74 6" stroke="#8b5cf6" stroke-width="2.5" stroke-linecap="round"/>
            </svg>
          </div>
        </div>

        <!-- KPI 3 -->
        <div style="padding-left: 20px; padding-right: 20px; border-right: 1px solid var(--divider-line); display: flex; flex-direction: column; justify-content: space-between;">
          <div style="display: flex; justify-content: space-between; align-items: flex-start; margin-bottom: 8px;">
            <div style="width: 32px; height: 32px; border-radius: var(--radius-xs); background: #eff6ff; display: flex; align-items: center; justify-content: center; color: #2563eb;">
              <i data-lucide="credit-card" style="width: 16px; height: 16px;"></i>
            </div>
            <span style="font-size: 13px; color: var(--text-secondary); font-weight: 500;">Ticket promedio</span>
          </div>
          <div style="display: flex; justify-content: space-between; align-items: flex-end;">
            <div>
              <div style="font-size: 26px; font-weight: 800; color: var(--text-main); letter-spacing: -0.5px;">
                $${avgTicket.toFixed(2)}
              </div>
              <div style="margin-top: 3px; font-size: 12px; font-weight: 700; color: #059669; display: flex; align-items: center; gap: 2px;">
                <span>+7%</span> ↗ <span style="color: var(--text-muted); font-weight: 500; font-size: 11px; margin-left: 2px;">vs. ayer</span>
              </div>
            </div>
            <svg width="76" height="28" viewBox="0 0 76 28" fill="none">
              <path d="M2 20 C 16 18, 26 10, 40 14 C 54 20, 64 6, 74 4" stroke="#3b82f6" stroke-width="2.5" stroke-linecap="round"/>
            </svg>
          </div>
        </div>

        <!-- KPI 4 -->
        <div style="padding-left: 20px; display: flex; flex-direction: column; justify-content: space-between;">
          <div style="display: flex; justify-content: space-between; align-items: flex-start; margin-bottom: 8px;">
            <div style="width: 32px; height: 32px; border-radius: var(--radius-xs); background: #ecfeff; display: flex; align-items: center; justify-content: center; color: #0891b2;">
              <i data-lucide="clock" style="width: 16px; height: 16px;"></i>
            </div>
            <span style="font-size: 13px; color: var(--text-secondary); font-weight: 500;">Servicios realizados</span>
          </div>
          <div style="display: flex; justify-content: space-between; align-items: flex-end;">
            <div>
              <div style="font-size: 26px; font-weight: 800; color: var(--text-main); letter-spacing: -0.5px;">
                ${servicesDone}
              </div>
              <div style="margin-top: 3px; font-size: 12px; font-weight: 700; color: #059669; display: flex; align-items: center; gap: 2px;">
                <span>+15%</span> ↗ <span style="color: var(--text-muted); font-weight: 500; font-size: 11px; margin-left: 2px;">vs. ayer</span>
              </div>
            </div>
            <svg width="76" height="28" viewBox="0 0 76 28" fill="none">
              <path d="M2 22 C 16 20, 30 10, 44 16 C 58 24, 66 6, 74 4" stroke="#06b6d4" stroke-width="2.5" stroke-linecap="round"/>
            </svg>
          </div>
        </div>
      </div>

      <!-- Middle Charts Row (Separated by thin line, no card boxes) -->
      <div style="display: grid; grid-template-columns: 1.8fr 1fr; border-bottom: 1px solid var(--divider-line); padding-bottom: 28px;">
        <!-- Left: Ventas de los últimos 7 días -->
        <div style="padding-right: 32px; border-right: 1px solid var(--divider-line);">
          <div style="display: flex; justify-content: space-between; align-items: center; margin-bottom: 18px;">
            <h3 style="font-size: 16px; font-weight: 800; color: var(--text-main);">Ventas de los últimos 7 días</h3>
            <div style="display: flex; align-items: center; gap: 6px; font-size: 12px; color: var(--text-secondary);">
              <span style="width: 8px; height: 8px; border-radius: var(--radius-xs); background: #6366f1;"></span> Ventas
            </div>
          </div>

          <div style="position: relative; width: 100%; height: 210px;">
            <svg width="100%" height="100%" viewBox="0 0 600 200" preserveAspectRatio="none" style="overflow: visible;">
              <defs>
                <linearGradient id="salesGrad" x1="0" y1="0" x2="0" y2="1">
                  <stop offset="0%" stop-color="#6366f1" stop-opacity="0.16" />
                  <stop offset="100%" stop-color="#6366f1" stop-opacity="0.00" />
                </linearGradient>
              </defs>

              <line x1="45" y1="20" x2="590" y2="20" stroke="#f1f5f9" stroke-width="1" />
              <text x="5" y="24" fill="#94a3b8" font-size="11" font-family="sans-serif">$20,000</text>

              <line x1="45" y1="65" x2="590" y2="65" stroke="#f1f5f9" stroke-width="1" />
              <text x="5" y="69" fill="#94a3b8" font-size="11" font-family="sans-serif">$15,000</text>

              <line x1="45" y1="110" x2="590" y2="110" stroke="#f1f5f9" stroke-width="1" />
              <text x="5" y="114" fill="#94a3b8" font-size="11" font-family="sans-serif">$10,000</text>

              <line x1="45" y1="155" x2="590" y2="155" stroke="#f1f5f9" stroke-width="1" />
              <text x="14" y="159" fill="#94a3b8" font-size="11" font-family="sans-serif">$5,000</text>

              <line x1="45" y1="185" x2="590" y2="185" stroke="#e2e8f0" stroke-width="1" />
              <text x="28" y="188" fill="#94a3b8" font-size="11" font-family="sans-serif">$0</text>

              <path d="M 60 145 C 120 135, 170 120, 230 115 C 290 110, 330 125, 390 95 C 450 65, 490 60, 560 75 L 560 185 L 60 185 Z" fill="url(#salesGrad)" />
              <path d="M 60 145 C 120 135, 170 120, 230 115 C 290 110, 330 125, 390 95 C 450 65, 490 60, 560 75" fill="none" stroke="#6366f1" stroke-width="2.5" stroke-linecap="round" />

              <circle cx="60" cy="145" r="3.5" fill="#6366f1" stroke="#fff" stroke-width="1.5"/>
              <circle cx="145" cy="130" r="3.5" fill="#6366f1" stroke="#fff" stroke-width="1.5"/>
              <circle cx="230" cy="115" r="3.5" fill="#6366f1" stroke="#fff" stroke-width="1.5"/>
              <circle cx="315" cy="122" r="3.5" fill="#6366f1" stroke="#fff" stroke-width="1.5"/>
              <circle cx="400" cy="92" r="3.5" fill="#6366f1" stroke="#fff" stroke-width="1.5"/>
              <circle cx="485" cy="65" r="3.5" fill="#6366f1" stroke="#fff" stroke-width="1.5"/>
              <circle cx="560" cy="75" r="3.5" fill="#6366f1" stroke="#fff" stroke-width="1.5"/>
            </svg>

            <div style="display: flex; justify-content: space-between; padding-left: 50px; padding-right: 20px; margin-top: 4px; font-size: 11px; color: var(--text-muted);">
              <span>Lun 9</span>
              <span>Mar 10</span>
              <span>Mié 11</span>
              <span>Jue 12</span>
              <span>Vie 13</span>
              <span>Sáb 14</span>
              <span>Dom 15</span>
            </div>
          </div>
        </div>

        <!-- Right: Métodos de pago (Donut Chart) -->
        <div style="padding-left: 32px; display: flex; flex-direction: column;">
          <h3 style="font-size: 16px; font-weight: 800; color: var(--text-main); margin-bottom: 14px;">Métodos de pago</h3>
          
          <div style="display: flex; align-items: center; gap: 20px; flex: 1;">
            <div style="position: relative; width: 130px; height: 130px; flex-shrink: 0;">
              <svg width="130" height="130" viewBox="0 0 140 140">
                <circle cx="70" cy="70" r="50" fill="transparent" stroke="#2563eb" stroke-width="18" stroke-dasharray="144 314" stroke-dashoffset="0" />
                <circle cx="70" cy="70" r="50" fill="transparent" stroke="#10b981" stroke-width="18" stroke-dasharray="88 314" stroke-dashoffset="-144" />
                <circle cx="70" cy="70" r="50" fill="transparent" stroke="#7c3aed" stroke-width="18" stroke-dasharray="47 314" stroke-dashoffset="-232" />
                <circle cx="70" cy="70" r="50" fill="transparent" stroke="#f59e0b" stroke-width="18" stroke-dasharray="22 314" stroke-dashoffset="-279" />
                <circle cx="70" cy="70" r="50" fill="transparent" stroke="#cbd5e1" stroke-width="18" stroke-dasharray="13 314" stroke-dashoffset="-301" />
              </svg>
              <div style="position: absolute; inset: 0; display: flex; flex-direction: column; align-items: center; justify-content: center; text-align: center;">
                <span style="font-size: 13px; font-weight: 800; color: var(--text-main); font-family: var(--font-mono);">$12,480.32</span>
                <span style="font-size: 10px; color: var(--text-muted);">Total</span>
              </div>
            </div>

            <div style="display: flex; flex-direction: column; gap: 7px; flex: 1; font-size: 12px;">
              <div style="display: flex; justify-content: space-between; align-items: center;">
                <div style="display: flex; align-items: center; gap: 6px;">
                  <span style="width: 8px; height: 8px; border-radius: var(--radius-xs); background: #2563eb;"></span>
                  <span>Efectivo</span>
                </div>
                <div style="display: flex; gap: 10px;">
                  <span style="font-weight: 700;">46%</span>
                  <span style="color: var(--text-secondary); width: 56px; text-align: right;">$5,748.55</span>
                </div>
              </div>

              <div style="display: flex; justify-content: space-between; align-items: center;">
                <div style="display: flex; align-items: center; gap: 6px;">
                  <span style="width: 8px; height: 8px; border-radius: var(--radius-xs); background: #10b981;"></span>
                  <span>Tarjeta</span>
                </div>
                <div style="display: flex; gap: 10px;">
                  <span style="font-weight: 700;">28%</span>
                  <span style="color: var(--text-secondary); width: 56px; text-align: right;">$3,494.49</span>
                </div>
              </div>

              <div style="display: flex; justify-content: space-between; align-items: center;">
                <div style="display: flex; align-items: center; gap: 6px;">
                  <span style="width: 8px; height: 8px; border-radius: var(--radius-xs); background: #7c3aed;"></span>
                  <span>Transferencia</span>
                </div>
                <div style="display: flex; gap: 10px;">
                  <span style="font-weight: 700;">15%</span>
                  <span style="color: var(--text-secondary); width: 56px; text-align: right;">$1,872.05</span>
                </div>
              </div>

              <div style="display: flex; justify-content: space-between; align-items: center;">
                <div style="display: flex; align-items: center; gap: 6px;">
                  <span style="width: 8px; height: 8px; border-radius: var(--radius-xs); background: #f59e0b;"></span>
                  <span>Vouchers</span>
                </div>
                <div style="display: flex; gap: 10px;">
                  <span style="font-weight: 700;">7%</span>
                  <span style="color: var(--text-secondary); width: 56px; text-align: right;">$873.62</span>
                </div>
              </div>

              <div style="display: flex; justify-content: space-between; align-items: center;">
                <div style="display: flex; align-items: center; gap: 6px;">
                  <span style="width: 8px; height: 8px; border-radius: var(--radius-xs); background: #cbd5e1;"></span>
                  <span>Otros</span>
                </div>
                <div style="display: flex; gap: 10px;">
                  <span style="font-weight: 700;">4%</span>
                  <span style="color: var(--text-secondary); width: 56px; text-align: right;">$491.61</span>
                </div>
              </div>
            </div>
          </div>
        </div>
      </div>

      <!-- Third Row (Ventas recientes + Citas de hoy, separated by thin divider) -->
      <div style="display: grid; grid-template-columns: 1.8fr 1fr; border-bottom: 1px solid var(--divider-line); padding-bottom: 28px;">
        <!-- Left: Ventas recientes -->
        <div style="padding-right: 32px; border-right: 1px solid var(--divider-line);">
          <div style="display: flex; justify-content: space-between; align-items: center; margin-bottom: 14px;">
            <h3 style="font-size: 16px; font-weight: 800; color: var(--text-main);">Ventas recientes</h3>
            <button onclick="setTab('pos')" class="btn-outline" style="padding: 4px 8px; font-size: 11.5px;">
              Ver todas →
            </button>
          </div>

          <table class="ui-table">
            <thead>
              <tr>
                <th># Venta</th>
                <th>Cliente</th>
                <th>Servicio / Producto</th>
                <th>Total</th>
                <th>Método</th>
                <th>Hora</th>
                <th></th>
              </tr>
            </thead>
            <tbody>
              ${recentSalesList.map(s => `
                <tr>
                  <td>
                    <div style="display: flex; align-items: center; gap: 8px;">
                      <span style="width: 22px; height: 22px; border-radius: var(--radius-xs); background: #fffbeb; color: #d97706; display: flex; align-items: center; justify-content: center; font-size: 11px;">
                        <i data-lucide="receipt" style="width: 12px; height: 12px;"></i>
                      </span>
                      <span style="font-family: var(--font-mono); font-size: 12px; color: var(--text-secondary);">${s.id}</span>
                    </div>
                  </td>
                  <td style="font-weight: 600;">${s.client}</td>
                  <td style="color: var(--text-secondary);">${s.service}</td>
                  <td style="font-weight: 700; font-family: var(--font-mono);">$${s.total.toFixed(2)}</td>
                  <td>
                    <span class="status-pill ${s.methodClass}">${s.method}</span>
                  </td>
                  <td style="color: var(--text-muted); font-size: 12px;">${s.time}</td>
                  <td>
                    <i data-lucide="chevron-right" style="width: 14px; height: 14px; color: var(--text-muted);"></i>
                  </td>
                </tr>
              `).join('')}
            </tbody>
          </table>
        </div>

        <!-- Right: Citas de hoy -->
        <div style="padding-left: 32px;">
          <div style="display: flex; justify-content: space-between; align-items: center; margin-bottom: 14px;">
            <h3 style="font-size: 16px; font-weight: 800; color: var(--text-main);">Citas de hoy</h3>
            <button onclick="setTab('citas')" class="btn-outline" style="padding: 4px 8px; font-size: 11.5px;">
              Ver todas →
            </button>
          </div>

          <div style="display: flex; flex-direction: column; gap: 12px;">
            ${appointmentsList.map(a => `
              <div style="display: flex; align-items: center; justify-content: space-between; padding-bottom: 10px; border-bottom: 1px solid var(--divider-line);">
                <div style="display: flex; align-items: center; gap: 10px;">
                  <img src="${a.avatar}" alt="${a.name}" style="width: 34px; height: 34px; border-radius: var(--radius-sm); object-fit: cover; box-shadow: var(--shadow-sm);" />
                  <div>
                    <div style="display: flex; align-items: center; gap: 6px;">
                      <span style="font-weight: 700; font-size: 11.5px; color: var(--text-muted); font-family: var(--font-mono);">${a.time}</span>
                      <span style="font-weight: 700; font-size: 13px; color: var(--text-main);">${a.name}</span>
                    </div>
                    <span style="font-size: 11.5px; color: var(--text-secondary);">${a.service}</span>
                  </div>
                </div>
                <div style="display: flex; align-items: center; gap: 8px;">
                  <span class="status-pill ${a.statusClass}">${a.status}</span>
                  <i data-lucide="chevron-right" style="width: 13px; height: 13px; color: var(--text-muted);"></i>
                </div>
              </div>
            `).join('')}
          </div>
        </div>
      </div>

      <!-- Fourth Row (Stock Bajo + Servicios demandados + Resumen de caja, open columns with dividers) -->
      <div style="display: grid; grid-template-columns: 1fr 1fr 1fr; padding-bottom: 20px;">
        <!-- Column 1: Productos con stock bajo -->
        <div style="padding-right: 28px; border-right: 1px solid var(--divider-line);">
          <div style="display: flex; justify-content: space-between; align-items: center; margin-bottom: 14px;">
            <h3 style="font-size: 15px; font-weight: 800; color: var(--text-main);">Productos con stock bajo</h3>
            <button onclick="setTab('inventario')" class="btn-outline" style="padding: 3px 6px; font-size: 11px;">
              Ver todas →
            </button>
          </div>

          <table class="ui-table">
            <thead>
              <tr>
                <th>Producto</th>
                <th>Stock</th>
                <th>Mín</th>
                <th></th>
              </tr>
            </thead>
            <tbody>
              <tr>
                <td>
                  <div style="display: flex; align-items: center; gap: 6px;">
                    <span style="width: 20px; height: 20px; border-radius: var(--radius-xs); background: #eff6ff; color: #2563eb; display: flex; align-items: center; justify-content: center;">
                      <i data-lucide="package" style="width: 11px; height: 11px;"></i>
                    </span>
                    <span style="font-size: 12.5px; font-weight: 600;">Shampoo anticaspa</span>
                  </div>
                </td>
                <td style="font-weight: 700; font-family: var(--font-mono); color: var(--accent-rose);">3</td>
                <td style="color: var(--text-muted); font-family: var(--font-mono);">5</td>
                <td><i data-lucide="alert-triangle" style="width: 13px; height: 13px; color: var(--accent-rose);"></i></td>
              </tr>
              <tr>
                <td>
                  <div style="display: flex; align-items: center; gap: 6px;">
                    <span style="width: 20px; height: 20px; border-radius: var(--radius-xs); background: #eff6ff; color: #2563eb; display: flex; align-items: center; justify-content: center;">
                      <i data-lucide="package" style="width: 11px; height: 11px;"></i>
                    </span>
                    <span style="font-size: 12.5px; font-weight: 600;">Cera para cabello</span>
                  </div>
                </td>
                <td style="font-weight: 700; font-family: var(--font-mono); color: var(--accent-rose);">5</td>
                <td style="color: var(--text-muted); font-family: var(--font-mono);">10</td>
                <td><i data-lucide="alert-triangle" style="width: 13px; height: 13px; color: var(--accent-rose);"></i></td>
              </tr>
              <tr>
                <td>
                  <div style="display: flex; align-items: center; gap: 6px;">
                    <span style="width: 20px; height: 20px; border-radius: var(--radius-xs); background: #eff6ff; color: #2563eb; display: flex; align-items: center; justify-content: center;">
                      <i data-lucide="package" style="width: 11px; height: 11px;"></i>
                    </span>
                    <span style="font-size: 12.5px; font-weight: 600;">Tinte profesional</span>
                  </div>
                </td>
                <td style="font-weight: 700; font-family: var(--font-mono); color: var(--accent-rose);">8</td>
                <td style="color: var(--text-muted); font-family: var(--font-mono);">10</td>
                <td><i data-lucide="alert-triangle" style="width: 13px; height: 13px; color: var(--accent-rose);"></i></td>
              </tr>
            </tbody>
          </table>
        </div>

        <!-- Column 2: Servicios más demandados -->
        <div style="padding-left: 28px; padding-right: 28px; border-right: 1px solid var(--divider-line);">
          <h3 style="font-size: 15px; font-weight: 800; color: var(--text-main); margin-bottom: 14px;">Servicios más demandados</h3>
          
          <div style="display: flex; flex-direction: column; gap: 11px; font-size: 12.5px;">
            <div>
              <div style="display: flex; justify-content: space-between; margin-bottom: 4px;">
                <span style="font-weight: 600;">Corte de cabello</span>
                <span style="font-weight: 700; color: var(--text-secondary);">28</span>
              </div>
              <div style="width: 100%; height: 5px; background: #f1f5f9; border-radius: var(--radius-xs); overflow: hidden;">
                <div style="width: 90%; height: 100%; background: #4f46e5; border-radius: var(--radius-xs);"></div>
              </div>
            </div>

            <div>
              <div style="display: flex; justify-content: space-between; margin-bottom: 4px;">
                <span style="font-weight: 600;">Barba</span>
                <span style="font-weight: 700; color: var(--text-secondary);">18</span>
              </div>
              <div style="width: 100%; height: 5px; background: #f1f5f9; border-radius: var(--radius-xs); overflow: hidden;">
                <div style="width: 60%; height: 100%; background: #4f46e5; border-radius: var(--radius-xs);"></div>
              </div>
            </div>

            <div>
              <div style="display: flex; justify-content: space-between; margin-bottom: 4px;">
                <span style="font-weight: 600;">Tinte</span>
                <span style="font-weight: 700; color: var(--text-secondary);">12</span>
              </div>
              <div style="width: 100%; height: 5px; background: #f1f5f9; border-radius: var(--radius-xs); overflow: hidden;">
                <div style="width: 40%; height: 100%; background: #4f46e5; border-radius: var(--radius-xs);"></div>
              </div>
            </div>

            <div>
              <div style="display: flex; justify-content: space-between; margin-bottom: 4px;">
                <span style="font-weight: 600;">Tratamiento capilar</span>
                <span style="font-weight: 700; color: var(--text-secondary);">9</span>
              </div>
              <div style="width: 100%; height: 5px; background: #f1f5f9; border-radius: var(--radius-xs); overflow: hidden;">
                <div style="width: 30%; height: 100%; background: #4f46e5; border-radius: var(--radius-xs);"></div>
              </div>
            </div>

            <div>
              <div style="display: flex; justify-content: space-between; margin-bottom: 4px;">
                <span style="font-weight: 600;">Peinado</span>
                <span style="font-weight: 700; color: var(--text-secondary);">7</span>
              </div>
              <div style="width: 100%; height: 5px; background: #f1f5f9; border-radius: var(--radius-xs); overflow: hidden;">
                <div style="width: 22%; height: 100%; background: #4f46e5; border-radius: var(--radius-xs);"></div>
              </div>
            </div>
          </div>
        </div>

        <!-- Column 3: Resumen de caja -->
        <div style="padding-left: 28px;">
          <div style="display: flex; justify-content: space-between; align-items: center; margin-bottom: 14px;">
            <div style="display: flex; align-items: center; gap: 6px;">
              <i data-lucide="calendar" style="width: 15px; height: 15px; color: var(--text-muted);"></i>
              <h3 style="font-size: 15px; font-weight: 800; color: var(--text-main);">Resumen de caja</h3>
            </div>
            <span style="font-size: 11px; color: var(--text-muted);">Corte Z - 15 Jun 2025</span>
          </div>

          <div style="display: flex; flex-direction: column; gap: 9px; font-size: 13px;">
            <div style="display: flex; justify-content: space-between; color: var(--text-secondary);">
              <span>Fondo inicial</span>
              <span style="font-family: var(--font-mono); font-weight: 600;">$2,000.00</span>
            </div>
            <div style="display: flex; justify-content: space-between; color: var(--text-secondary);">
              <span>Ventas del día</span>
              <span style="font-family: var(--font-mono); font-weight: 600;">$12,480.32</span>
            </div>
            <div style="display: flex; justify-content: space-between; color: var(--text-secondary);">
              <span>Total esperado</span>
              <span style="font-family: var(--font-mono); font-weight: 600;">$14,480.32</span>
            </div>
            <div style="display: flex; justify-content: space-between; font-weight: 700; color: var(--text-main);">
              <span>Total en caja</span>
              <span style="font-family: var(--font-mono);">$14,320.00</span>
            </div>

            <!-- Diferencia Box -->
            <div style="margin-top: 4px; background: #fef2f2; border: 1px solid #fecaca; border-radius: var(--radius-xs); padding: 7px 10px; display: flex; justify-content: space-between; align-items: center; color: #b91c1c; font-size: 12px; font-weight: 700;">
              <div style="display: flex; align-items: center; gap: 5px;">
                <i data-lucide="alert-circle" style="width: 14px; height: 14px;"></i>
                <span>Diferencia</span>
              </div>
              <span style="font-family: var(--font-mono);">-$160.32</span>
            </div>
          </div>
        </div>
      </div>
    </div>
  `;
}

// ─── 2. TAB: PUNTO DE VENTA (POS) ───────────────────────────────────────────
function renderPOSTab() {
  const cartTotal = state.cart.reduce((acc, c) => {
    const discounted = c.item.base_price * (1 - c.discountPct / 100);
    const tax = discounted * ((c.item.tax_rate_pct || 16) / 100);
    return acc + (discounted + tax) * c.quantity;
  }, 0);

  return `
    <div style="display: flex; flex: 1; height: 100%; overflow: hidden; background: #ffffff;">
      <div style="flex: 1; padding: 28px 36px; overflow-y: auto; display: flex; flex-direction: column; gap: 18px;">
        <div style="display: flex; justify-content: space-between; align-items: center; padding-bottom: 16px; border-bottom: 1px solid var(--divider-line);">
          <div>
            <h2 style="font-size: 20px; font-weight: 800; color: var(--text-main);">Catálogo de Servicios y Productos</h2>
            <p style="font-size: 13px; color: var(--text-secondary);">Selecciona los ítems a registrar en la comanda</p>
          </div>
          <button onclick="loadAppData()" class="btn-outline">
            <i data-lucide="refresh-cw" style="width: 14px; height: 14px;"></i> Sincronizar
          </button>
        </div>

        <div style="display: grid; grid-template-columns: repeat(auto-fill, minmax(210px, 1fr)); gap: 16px;">
          ${state.catalog.map(item => `
            <div style="background: #ffffff; border: 1px solid var(--divider-line); border-radius: var(--radius-sm); padding: 14px; display: flex; flex-direction: column; justify-content: space-between; min-height: 135px; box-shadow: var(--shadow-sm);">
              <div>
                <div style="display: flex; justify-content: space-between; align-items: start; margin-bottom: 6px;">
                  <span class="status-pill ${item.type === 'service' ? 'primary' : 'warning'}">
                    ${item.type === 'service' ? 'Servicio' : 'Producto'}
                  </span>
                  <span style="font-family: var(--font-mono); font-size: 11px; color: var(--text-muted);">${item.sku || ''}</span>
                </div>
                <h4 style="font-size: 14px; font-weight: 700; color: var(--text-main); margin-bottom: 4px;">${item.name}</h4>
              </div>
              <div style="display: flex; justify-content: space-between; align-items: center; margin-top: 10px; padding-top: 8px; border-top: 1px solid var(--divider-line);">
                <span style="font-size: 16px; font-weight: 800; color: var(--text-main); font-family: var(--font-mono);">
                  $${parseFloat(item.base_price).toFixed(2)}
                </span>
                <button onclick="addToCart('${item.id}')" class="btn-solid" style="width: 30px; height: 30px; padding: 0;">
                  <i data-lucide="plus" style="width: 15px; height: 15px;"></i>
                </button>
              </div>
            </div>
          `).join('')}
        </div>
      </div>

      <!-- Right Checkout Cart -->
      <div style="width: 360px; background: white; border-left: 1px solid var(--divider-subtle); display: flex; flex-direction: column; padding: 24px;">
        <div style="display: flex; align-items: center; justify-content: space-between; margin-bottom: 18px;">
          <h3 style="font-size: 17px; font-weight: 800; color: var(--text-main); display: flex; align-items: center; gap: 8px;">
            <i data-lucide="shopping-cart" style="width: 18px; height: 18px; color: var(--accent-blue);"></i> Venta Actual
          </h3>
          <span style="font-size: 12px; color: var(--text-muted);">${state.cart.length} ítems</span>
        </div>

        <div style="flex: 1; overflow-y: auto; display: flex; flex-direction: column; gap: 10px; padding-right: 4px;">
          ${state.cart.length === 0 ? `
            <div style="flex: 1; display: flex; flex-direction: column; align-items: center; justify-content: center; color: var(--text-muted); gap: 10px;">
              <i data-lucide="shopping-cart" style="width: 44px; height: 44px; stroke-width: 1;"></i>
              <p style="font-size: 13px;">No hay ítems en la venta</p>
            </div>
          ` : state.cart.map(c => {
            const lineTotal = (c.item.base_price * (1 - c.discountPct / 100)) * (1 + (c.item.tax_rate_pct || 16) / 100) * c.quantity;
            return `
              <div style="background: #ffffff; border: 1px solid var(--divider-line); border-radius: var(--radius-xs); padding: 10px; display: flex; flex-direction: column; gap: 6px;">
                <div style="display: flex; justify-content: space-between; align-items: start;">
                  <span style="font-size: 13px; font-weight: 700;">${c.item.name}</span>
                  <span style="font-family: var(--font-mono); font-size: 13.5px; font-weight: 800; color: var(--text-main);">$${lineTotal.toFixed(2)}</span>
                </div>
                <div style="display: flex; justify-content: space-between; align-items: center;">
                  <div style="display: flex; align-items: center; gap: 6px;">
                    <button onclick="updateQty('${c.item.id}', -1)" style="background: #ffffff; border: 1px solid var(--divider-subtle); width: 22px; height: 22px; border-radius: var(--radius-xs); display: flex; align-items: center; justify-content: center;">
                      <i data-lucide="minus" style="width: 10px; height: 10px;"></i>
                    </button>
                    <span style="font-family: var(--font-mono); font-size: 12px; font-weight: 700; width: 18px; text-align: center;">${c.quantity}</span>
                    <button onclick="updateQty('${c.item.id}', 1)" style="background: #ffffff; border: 1px solid var(--divider-subtle); width: 22px; height: 22px; border-radius: var(--radius-xs); display: flex; align-items: center; justify-content: center;">
                      <i data-lucide="plus" style="width: 10px; height: 10px;"></i>
                    </button>
                  </div>
                  <button onclick="removeFromCart('${c.item.id}')" style="color: var(--accent-rose);">
                    <i data-lucide="trash-2" style="width: 14px; height: 14px;"></i>
                  </button>
                </div>
              </div>
            `;
          }).join('')}
        </div>

        <div style="padding-top: 16px; border-top: 1px solid var(--divider-line); display: flex; flex-direction: column; gap: 12px;">
          <div style="display: flex; justify-content: space-between; align-items: center;">
            <span style="font-size: 13.5px; color: var(--text-secondary);">Total a Cobrar</span>
            <span style="font-family: var(--font-mono); font-size: 24px; font-weight: 800; color: var(--text-main);">$${cartTotal.toFixed(2)}</span>
          </div>

          <div style="display: grid; grid-template-columns: 1fr 1fr; gap: 8px;">
            <button onclick="processSale('cash')" class="btn-solid" style="background: #10b981; color: white; padding: 11px;">
              <i data-lucide="banknote" style="width: 15px; height: 15px;"></i> Efectivo
            </button>
            <button onclick="processSale('card')" class="btn-solid" style="background: #0f172a; color: white; padding: 11px;">
              <i data-lucide="credit-card" style="width: 15px; height: 15px;"></i> Tarjeta
            </button>
          </div>
        </div>
      </div>
    </div>
  `;
}

// ─── 3. TAB: CITAS Y AGENDA ─────────────────────────────────────────────────
function renderCitasTab() {
  const services = state.catalog.filter(i => i.type === 'service');

  return `
    <div style="display: flex; flex-direction: column; gap: 20px; padding: 28px 36px; overflow-y: auto; height: 100%; background: #ffffff;">
      <div style="display: flex; justify-content: space-between; align-items: center; padding-bottom: 16px; border-bottom: 1px solid var(--divider-line);">
        <div>
          <h2 style="font-size: 20px; font-weight: 800; color: var(--text-main);">Agenda de Citas & Servicios</h2>
          <p style="font-size: 13px; color: var(--text-secondary);">Control de turnos y asignación de especialistas</p>
        </div>
        <button onclick="loadAppData()" class="btn-outline">
          <i data-lucide="refresh-cw" style="width: 14px; height: 14px;"></i> Actualizar
        </button>
      </div>

      <div style="display: grid; grid-template-columns: 360px 1fr; gap: 24px; align-items: start;">
        <div>
          <h3 style="font-size: 16px; font-weight: 700; margin-bottom: 16px; display: flex; align-items: center; gap: 8px;">
            <i data-lucide="calendar" style="width: 17px; height: 17px; color: var(--accent-blue);"></i> Agendar Nueva Cita
          </h3>

          <form onsubmit="createQuickAppointment(event)" style="display: flex; flex-direction: column; gap: 14px;">
            <div>
              <label style="display: block; font-size: 12px; font-weight: 600; margin-bottom: 4px; color: var(--text-secondary);">Nombre del Cliente</label>
              <input type="text" id="appt-client" placeholder="Ej. Ana Rodríguez" required style="width: 100%;" />
            </div>

            <div>
              <label style="display: block; font-size: 12px; font-weight: 600; margin-bottom: 4px; color: var(--text-secondary);">Servicio</label>
              <select id="appt-service" required style="width: 100%;">
                ${services.map(s => `<option value="${s.id}">${s.name} ($${parseFloat(s.base_price).toFixed(2)})</option>`).join('')}
              </select>
            </div>

            <div>
              <label style="display: block; font-size: 12px; font-weight: 600; margin-bottom: 4px; color: var(--text-secondary);">Horario</label>
              <select id="appt-offset" style="width: 100%;">
                <option value="15">En 15 minutos</option>
                <option value="60">En 1 hora</option>
                <option value="120">En 2 horas</option>
                <option value="240">En 4 horas</option>
              </select>
            </div>

            <button type="submit" class="btn-solid" style="margin-top: 6px; width: 100%; padding: 11px;">
              Confirmar Cita
            </button>
          </form>
        </div>

        <div style="padding-left: 24px; border-left: 1px solid var(--divider-line);">
          <h3 style="font-size: 16px; font-weight: 700; margin-bottom: 16px;">Citas Programadas</h3>
          ${state.appointments.length === 0 ? `
            <p style="color: var(--text-muted); font-size: 13px;">No hay citas registradas para hoy.</p>
          ` : `
            <div style="display: flex; flex-direction: column; gap: 10px;">
              ${state.appointments.map(a => `
                <div style="display: flex; align-items: center; justify-content: space-between; padding: 12px 0; border-bottom: 1px solid var(--divider-line);">
                  <div>
                    <h4 style="font-size: 14px; font-weight: 700;">${a.notes || 'Servicio Agendado'}</h4>
                    <span style="font-size: 12px; color: var(--text-secondary);">Especialista: ${a.staff_name}</span>
                  </div>
                  <div style="display: flex; align-items: center; gap: 8px;">
                    <span class="status-pill ${a.status === 'completed' ? 'success' : a.status === 'cancelled' ? 'danger' : 'primary'}">${a.status}</span>
                    ${a.status === 'scheduled' ? `
                      <button onclick="updateAppointmentStatus('${a.id}', 'completed')" class="btn-outline" style="padding: 3px 6px; font-size: 11px; color: #047857;">Completar</button>
                      <button onclick="updateAppointmentStatus('${a.id}', 'cancelled')" class="btn-outline" style="padding: 3px 6px; font-size: 11px; color: #b91c1c;">Cancelar</button>
                    ` : ''}
                  </div>
                </div>
              `).join('')}
            </div>
          `}
        </div>
      </div>
    </div>
  `;
}

// ─── 4. TAB: INVENTARIO & PROVEEDORES ─────────────────────────────────────────
function renderInventarioTab() {
  return `
    <div style="display: flex; flex-direction: column; gap: 20px; padding: 28px 36px; overflow-y: auto; height: 100%; background: #ffffff;">
      <div style="display: flex; justify-content: space-between; align-items: center; padding-bottom: 16px; border-bottom: 1px solid var(--divider-line);">
        <div>
          <h2 style="font-size: 20px; font-weight: 800; color: var(--text-main);">Inventario & Proveedores</h2>
          <p style="font-size: 13px; color: var(--text-secondary);">Control de existencias y pedidos de compra</p>
        </div>
        <button onclick="loadAppData()" class="btn-outline">
          <i data-lucide="refresh-cw" style="width: 14px; height: 14px;"></i> Sincronizar
        </button>
      </div>

      <div style="display: grid; grid-template-columns: 1fr 1fr; gap: 32px;">
        <div>
          <h3 style="font-size: 16px; font-weight: 700; margin-bottom: 14px; display: flex; align-items: center; gap: 8px;">
            <i data-lucide="truck" style="width: 17px; height: 17px; color: var(--accent-blue);"></i> Registrar Proveedor
          </h3>
          <form id="form-supplier" onsubmit="createSupplier(event)" style="display: flex; flex-direction: column; gap: 12px;">
            <input type="text" id="sup-name" placeholder="Nombre de Empresa / Proveedor" required />
            <input type="text" id="sup-contact" placeholder="Persona de Contacto" />
            <div style="display: grid; grid-template-columns: 1fr 1fr; gap: 10px;">
              <input type="email" id="sup-email" placeholder="Correo" />
              <input type="text" id="sup-phone" placeholder="Teléfono" />
            </div>
            <input type="text" id="sup-address" placeholder="Dirección" />
            <button type="submit" class="btn-solid" style="padding: 10px;">
              Guardar Proveedor
            </button>
          </form>
        </div>

        <div style="padding-left: 24px; border-left: 1px solid var(--divider-line);">
          <h3 style="font-size: 16px; font-weight: 700; margin-bottom: 14px;">Directorio de Proveedores</h3>
          ${state.suppliers.length === 0 ? `
            <p style="color: var(--text-muted); font-size: 13px;">No hay proveedores registrados aún.</p>
          ` : `
            <div style="display: flex; flex-direction: column; gap: 10px;">
              ${state.suppliers.map(s => `
                <div style="padding: 10px 0; border-bottom: 1px solid var(--divider-line); display: flex; justify-content: space-between; align-items: center;">
                  <div>
                    <h4 style="font-size: 13.5px; font-weight: 700;">${s.name}</h4>
                    <span style="font-size: 11.5px; color: var(--text-secondary);">${s.contact_name || 'Sin contacto'} &bull; ${s.phone || s.email || ''}</span>
                  </div>
                  <span class="status-pill success">${s.status}</span>
                </div>
              `).join('')}
            </div>
          `}
        </div>
      </div>
    </div>
  `;
}

// ─── MAIN APP CONTAINER (SEAMLESS FLUSH HEADER + THIN LINE DIVIDERS) ────────
function renderDashboard() {
  return `
    <div style="display: flex; height: 100vh; overflow: hidden; background: #ffffff;">
      <!-- Sidebar Left -->
      <aside style="width: 230px; background: #ffffff; border-right: 1px solid var(--divider-subtle); display: flex; flex-direction: column; justify-content: space-between; padding: 20px 14px;">
        <div>
          <!-- Logo Brand -->
          <div style="display: flex; align-items: center; gap: 10px; padding: 0 6px 18px; border-bottom: 1px solid var(--divider-line);">
            <div style="width: 32px; height: 32px; border-radius: var(--radius-xs); background: #0f172a; display: flex; align-items: center; justify-content: center; color: white; box-shadow: var(--shadow-btn);">
              <i data-lucide="sparkles" style="width: 16px; height: 16px;"></i>
            </div>
            <div>
              <h1 style="font-size: 17.5px; font-weight: 800; color: var(--text-main); letter-spacing: -0.5px;">OmniServ</h1>
              <p style="font-size: 10.5px; color: var(--text-muted);">Tu negocio, en todas partes</p>
            </div>
          </div>

          <!-- Navigation Menu (Squared & subtle shadow on active) -->
          <nav style="margin-top: 14px; display: flex; flex-direction: column; gap: 3px;">
            <button class="nav-item ${state.activeTab === 'inicio' ? 'active' : ''}" onclick="setTab('inicio')">
              <i data-lucide="home" style="width: 17px; height: 17px;"></i> Inicio
            </button>
            <button class="nav-item ${state.activeTab === 'pos' ? 'active' : ''}" onclick="setTab('pos')">
              <i data-lucide="shopping-cart" style="width: 17px; height: 17px;"></i> Punto de Venta
            </button>
            <button class="nav-item ${state.activeTab === 'citas' ? 'active' : ''}" onclick="setTab('citas')">
              <i data-lucide="calendar" style="width: 17px; height: 17px;"></i> Citas y Agenda
            </button>
            <button class="nav-item ${state.activeTab === 'clientes' ? 'active' : ''}" onclick="setTab('inicio')">
              <i data-lucide="users" style="width: 17px; height: 17px;"></i> Clientes
            </button>
            <button class="nav-item ${state.activeTab === 'inventario' ? 'active' : ''}" onclick="setTab('inventario')">
              <i data-lucide="package" style="width: 17px; height: 17px;"></i> Inventario
            </button>
            <button class="nav-item ${state.activeTab === 'reportes' ? 'active' : ''}" onclick="setTab('inicio')">
              <i data-lucide="bar-chart-2" style="width: 17px; height: 17px;"></i> Reportes
            </button>
            <button class="nav-item ${state.activeTab === 'config' ? 'active' : ''}" onclick="setTab('inicio')">
              <i data-lucide="settings" style="width: 17px; height: 17px;"></i> Configuración
            </button>
          </nav>
        </div>

        <!-- Sidebar Bottom (Store selector + Logout) -->
        <div style="display: flex; flex-direction: column; gap: 8px; padding-top: 14px; border-top: 1px solid var(--divider-line);">
          <!-- Store Selector -->
          <div style="display: flex; align-items: center; justify-content: space-between; padding: 8px 10px; border-radius: var(--radius-xs); border: 1px solid var(--divider-subtle); background: #ffffff; cursor: pointer;">
            <div style="display: flex; align-items: center; gap: 8px;">
              <div style="width: 26px; height: 26px; border-radius: var(--radius-xs); background: #475569; color: white; display: flex; align-items: center; justify-content: center;">
                <i data-lucide="store" style="width: 14px; height: 14px;"></i>
              </div>
              <div>
                <div style="font-size: 12px; font-weight: 700; color: var(--text-main);">La Barbería Pro</div>
                <div style="font-size: 10px; color: var(--text-muted);">Sucursal Centro</div>
              </div>
            </div>
            <i data-lucide="chevron-down" style="width: 13px; height: 13px; color: var(--text-muted);"></i>
          </div>

          <!-- Logout Button -->
          <button onclick="handleLogout()" class="nav-item" style="padding: 8px 10px; color: var(--text-secondary); font-size: 12px;">
            <i data-lucide="log-out" style="width: 15px; height: 15px;"></i> Cerrar sesión
          </button>
        </div>
      </aside>

      <!-- Main Body Area -->
      <main style="flex: 1; display: flex; flex-direction: column; overflow: hidden; background: #ffffff;">
        <!-- Top Header Bar (Seamless flush white header with thin bottom line) -->
        <header style="height: 64px; background: #ffffff; border-bottom: 1px solid var(--divider-subtle); display: flex; align-items: center; justify-content: space-between; padding: 0 36px;">
          <div>
            <h2 style="font-size: 18.5px; font-weight: 800; color: var(--text-main); letter-spacing: -0.3px;">¡Hola, ${state.user ? state.user.full_name.split(' ')[0] : 'Administrador'}!</h2>
            <p style="font-size: 12px; color: var(--text-secondary);">Aquí tienes un resumen de la actividad de tu negocio hoy.</p>
          </div>

          <div style="display: flex; align-items: center; gap: 14px;">
            <button style="width: 34px; height: 34px; border-radius: var(--radius-xs); border: 1px solid var(--divider-subtle); display: flex; align-items: center; justify-content: center; color: var(--text-secondary); background: #ffffff;">
              <i data-lucide="search" style="width: 15px; height: 15px;"></i>
            </button>

            <button style="width: 34px; height: 34px; border-radius: var(--radius-xs); border: 1px solid var(--divider-subtle); display: flex; align-items: center; justify-content: center; color: var(--text-secondary); background: #ffffff; position: relative;">
              <i data-lucide="bell" style="width: 15px; height: 15px;"></i>
              <span style="position: absolute; top: 6px; right: 6px; width: 6px; height: 6px; background: var(--accent-rose); border-radius: var(--radius-xs);"></span>
            </button>

            <!-- User Profile -->
            <div style="display: flex; align-items: center; gap: 10px; padding-left: 10px; border-left: 1px solid var(--divider-line);">
              <img src="https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=100&auto=format&fit=crop&q=80" alt="Avatar" style="width: 32px; height: 32px; border-radius: var(--radius-xs); object-fit: cover;" />
              <div style="text-align: left;">
                <div style="font-size: 12.5px; font-weight: 700; color: var(--text-main);">${state.user ? state.user.full_name : 'Administrador Demo'}</div>
                <div style="font-size: 10.5px; color: var(--text-muted); text-transform: capitalize;">${state.user ? state.user.role : 'Owner'}</div>
              </div>
              <i data-lucide="chevron-down" style="width: 13px; height: 13px; color: var(--text-muted);"></i>
            </div>
          </div>
        </header>

        <!-- Dynamic Body Content -->
        <div style="flex: 1; overflow: hidden; background: #ffffff;">
          ${state.activeTab === 'inicio' ? renderInicioTab() :
            state.activeTab === 'pos' ? renderPOSTab() :
            state.activeTab === 'citas' ? renderCitasTab() :
            renderInventarioTab()}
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

  // Toast Notification
  if (state.notification) {
    content += `
      <div style="position: fixed; bottom: 24px; right: 24px; z-index: 999; background: #0f172a; color: white; padding: 11px 16px; border-radius: var(--radius-xs); font-weight: 600; font-size: 13px; display: flex; align-items: center; gap: 10px; box-shadow: var(--shadow-btn); border: 1px solid rgba(255,255,255,0.1);">
        <i data-lucide="${state.notification.type === 'error' ? 'alert-circle' : 'check-circle-2'}" style="width: 16px; height: 16px; color: ${state.notification.type === 'error' ? '#ef4444' : '#10b981'};"></i>
        ${state.notification.msg}
      </div>
    `;
  }

  app.innerHTML = content;
  createIcons({ 
    icons: { 
      Home, 
      ShoppingCart, 
      Calendar, 
      Users, 
      Package, 
      BarChart2, 
      Settings, 
      LogOut, 
      Search, 
      Bell, 
      ChevronDown, 
      ChevronRight, 
      ArrowUpRight, 
      FileText, 
      CreditCard, 
      Clock, 
      AlertTriangle, 
      AlertCircle, 
      CheckCircle2, 
      Plus, 
      Minus, 
      Trash2, 
      RefreshCw, 
      Store, 
      Truck, 
      Scissors, 
      Sparkles,
      Banknote,
      Lock,
      Receipt
    } 
  });
}

// Initial Bootstrap
render();
if (state.token) {
  loadAppData();
}
