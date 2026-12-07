import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:omniserv_mobile/core/plantilla.dart';
import 'package:omniserv_mobile/shared/theme/omni_theme.dart';

/// Manual de usuario: se muestra la primera vez que se abre la app y se puede volver a abrir
/// desde Más → Manual de usuario (dueño) o desde el inicio del teléfono activado.
class ManualScreen extends StatefulWidget {
  const ManualScreen({super.key});

  static const _kSeen = 'manual_seen_v1';

  static Future<bool> seen() async => (await SharedPreferences.getInstance()).getBool(_kSeen) ?? false;

  static Future<void> open(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ManualScreen()));

  @override
  State<ManualScreen> createState() => _ManualScreenState();
}

class _Page {
  const _Page(this.icon, this.title, this.points);
  final IconData icon;
  final String title;
  final List<String> points;
}

const _comunes = [
  _Page(Icons.waving_hand_outlined, 'Bienvenido a OmniServ', [
    'Con esta app cobras, ves tus citas y revisas tu negocio desde el celular.',
    'Esta guía dura un minuto. Desliza hacia la izquierda o toca "Siguiente".',
  ]),
  _Page(Icons.key_outlined, '1. Activa el teléfono con tu clave', [
    'La primera vez escribe o escanea la clave de activación (OMNI-XXXX-XXXX-XXXX). El dueño la recibió al pagar su plan y la ve en "Mi cuenta" del sitio.',
    'El teléfono descarga tu negocio y queda activado: no vuelve a pedir la clave.',
  ]),
  _Page(Icons.login, '2. Entra con tu PIN', [
    'En "¿Quién usa el teléfono?" toca tu nombre y escribe tu PIN. Funciona aunque no haya señal.',
    'Si nadie tiene PIN todavía, el dueño toca "Soy el dueño: crear mi PIN" (necesita internet). Es el mismo PIN que en la computadora.',
    'El PIN de los empleados lo pone el dueño en Ajustes → Usuarios. El dueño también puede entrar con el correo y la contraseña de su negocio ("Soy dueño: entrar con correo").',
  ]),
  _Page(Icons.point_of_sale, '3. Cobra en 3 toques', [
    'Abre la pestaña "Cobrar". La primera vez del día te pide abrir la caja con el efectivo inicial.',
    'Toca los productos para agregarlos. Usa + y − para cambiar la cantidad.',
    'Elige cómo pagó el cliente: Efectivo, Tarjeta o Transferencia.',
  ]),
  _Page(Icons.qr_code_2, '4. Cobra por transferencia con QR', [
    'Al tocar "Transferencia" aparece un código QR con tu CLABE y el nombre del titular.',
    'El cliente lo escanea con su cámara y copia los datos en su app del banco.',
    'Cuando veas el depósito, toca "Ya la recibí". El dueño registra la CLABE en Más → Cobro por transferencia.',
  ]),
  _Page(Icons.calendar_today, '5. Tu día y tus citas', [
    '"Hoy" te muestra lo vendido, la caja y lo que falta por hacer.',
    '"Agenda" muestra las citas. Desde cada cita puedes confirmarla, marcarla como completada o cancelarla.',
    'En "Más" están los clientes, el inventario, los reportes y los ajustes.',
  ]),
  _Page(Icons.cloud_off_outlined, '6. Sin internet también funciona', [
    'Si se va la señal, las ventas se guardan en el teléfono y se envían solas cuando vuelve.',
    'En el teléfono de un empleado, el botón de sincronizar (flechas en círculo) las envía en ese momento.',
  ]),
  _Page(Icons.add_circle_outline, 'Agrega o quita funciones', [
    'La app solo muestra las funciones de tu membresía. En Más → Más funciones ves las que faltan y cuánto suman al mes.',
    'El dueño marca las que quiere y toca "Agregar a mi membresía". Al confirmarse el pago aparecen en la app.',
    'Lo que no uses lo puedes quitar ahí mismo: tus datos no se borran si la vuelves a agregar.',
  ]),
  _Page(Icons.help_outline, '¿Dudas?', [
    'Puedes volver a ver esta guía cuando quieras en Más → Manual de usuario.',
    'En el teléfono de un empleado, toca el ícono "?" de arriba.',
  ]),
];

