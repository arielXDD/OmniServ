import 'package:flutter/material.dart';
import 'package:omniserv_mobile/shared/models/models.dart';
import 'package:omniserv_mobile/core/models/device_session.dart';
import 'package:omniserv_mobile/core/net/api_client.dart';
import 'package:omniserv_mobile/core/device_runtime.dart';
import 'package:omniserv_mobile/core/membership.dart';
import 'package:omniserv_mobile/core/plantilla.dart';
import 'package:omniserv_mobile/modules/owner/offline_service.dart';
import 'package:omniserv_mobile/modules/pos/ticket_service.dart';
import 'package:omniserv_mobile/shared/utils/format.dart';


enum LoadState { idle, loading, error }

class LoginResult {
  final bool success;
  final bool mfaRequired;
  final String? mfaToken;
  final String? error;

  LoginResult.success() : success = true, mfaRequired = false, mfaToken = null, error = null;
  LoginResult.mfa(this.mfaToken) : success = false, mfaRequired = true, error = null;
  LoginResult.failure(this.error) : success = false, mfaRequired = false, mfaToken = null;
}

class SaleResult {
  final bool success;
  final bool isOffline;
  final String? error;
  final TicketData? ticket;

  SaleResult.success(this.ticket) : success = true, isOffline = false, error = null;
  SaleResult.offline(this.ticket) : success = true, isOffline = true, error = null;
  SaleResult.failure(this.error) : success = false, isOffline = false, ticket = null;
}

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

  // ─── Inventory & Suppliers ───────────────────────────────────────────
  List<InventoryItem> inventory = [];
  List<InventoryItem> get lowStock => inventory.where((i) => i.isLow).toList();
  List<Supplier> suppliers = [];

  // ─── Overview ────────────────────────────────────────────────────────
  Overview? overview;

  // ─── Offline Queue Count ─────────────────────────────────────────────
  int pendingOfflineCount = 0;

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

  Future<void> refreshOfflineCount() async {
    final queue = await offline.getQueue();
    _set(() => pendingOfflineCount = queue.length);
  }

  // ─── Membresía: funciones activas y "Más funciones" (D.15) ────────────
  /// Lo que el negocio tiene contratado. Sin conexión, las funciones de la plantilla.
  Membership membership = Membership.fallback(plantillaActual.baseModules);

  bool hasModule(String module) => membership.has(module);

  Future<void> loadMembership() async {
    try {
      final data = await api.get('/tenant/membership');
      final m = Membership.fromJson(Map<String, dynamic>.from(data as Map));
      _set(() => membership = m);
      await offline.cacheModules(m.modules);
    } catch (_) {
      final cached = await offline.getCachedModules();
      if (cached != null) _set(() => membership = Membership.fallback(cached));
    }
  }

  /// Aplica la respuesta del servidor y renueva el token para que traiga los módulos nuevos.
  Future<void> _applyMembership(dynamic data) async {
    final m = Membership.fromJson(Map<String, dynamic>.from(data as Map));
    _set(() => membership = m);
    await offline.cacheModules(m.modules);
    await api.refreshSession();
  }

  /// Pide agregar funciones. Devuelve null si salió bien o el mensaje de error.
  Future<String?> requestFeatures(List<String> modules) async {
    try {
      for (final m in modules) {
        final data = await api.post('/tenant/membership/requests', {'module': m});
        _set(() => membership = Membership.fromJson(Map<String, dynamic>.from(data as Map)));
      }
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'No se pudo enviar la solicitud. Revisa la conexión.';
    }
  }

  /// Pago simulado (solo servidor de desarrollo sin Mercado Pago).
  Future<String?> approveSimulated(List<String> requestIds) async {
    try {
      for (final id in requestIds) {
        await _applyMembership(await api.post('/tenant/membership/requests/$id/dev-approve', {}));
      }
      await loadAll();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'No se pudo confirmar el pago. Revisa la conexión.';
    }
  }

  Future<String?> cancelRequest(String requestId) async {
    try {
      final data = await api.post('/tenant/membership/requests/$requestId/cancel', {});
      _set(() => membership = Membership.fromJson(Map<String, dynamic>.from(data as Map)));
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'No se pudo cancelar. Revisa la conexión.';
    }
  }

  Future<String?> removeFeature(String module) async {
    try {
      await _applyMembership(await api.post('/tenant/membership/modules/$module/remove', {}));
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'No se pudo quitar la función. Revisa la conexión.';
    }
  }

  Future<void> loadAll() async {
    _set(() => loadState = LoadState.loading);
    try {
      await loadMembership();
      final m = membership;
      // Solo se cargan los datos de las funciones activas.
      await Future.wait([
        if (m.has('pos')) _loadShift(),
        if (m.has('pos') || m.has('inventory')) _loadCatalog(),
        if (m.has('agenda')) _loadAppointments(),
        if (m.has('crm') || m.has('pos')) _loadCustomers(),
        if (m.has('inventory')) _loadInventory(),
        if (m.has('inventory')) _loadSuppliers(),
        _loadOverview(),
        refreshOfflineCount(),
      ]);
      _set(() => loadState = LoadState.idle);
    } catch (e) {
      // Si falla la red, cargar desde el almacenamiento local offline
      await _loadFromOfflineCache();
      _set(() {
        loadState = LoadState.error;
        loadError = e.toString();
      });
    }
  }

  Future<void> _loadFromOfflineCache() async {
    final cachedCatalog = await offline.getCachedCatalog();
    final cachedCustomers = await offline.getCachedCustomers();
    final cachedShift = await offline.getCachedShift();
    final queue = await offline.getQueue();

    _set(() {
      if (cachedCatalog.isNotEmpty) catalog = cachedCatalog;
      if (cachedCustomers.isNotEmpty) customers = cachedCustomers;
      if (cachedShift != null) shift = cachedShift;
      pendingOfflineCount = queue.length;
    });
  }

  Future<void> _loadShift() async {
    try {
      final data = await api.get('/pos/shifts/current');
      final s = Shift.fromJson(data);
      _set(() => shift = s);
      await offline.cacheShift(s);
    } catch (_) {
      final cached = await offline.getCachedShift();
      _set(() => shift = cached);
    }
  }

  Future<void> _loadCatalog() async {
    try {
      final data = await api.get('/sync/catalog');
      final items = (data['items'] as List? ?? []).map((i) => CatalogItem.fromJson(i)).toList();
      final active = items.where((i) => i.isActive).toList();
      _set(() => catalog = active);
      await offline.cacheCatalog(active);
    } catch (_) {
      final cached = await offline.getCachedCatalog();
      if (cached.isNotEmpty) {
        _set(() => catalog = cached);
      }
    }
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
      final list = (data as List? ?? []).map((c) => Customer.fromJson(c)).toList();
      _set(() => customers = list);
      await offline.cacheCustomers(list);
    } catch (_) {
      final cached = await offline.getCachedCustomers();
      if (cached.isNotEmpty) {
        _set(() => customers = cached);
      }
    }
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

  Future<String?> createCatalogItem({
    required String name,
    required String type,
    String? sku,
    required double basePrice,
    double taxRatePct = 16.0,
    bool trackInventory = false,
    double minStock = 0,
    double initialQty = 0,
  }) async {
    try {
      await api.post('/catalog/items', {
        'name': name,
        'type': type,
        'sku': sku ?? '',
        'base_price': basePrice,
        'tax_rate_pct': taxRatePct,
        'track_inventory': trackInventory,
        'min_stock': minStock,
        'initial_qty': initialQty,
      });
      await Future.wait([_loadCatalog(), _loadInventory(), _loadOverview()]);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Error al crear ítem en catálogo';
    }
  }

  Future<String?> openCashDrawer() async {
    try {
      await api.post('/pos/drawer/open', {});
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Error al registrar apertura de cajón';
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

  Future<void> _loadSuppliers() async {
    try {
      final data = await api.get('/inventory/suppliers');
      _set(() => suppliers = (data as List? ?? []).map((s) => Supplier.fromJson(s)).toList());
    } catch (_) {}
  }

  Future<String?> createSupplier({
    required String name,
    String? contactName,
    String? email,
    String? phone,
  }) async {
    try {
      await api.post('/inventory/suppliers', {
        'name': name,
        'contact_name': contactName ?? '',
        'email': email ?? '',
        'phone': phone ?? '',
      });
      await _loadSuppliers();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Error al registrar proveedor';
    }
  }

  Future<void> _loadOverview() async {
    try {
      final data = await api.get('/reports/overview');
      _set(() => overview = Overview.fromJson(data));
    } catch (_) {}
  }

  // ─── Auth Actions ─────────────────────────────────────────────────────
  Future<LoginResult> login(String email, String password) async {
    try {
      final data = await api.post('/auth/login', {
        'email': email,
        'password': password,
        'audience': 'mobile',
      });

      if (data['mfa_required'] == true) {
        return LoginResult.mfa(data['mfa_token'] as String?);
      }
      // Tu rol exige MFA y aún no lo configuraste: el alta se hace desde el panel web.
      if (data['mfa_setup_required'] == true) {
        return LoginResult.failure(
            'Tu cuenta requiere verificación en dos pasos. Actívala primero desde el panel web.');
      }

      final token = data['access_token'] ?? data['token'];
      if (token != null) {
        await api.saveToken(token, refreshToken: data['refresh_token'] as String?);
      }
      final meData = await api.get('/auth/me');
      _set(() => user = User.fromJson(meData));
      await loadAll();
      return LoginResult.success();
    } on ApiException catch (e) {
      return LoginResult.failure(e.message);
    } catch (e) {
      return LoginResult.failure('Error de conexión: $e');
    }
  }

  Future<String?> loginMFA(String mfaToken, String code) async {
    try {
      final data = await api.post('/auth/login/mfa', {
        'mfa_token': mfaToken,
        'code': code,
      });
      final token = data['access_token'] ?? data['token'];
      if (token != null) {
        await api.saveToken(token, refreshToken: data['refresh_token'] as String?);
      }
      final meData = await api.get('/auth/me');
      _set(() => user = User.fromJson(meData));
      await loadAll();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return 'Error de verificación: $e';
    }
  }

  // ─── Dispositivo activado con código (M1.3 / M1.5) ─────────────────────
  // Reemplaza el pairing viejo (/auth/devices/enroll), que fallaba sin sesión (M12).

  DeviceSession? get deviceSession => api.device;

  /// Canjea el código de activación. Devuelve null si salió bien o el mensaje de error.
  Future<String?> activateDevice(String code, Map<String, String> deviceInfo) async {
    try {
      await api.redeem(code, deviceInfo);
      _set(() {});
      return null;
    } on ApiException catch (e) {
      if (e.statusCode == 429) {
        return 'Demasiados intentos. Espera unos minutos antes de volver a intentar.';
      }
      if (e.statusCode == 401) {
        return 'El código no es válido, ya venció o no tiene lugares disponibles.';
      }
      return e.message;
    } catch (_) {
      return 'No se pudo conectar con el servidor. Revisa tu conexión.';
    }
  }

  /// Borra la sesión del dispositivo (desvinculación o borrado remoto).
  Future<void> forgetDevice() async {
    await api.clearDeviceSession();
    await deviceRuntime.wipe();
    _set(() {});
  }

  Future<void> logout() async {
    await api.clearToken();
    await offline.clearCaches().catchError((_) {});
    _set(() {
      user = null;
      shift = null;
      catalog = [];
      cart = [];
      appointments = [];
      customers = [];
      inventory = [];
      overview = null;
      pendingOfflineCount = 0;
    });
  }

  // ─── Shift Actions ────────────────────────────────────────────────────
  Future<String?> openShift(double amount) async {
    try {
      final data = await api.post('/pos/shifts', {'opening_amount': amount});
      final s = Shift.fromJson(data);
      _set(() => shift = s);
      await offline.cacheShift(s);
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
      await offline.cacheShift(null);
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

  // ─── POS Cobro & Ticket & Offline Queue ─────────────────────────────────
  Future<SaleResult> pay(String method, {String? customerId}) async {
    if (shift == null) return SaleResult.failure('No hay turno abierto');
    if (cart.isEmpty) return SaleResult.failure('El carrito está vacío');

    // Construir desglose de ticket
    final items = cart
        .map((l) => TicketItem(
              name: l.item.name,
              quantity: l.quantity,
              unitPrice: l.item.basePrice,
              discountPct: l.discountPct,
              lineTotal: l.lineTotal,
            ))
        .toList();

    final total = cartTotal;
    final subtotal = cart.fold(0.0, (s, l) => s + (l.item.basePrice * l.quantity));
    final discountTotal = cart.fold(
        0.0, (s, l) => s + (l.item.basePrice * l.quantity * (l.discountPct / 100)));
    final customer = customers.where((c) => c.id == customerId).firstOrNull;

    final itemsPayload = cart
        .map((l) => {
              'item_id': l.item.id,
              'quantity': l.quantity.toDouble(),
              'discount_pct': l.discountPct.toDouble(),
            })
        .toList();

    final payload = {
      'event_id': generateUuid(),
      'shift_id': shift!.id,
      'items': itemsPayload,
      'payments': [
        {
          'method': method,
          'amount': (total * 100).round() / 100.0,
        }
      ],
      if (customerId != null && customerId.isNotEmpty) 'customer_id': customerId,
    };

    try {
      final res = await api.post('/pos/sales', payload);

      final ticketNum = res['ticket_number']?.toString() ?? '${DateTime.now().millisecondsSinceEpoch % 10000}';

      final ticket = TicketData(
        ticketNumber: ticketNum,
        date: DateTime.now(),
        cashierName: user?.name ?? 'Cajero',
        customerName: customer?.fullName,
        items: items,
        subtotal: subtotal,
        discountTotal: discountTotal,
        total: total,
        payMethod: method,
      );

      cartClear();
      await Future.wait([_loadShift(), _loadOverview()]);
      toast('¡Venta registrada!');
      return SaleResult.success(ticket);
    } catch (e) {
      // Si falla por problemas de red o servidor no disponible, encolar offline
      await offline.enqueueSale(
        payload: payload,
        total: total,
        payMethod: method,
        itemsCount: cartCount,
      );

      final queue = await offline.getQueue();
      _set(() => pendingOfflineCount = queue.length);

      final offlineTicketNum = 'OFF-${DateTime.now().millisecondsSinceEpoch % 10000}';
      final ticket = TicketData(
        ticketNumber: offlineTicketNum,
        date: DateTime.now(),
        cashierName: user?.name ?? 'Cajero',
        customerName: customer?.fullName,
        items: items,
        subtotal: subtotal,
        discountTotal: discountTotal,
        total: total,
        payMethod: method,
      );

      cartClear();
      toast('¡Venta guardada en cola offline!');
      return SaleResult.offline(ticket);
    }
  }

  Future<int> syncOfflineSales() async {
    final synced = await offline.syncQueue(api);
    if (synced > 0) {
      await refreshOfflineCount();
      await Future.wait([_loadShift(), _loadOverview()]);
      toast('Se sincronizaron $synced venta(s) offline');
    }
    return synced;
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

  // ─── PIN Unlock / Auth ───────────────────────────────────────────────
  /// Verifica el PIN del dispositivo contra el servidor.
  /// Fail-closed: cualquier error (red, PIN incorrecto, bloqueo) cuenta como PIN inválido.
  /// Nunca hay desbloqueo "de respaldo" sin verificación (hallazgo H4).
  Future<bool> verifyPin(String pin) async {
    try {
      final res = await api.post('/auth/pin/verify', {'pin': pin});
      return res['valid'] == true;
    } catch (_) {
      return false;
    }
  }
}

