import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/api_client.dart';

enum LoadState { idle, loading, error }

class AppState extends ChangeNotifier {
  // ─── Auth ────────────────────────────────────────────────────────────
  User? user;
  bool get isLoggedIn => user != null && api.hasToken;

  // ─── Shift ───────────────────────────────────────────────────────────
  Shift? shift;

  // ─── Catalog & Cart ──────────────────────────────────────────────────
  List<CatalogItem> catalog = [];
  List<CartLine> cart = [];

  double get cartTotal => cart.fold(0, (s, l) => s + l.lineTotal);
  int get cartCount => cart.fold(0, (s, l) => s + l.quantity);

  // ─── Appointments ────────────────────────────────────────────────────
  List<Appointment> appointments = [];

  List<Appointment> get todayAppointments {
    final today = DateTime.now();
    return appointments.where((a) {
      try {
        final dt = DateTime.parse(a.scheduledStart).toLocal();
        return dt.year == today.year && dt.month == today.month && dt.day == today.day;
      } catch (_) {
        return false;
      }
    }).toList()
      ..sort((a, b) => a.scheduledStart.compareTo(b.scheduledStart));
  }

  Appointment? get nextAppointment => todayAppointments.firstWhere(
        (a) => a.status != 'cancelled' && a.status != 'completed' && a.status != 'no_show',
        orElse: () => throw StateError('none'),
      );

  // ─── Customers ───────────────────────────────────────────────────────
  List<Customer> customers = [];

  // ─── Inventory ───────────────────────────────────────────────────────
  List<InventoryItem> inventory = [];
  List<InventoryItem> get lowStock => inventory.where((i) => i.isLow).toList();

  // ─── Overview ────────────────────────────────────────────────────────
  Overview? overview;

  // ─── Toast ───────────────────────────────────────────────────────────
  String? toastMsg;
  bool toastError = false;

  void toast(String msg, {bool error = false}) {
    toastMsg = msg;
    toastError = error;
    notifyListeners();
  }

  void clearToast() {
    toastMsg = null;
    notifyListeners();
  }

  void setUserFromJson(Map<String, dynamic> json) {
    user = User.fromJson(json);
    notifyListeners();
  }

  // ─── Load ─────────────────────────────────────────────────────────────
  LoadState loadState = LoadState.idle;
  String? loadError;
  bool _disposed = false;

