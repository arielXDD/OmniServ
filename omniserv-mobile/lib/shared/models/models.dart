// Modelos de dominio alineados con la API de OmniServ

class User {
  final String id;
  final String email;
  final String name;
  final String role;
  final String tenantId;

  const User({
    required this.id,
    required this.email,
    required this.name,
    required this.role,
    required this.tenantId,
  });

  factory User.fromJson(Map<String, dynamic> j) => User(
        id: j['id'] ?? '',
        email: j['email'] ?? '',
        name: j['name'] ?? j['email'] ?? '',
        role: j['role'] ?? 'staff',
        tenantId: j['tenant_id'] ?? '',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'name': name,
        'role': role,
        'tenant_id': tenantId,
      };
}

class CatalogItem {
  final String id;
  final String name;
  final String type; // 'service' | 'product'
  final double basePrice;
  final double taxRatePct;
  final bool isActive;

  const CatalogItem({
    required this.id,
    required this.name,
    required this.type,
    required this.basePrice,
    required this.taxRatePct,
    required this.isActive,
  });

  factory CatalogItem.fromJson(Map<String, dynamic> j) => CatalogItem(
        id: j['id'] ?? '',
        name: j['name'] ?? '',
        type: j['type'] ?? 'service',
        basePrice: (j['base_price'] ?? 0).toDouble(),
        taxRatePct: (j['tax_rate_pct'] ?? 16).toDouble(),
        isActive: j['is_active'] ?? true,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'type': type,
        'base_price': basePrice,
        'tax_rate_pct': taxRatePct,
        'is_active': isActive,
      };
}

class CartLine {
  final CatalogItem item;
  int quantity;
  double discountPct;

  CartLine({required this.item, this.quantity = 1, this.discountPct = 0});

  double get lineTotal =>
      item.basePrice *
      (1 - discountPct / 100) *
      (1 + (item.taxRatePct) / 100) *
      quantity;
}

class Shift {
  final String id;
  final double openingAmount;
  final double expectedAmount;
  final bool isOpen;

  const Shift({
    required this.id,
    required this.openingAmount,
    required this.expectedAmount,
    required this.isOpen,
  });

  factory Shift.fromJson(Map<String, dynamic> j) => Shift(
        id: j['id'] ?? '',
        openingAmount: (j['opening_amount'] ?? 0).toDouble(),
        expectedAmount: (j['expected_amount'] ?? 0).toDouble(),
        isOpen: j['status'] == 'open',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'opening_amount': openingAmount,
        'expected_amount': expectedAmount,
        'status': isOpen ? 'open' : 'closed',
      };
}

class Appointment {
  final String id;
  final String notes;
  final String status; // pending, confirmed, completed, cancelled, no_show
  final String scheduledStart;
  final String staffName;
  final String? customerName;

  const Appointment({
    required this.id,
    required this.notes,
    required this.status,
    required this.scheduledStart,
    required this.staffName,
    this.customerName,
  });

  factory Appointment.fromJson(Map<String, dynamic> j) => Appointment(
        id: j['id'] ?? '',
        notes: j['notes'] ?? '',
        status: j['status'] ?? 'pending',
        scheduledStart: j['scheduled_start'] ?? '',
        staffName: j['staff_name'] ?? '—',
        customerName: j['customer_name'],
      );
}

class Customer {
  final String id;
  final String fullName;
  final String? phone;
  final String? email;
  final String? notes;

  const Customer({
    required this.id,
    required this.fullName,
    this.phone,
    this.email,
    this.notes,
  });

  factory Customer.fromJson(Map<String, dynamic> j) => Customer(
        id: j['id'] ?? '',
        fullName: j['full_name'] ?? j['name'] ?? '',
        phone: j['phone'],
        email: j['email'],
        notes: j['notes'],
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'full_name': fullName,
        'phone': phone,
        'email': email,
        'notes': notes,
      };
}

class CustomerHistory {
  final List<RecentSale> sales;
  final List<Appointment> appointments;

