/// Plantilla con la que se compiló la app (D.14).
///
/// Es el mismo código para todas: cada APK se compila con
///   --dart-define=PLANTILLA=salon   (y `-Pplantilla=salon` para Gradle, ver scripts/build-plantillas.sh)
/// La plantilla define el nombre de la app, las funciones con las que se vende y la
/// pantalla de inicio. Las funciones que de verdad están activas las decide el
/// servidor (membresía del negocio); la plantilla solo es el punto de partida.
library;

class Plantilla {
  const Plantilla({
    required this.id,
    required this.appName,
    required this.giro,
    required this.baseModules,
    required this.webPath,
    required this.webLabel,
  });

  final String id;

  /// Nombre que se ve en la app (el del ícono lo pone Gradle).
  final String appName;

  /// Para qué tipo de negocio es.
  final String giro;

  /// Funciones que trae la plantilla (módulos de la app: pos, agenda, crm, inventory).
  final List<String> baseModules;

  /// Pantalla de la web empaquetada con la que abre la app (D.16), p. ej. `/?app=salon`
  /// (la vista de app terminada de omniserv-web/src/apps).
  final String webPath;

  /// Nombre de esa pestaña en la barra inferior.
  final String webLabel;

  /// La comanda de cocina solo tiene sentido en restaurantes (y en la app general).
  bool get muestraComanda => id == 'general' || id == 'restaurante';

  /// La ruta de reparto, en negocios que entregan mercancía (no en salón ni restaurante).
  bool get muestraRuta => id == 'general' || id == 'mostrador' || id == 'inventario';
}

const plantillas = <String, Plantilla>{
  'general': Plantilla(
    id: 'general',
    appName: 'OmniServ',
    giro: 'Cualquier negocio',
    baseModules: ['pos', 'agenda', 'crm', 'inventory'],
    webPath: '/',
    webLabel: 'Plantillas',
  ),
  'salon': Plantilla(
    id: 'salon',
    appName: 'OmniServ Salón',
    giro: 'Salón, barbería y estética',
    baseModules: ['agenda', 'pos', 'crm'],
    webPath: '/?app=salon',
    webLabel: 'Mi salón',
  ),
  'mostrador': Plantilla(
    id: 'mostrador',
    appName: 'OmniServ Mostrador',
    giro: 'Tienda, abarrotes y mostrador',
    baseModules: ['pos', 'inventory', 'crm'],
    webPath: '/?app=mostrador',
    webLabel: 'Mi caja',
  ),
  'restaurante': Plantilla(
    id: 'restaurante',
    appName: 'OmniServ Restaurante',
    giro: 'Restaurante, cafetería y comida',
    baseModules: ['pos'],
    webPath: '/?app=restaurante',
    webLabel: 'Mis mesas',
  ),
  'inventario': Plantilla(
    id: 'inventario',
    appName: 'OmniServ Inventario',
    giro: 'Almacén, inventario y compras',
    baseModules: ['inventory'],
    webPath: '/?app=inventario',
    webLabel: 'Mi almacén',
  ),
};

const _definedPlantilla = String.fromEnvironment(
  'PLANTILLA',
  defaultValue: 'general',
);

/// Plantilla de este build. Si el valor no existe se usa la general.
final Plantilla plantillaActual =
    plantillas[_definedPlantilla] ?? plantillas['general']!;
