/// Funciones de la app que se agregan o quitan de la membresía (D.15).
///
/// Cada función es un módulo independiente (pos, agenda, crm, inventory). La app solo
/// muestra las pantallas de los módulos activos y ofrece el resto en "Más funciones"
/// con su precio mensual. El precio y lo que está activo los decide el servidor
/// (GET /tenant/membership); [featureCatalog] solo es el respaldo sin conexión y para el
/// teléfono activado con código, y debe coincidir con omniserv-api/internal/modules/membership.
library;

import 'package:flutter/material.dart';

class FeatureInfo {
  const FeatureInfo(
    this.id,
    this.name,
    this.description,
    this.icon,
    this.monthlyCents,
  );
  final String id;
  final String name;
  final String description;
  final IconData icon;
  final int monthlyCents;
}

const featureCatalog = <FeatureInfo>[
  FeatureInfo(
    'pos',
    'Cobrar y caja',
    'Turnos, cobro en efectivo, tarjeta o transferencia y tickets.',
    Icons.point_of_sale,
    34900,
  ),
  FeatureInfo(
    'agenda',
    'Agenda y citas',
    'Citas por persona y hora, con estado y recordatorio.',
    Icons.event_available_outlined,
    14900,
  ),
  FeatureInfo(
    'crm',
    'Clientes',
    'Fichas de clientes con su historial de compras y citas.',
    Icons.people_outline,
    14900,
  ),
  FeatureInfo(
    'inventory',
    'Inventario y proveedores',
    'Existencias, stock crítico, proveedores y compras.',
    Icons.inventory_2_outlined,
    29900,
  ),
];

FeatureInfo? featureInfo(String id) {
  for (final f in featureCatalog) {
    if (f.id == id) return f;
  }
  return null;
}

/// Una función tal como la devuelve el servidor.
class FeatureOffer {
  const FeatureOffer({
    required this.id,
    required this.name,
    required this.description,
    required this.monthlyCents,
    required this.active,
    this.requestId,
  });

  final String id;
  final String name;
  final String description;
  final int monthlyCents;
  final bool active;

  /// Solicitud de compra pendiente de pago, si hay.
  final String? requestId;

  bool get pending => requestId != null && requestId!.isNotEmpty;
  IconData get icon => featureInfo(id)?.icon ?? Icons.extension_outlined;

  factory FeatureOffer.fromJson(Map<String, dynamic> j) => FeatureOffer(
    id: (j['id'] ?? '').toString(),
    name: (j['name'] ?? '').toString(),
    description: (j['description'] ?? '').toString(),
    monthlyCents: (j['monthly_cents'] as num?)?.toInt() ?? 0,
    active: j['active'] == true,
    requestId: (j['request_id'] as String?)?.trim(),
  );
}

class Membership {
  const Membership({
    required this.modules,
    required this.features,
    required this.activeMonthlyCents,
    required this.taxRate,
    required this.canManage,
    required this.devPayment,
  });

  final List<String> modules;
  final List<FeatureOffer> features;
  final int activeMonthlyCents;
  final double taxRate;

  /// Solo el dueño agrega o quita funciones.
  final bool canManage;

  /// El servidor está en desarrollo sin Mercado Pago: se puede simular el pago.
  final bool devPayment;

  bool has(String module) => modules.contains(module);
  List<FeatureOffer> get active => features.where((f) => f.active).toList();
  List<FeatureOffer> get available => features.where((f) => !f.active).toList();

  factory Membership.fromJson(Map<String, dynamic> j) => Membership(
    modules: ((j['modules'] as List?) ?? const [])
        .map((e) => e.toString())
        .toList(),
    features: ((j['features'] as List?) ?? const [])
        .map((e) => FeatureOffer.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
    activeMonthlyCents: (j['active_monthly_cents'] as num?)?.toInt() ?? 0,
    taxRate: (j['tax_rate'] as num?)?.toDouble() ?? 0.16,
    canManage: j['can_manage'] == true,
    devPayment: j['dev_payment'] == true,
  );

  /// Respaldo sin conexión: las funciones de la plantilla, sin poder comprar.
  factory Membership.fallback(List<String> modules) {
    final features = [
      for (final f in featureCatalog)
        FeatureOffer(
          id: f.id,
          name: f.name,
          description: f.description,
          monthlyCents: f.monthlyCents,
          active: modules.contains(f.id),
        ),
    ];
    return Membership(
      modules: [
        for (final f in featureCatalog)
          if (modules.contains(f.id)) f.id,
      ],
      features: features,
      activeMonthlyCents: features
          .where((f) => f.active)
          .fold(0, (s, f) => s + f.monthlyCents),
      taxRate: 0.16,
      canManage: false,
      devPayment: false,
    );
  }
}

/// "$149.00" a partir de centavos.
String centsLabel(int cents) {
  final pesos = cents ~/ 100;
  final cent = (cents % 100).toString().padLeft(2, '0');
  final s = pesos.toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
    buf.write(s[i]);
  }
  return '\$$buf.$cent';
}