/// Consejos propios de cada plantilla (D.14).
const _porPlantilla = <String, _Page>{
  'salon': _Page(Icons.content_cut, 'En tu salón', [
    'En "Agenda" ves las citas de cada estilista; en Más → Agenda del personal, la siguiente cita y los huecos libres.',
    'Al terminar el servicio, cóbralo en "Cobrar" y registra la venta en la ficha del cliente.',
  ]),
  'mostrador': _Page(Icons.storefront_outlined, 'En tu mostrador', [
    'Cobra rápido en "Cobrar" y cierra el día en Más → Corte de turno.',
    'En Más → Inventario ves lo que se está acabando antes de que te quedes sin mercancía.',
  ]),
  'restaurante': _Page(Icons.restaurant_menu, 'En tu restaurante', [
    'En Más → Comanda de cocina ves los platillos por mesa: preparando, listo y entregado.',
    'Cobra cada cuenta en "Cobrar"; con transferencia, el cliente escanea tu QR.',
  ]),
  'inventario': _Page(Icons.inventory_2_outlined, 'En tu almacén', [
    'En Más → Inventario revisas existencias y el stock crítico; en Proveedores, a quién pedirle.',
    'Si necesitas cobrar desde el celular, agrega "Cobrar y caja" en Más → Más funciones.',
  ]),
};

/// En las APK de plantilla (D.16) la app abre en la app de su plantilla, sin barra inferior.
const _webPlantilla = bool.fromEnvironment('WEB_PLANTILLA');

/// Páginas del manual de esta app: bienvenida con el nombre de la plantilla y sus consejos.
List<_Page> get _pages {
  final p = plantillaActual;
  final extra = _porPlantilla[p.id];
  return [
    _Page(_comunes.first.icon, 'Bienvenido a ${p.appName}', [
      if (p.id != 'general') 'Esta app está hecha para: ${p.giro}.',
      ..._comunes.first.points,
    ]),
    if (_webPlantilla)
      _Page(Icons.shopping_bag_outlined, 'Tu app y "Mi plan"', [
        'Al abrir ves tu app completa: "${p.webLabel}", con datos de ejemplo, tal como la usarás en tu negocio.',
        'La bolsa "Mi plan" (arriba a la derecha) muestra tu plan: eliges tu tamaño y funciones y ves el precio al momento.',
        'En "Mi plan", el botón "Activar" lleva a "Mi negocio": entras con tu código o tu correo para cobrar, ver tus citas y tus reportes.',
      ]),
    ?extra,
    ..._comunes.skip(1),
  ];
}

class _ManualScreenState extends State<ManualScreen> {
  final _ctrl = PageController();
  int _page = 0;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    await (await SharedPreferences.getInstance()).setBool(ManualScreen._kSeen, true);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final last = _page == _pages.length - 1;
    return Scaffold(
      backgroundColor: OmniColors.canvas,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(onPressed: _finish, child: const Text('Saltar')),
            ),
            Expanded(
              child: PageView.builder(
                controller: _ctrl,
                itemCount: _pages.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (_, i) {
                  final p = _pages[i];
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(28, 24, 28, 24),
                    children: [
                      // Align: en un ListView el Container se estiraría a todo el ancho.
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          width: 72,
                          height: 72,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(color: OmniColors.ink, borderRadius: BorderRadius.circular(16)),
                          child: Icon(p.icon, color: Colors.white, size: 36),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(p.title, style: GoogleFonts.plusJakartaSans(fontSize: 26, fontWeight: FontWeight.w800, height: 1.15)),
                      const SizedBox(height: 16),
                      for (final t in p.points)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Padding(
                                padding: EdgeInsets.only(top: 3, right: 10),
                                child: Icon(Icons.check_circle, size: 18, color: OmniColors.cash),
                              ),
                              Expanded(
                                child: Text(t, style: GoogleFonts.plusJakartaSans(fontSize: 16, height: 1.4, color: OmniColors.ink)),
                              ),
                            ],
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _pages.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == _page ? 22 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == _page ? OmniColors.ink : OmniColors.divider,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  if (_page > 0)
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(minimumSize: const Size(0, 54)),
                        onPressed: () => _ctrl.previousPage(duration: const Duration(milliseconds: 250), curve: Curves.easeOut),
                        child: const Text('Atrás'),
                      ),
                    ),
                  if (_page > 0) const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: FilledButton(
                      style: FilledButton.styleFrom(minimumSize: const Size(0, 54)),
                      onPressed: last
                          ? _finish
                          : () => _ctrl.nextPage(duration: const Duration(milliseconds: 250), curve: Curves.easeOut),
                      child: Text(last ? 'Empezar' : 'Siguiente'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