  const CustomerHistory({
    required this.sales,
    required this.appointments,
  });

  factory CustomerHistory.fromJson(Map<String, dynamic> j) => CustomerHistory(
        sales: (j['sales'] as List? ?? []).map((s) => RecentSale.fromJson(s)).toList(),
        appointments: (j['appointments'] as List? ?? []).map((a) => Appointment.fromJson(a)).toList(),
      );
}

class InventoryItem {
  final String id;
  final String name;
  final int quantity;
  final int minStock;
  final String unit;

  const InventoryItem({
    required this.id,
    required this.name,
    required this.quantity,
    required this.minStock,
    required this.unit,
  });

  bool get isLow => quantity <= minStock;

  factory InventoryItem.fromJson(Map<String, dynamic> j) => InventoryItem(
        id: (j['item_id'] ?? j['id'] ?? '').toString(),
        name: (j['name'] ?? '').toString(),
        quantity: (j['quantity'] ?? 0).toInt(),
        minStock: (j['min_stock'] ?? 0).toInt(),
        unit: (j['unit'] ?? 'pz').toString(),
      );
}

class RecentSale {
  final String id;
  final String ticketNumber;
  final double total;
  final String payMethod;
  final String itemSummary;
  final String customerName;
  final String createdAt;
  final String status;

  const RecentSale({
    required this.id,
    required this.ticketNumber,
    required this.total,
    required this.payMethod,
    required this.itemSummary,
    required this.customerName,
    required this.createdAt,
    required this.status,
  });

  factory RecentSale.fromJson(Map<String, dynamic> j) => RecentSale(
        id: j['id'] ?? '',
        ticketNumber: j['ticket_number']?.toString() ?? (j['id'] ?? '').toString().substring(0, 4),
        total: (j['total'] ?? 0).toDouble(),
        payMethod: j['pay_method'] ?? 'cash',
        itemSummary: j['item_summary'] ?? '',
        customerName: j['customer_name'] ?? 'Mostrador',
        createdAt: j['created_at'] ?? '',
        status: j['status'] ?? 'paid',
      );
}

class Overview {
  final double todaySalesTotal;
  final int todaySalesCount;
  final int lowStockCount;
  final List<Map<String, dynamic>> lowStockItems;
  final List<RecentSale> recentSales;
  final Map<String, dynamic> shift;

  const Overview({
    required this.todaySalesTotal,
    required this.todaySalesCount,
    required this.lowStockCount,
    required this.lowStockItems,
    required this.recentSales,
    required this.shift,
  });

  factory Overview.fromJson(Map<String, dynamic> j) => Overview(
        todaySalesTotal: (j['today_sales_total'] ?? 0).toDouble(),
        todaySalesCount: (j['today_sales_count'] ?? 0).toInt(),
        lowStockCount: (j['low_stock_count'] ?? 0).toInt(),
        lowStockItems: List<Map<String, dynamic>>.from(j['low_stock_items'] ?? []),
        recentSales: (j['recent_sales'] as List? ?? []).map((s) => RecentSale.fromJson(s)).toList(),
        shift: j['shift'] ?? {'open': false, 'expected_amount': 0},
      );
}

class Supplier {
  final String id;
  final String name;
  final String contactName;
  final String email;
  final String phone;
  final String status;

  const Supplier({
    required this.id,
    required this.name,
    required this.contactName,
    required this.email,
    required this.phone,
    required this.status,
  });

  factory Supplier.fromJson(Map<String, dynamic> j) => Supplier(
        id: (j['id'] ?? '').toString(),
        name: (j['name'] ?? '').toString(),
        contactName: (j['contact_name'] ?? '').toString(),
        email: (j['email'] ?? '').toString(),
        phone: (j['phone'] ?? '').toString(),
        status: (j['status'] ?? 'active').toString(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'contact_name': contactName,
        'email': email,
        'phone': phone,
        'status': status,
      };
}