  void _set(VoidCallback fn) {
    if (_disposed) return;
    fn();
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> loadAll() async {
    _set(() => loadState = LoadState.loading);
    try {
      await Future.wait([
        _loadShift(),
        _loadCatalog(),
        _loadAppointments(),
        _loadCustomers(),
        _loadInventory(),
        _loadOverview(),
      ]);
      _set(() => loadState = LoadState.idle);
    } catch (e) {
      _set(() {
        loadState = LoadState.error;
        loadError = e.toString();
      });
    }
  }

  Future<void> _loadShift() async {
    try {
      final data = await api.get('/pos/shifts/current');
      _set(() => shift = Shift.fromJson(data));
    } catch (_) {
      _set(() => shift = null);
    }
  }

  Future<void> _loadCatalog() async {
    try {
      final data = await api.get('/sync/catalog');
      final items = (data['items'] as List? ?? []).map((i) => CatalogItem.fromJson(i)).toList();
      _set(() => catalog = items.where((i) => i.isActive).toList());
    } catch (_) {}
  }

  Future<void> _loadAppointments() async {
    try {
      final data = await api.get('/appointments');
      _set(() => appointments = (data as List? ?? []).map((a) => Appointment.fromJson(a)).toList());
    } catch (_) {}
  }

  Future<void> _loadCustomers() async {
    try {
      final data = await api.get('/customers');
      _set(() => customers = (data as List? ?? []).map((c) => Customer.fromJson(c)).toList());
    } catch (_) {}
  }

  Future<String?> updateCustomer(String id, {
    required String fullName,
    String? phone,
    String? email,
    String? notes,
  }) async {
    try {
      await api.patch('/customers/$id', {
        'full_name': fullName,
        'phone': phone ?? '',
        'email': email ?? '',
        'notes': notes ?? '',
      });
      await _loadCustomers();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Error al actualizar cliente';
    }
  }

  Future<CustomerHistory?> getCustomerHistory(String customerId) async {
    try {
      final data = await api.get('/customers/$customerId/history');
      return CustomerHistory.fromJson(data);
    } catch (_) {
      return null;
    }
  }

  Future<void> _loadInventory() async {
    try {
      final data = await api.get('/inventory');
      _set(() => inventory = (data as List? ?? []).map((i) => InventoryItem.fromJson(i)).toList());
    } catch (_) {}
  }

  Future<String?> adjustStock(String itemId, double delta, {String? note}) async {
    try {
      await api.post('/inventory/adjust', {
        'item_id': itemId,
        'delta': delta,
        'note': note ?? 'Ajuste desde app móvil',
      });
      await Future.wait([_loadInventory(), _loadOverview()]);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Error al ajustar inventario';
    }
  }

  Future<void> _loadOverview() async {
    try {
      final data = await api.get('/reports/overview');
      _set(() => overview = Overview.fromJson(data));
    } catch (_) {}
  }

  // ─── Auth Actions ─────────────────────────────────────────────────────
  Future<String?> login(String email, String password) async {
    try {
      final data = await api.post('/auth/login', {
        'email': email,
        'password': password,
        'audience': 'mobile',
      });
      final token = data['access_token'] ?? data['token'];
      if (token != null) {
        await api.saveToken(token);
      }
      final meData = await api.get('/auth/me');
      _set(() => user = User.fromJson(meData));
      await loadAll();
      return null; // sin error
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return 'Error de conexión: $e';
    }
  }

  Future<void> logout() async {
    await api.clearToken();
    _set(() {
      user = null;
      shift = null;
      catalog = [];
      cart = [];
      appointments = [];
      customers = [];
      inventory = [];
      overview = null;
    });
  }

  // ─── Shift Actions ────────────────────────────────────────────────────
  Future<String?> openShift(double amount) async {
    try {
      final data = await api.post('/pos/shifts', {'opening_amount': amount});
      _set(() => shift = Shift.fromJson(data));
      await _loadOverview();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Error al abrir turno';
    }
  }

  Future<String?> closeShift(double closingAmount) async {
    if (shift == null) return 'No hay turno abierto';
    try {
      await api.post('/pos/shifts/${shift!.id}/close', {'closing_amount': closingAmount});
      _set(() => shift = null);
      await _loadOverview();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Error al cerrar turno';
    }
  }

  // ─── Cart Actions ─────────────────────────────────────────────────────
  void cartAdd(CatalogItem item) {
    final idx = cart.indexWhere((l) => l.item.id == item.id);
    if (idx >= 0) {
      cart[idx].quantity++;
    } else {
      cart.add(CartLine(item: item));
    }
    notifyListeners();
  }

  void cartQty(String itemId, int delta) {
    final idx = cart.indexWhere((l) => l.item.id == itemId);
    if (idx < 0) return;
    cart[idx].quantity += delta;
    if (cart[idx].quantity <= 0) cart.removeAt(idx);
    notifyListeners();
  }

  void cartDiscount(String itemId, double pct) {
    final idx = cart.indexWhere((l) => l.item.id == itemId);
    if (idx >= 0) {
      cart[idx].discountPct = pct.clamp(0, 100);
      notifyListeners();
    }
  }

  void cartRemove(String itemId) {
    cart.removeWhere((l) => l.item.id == itemId);
    notifyListeners();
  }

  void cartClear() {
    cart.clear();
    notifyListeners();
  }

  Future<String?> pay(String method, {String? customerId}) async {
    if (shift == null) return 'No hay turno abierto';
    if (cart.isEmpty) return 'El carrito está vacío';
    try {
      final lines = cart
          .map((l) => {
                'catalog_item_id': l.item.id,
                'quantity': l.quantity,
                'discount_pct': l.discountPct,
              })
          .toList();
      await api.post('/pos/sales', {
        'shift_id': shift!.id,
        'lines': lines,
        'pay_method': method,
        if (customerId != null && customerId.isNotEmpty) 'customer_id': customerId,
      });
      cartClear();
      await Future.wait([_loadShift(), _loadOverview()]);
      toast('¡Venta registrada!');
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Error al registrar venta';
    }
  }

  Future<String?> voidSale(String saleId, {String? reason}) async {
    try {
      await api.post('/pos/sales/$saleId/void', {
        'reason': reason ?? 'Anulación desde app móvil',
      });
      await Future.wait([_loadShift(), _loadOverview()]);
      toast('Ticket anulado');
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Error al anular ticket';
    }
  }

  // ─── Appointment Actions ──────────────────────────────────────────────
  Future<String?> createAppointment({
    required String notes,
    required String scheduledStart,
    String? customerId,
    String? staffId,
  }) async {
    try {
      final data = await api.post('/appointments', {
        'notes': notes,
        'scheduled_start': scheduledStart,
        if (customerId != null && customerId.isNotEmpty) 'customer_id': customerId,
        if (staffId != null && staffId.isNotEmpty) 'staff_id': staffId,
      });
      final appt = Appointment.fromJson(data);
      _set(() => appointments = [appt, ...appointments]);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Error al crear cita';
    }
  }

  Future<String?> updateAppointmentStatus(String id, String status) async {
    try {
      await api.patch('/appointments/$id', {'status': status});
      await _loadAppointments();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Error al actualizar cita';
    }
  }
}
