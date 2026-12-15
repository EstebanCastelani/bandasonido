// Cobro de la versión Pro. Parte de main.dart (ver su lista de `part`).
part of '../main.dart';

/// Interruptor del cobro. Mientras sea false no se muestra nada para comprar.
/// Para encenderlo hacen falta también el producto en Play Console, el Worker
/// con COBRO_ACTIVO y, para que Pro tenga sentido, apagar el modo lanzamiento
/// (ver docs/cobro.md).
const bool kCobroActivo = false;

/// Id de la suscripción en Play Console y de sus dos planes base. El servidor
/// exige el mismo id de producto (worker/src/compras.js).
const String kProductoPro = 'pro';
const String kPlanMensual = 'mensual';
const String kPlanAnual = 'anual';

/// Dónde se cancela o cambia una suscripción de Google Play.
const String kUrlSuscripciones =
    'https://play.google.com/store/account/subscriptions?sku=$kProductoPro&package=com.soundcheckpro.app';

/// Con qué marca la app cada compra para que solo sirva a la cuenta que la hizo.
/// El servidor calcula la misma huella y compara.
String huellaDeCuenta(String uid) =>
    sha256.convert(utf8.encode(uid)).toString();

enum ResultadoCompra { activada, pendiente, fallo }

/// Manda el comprobante al servidor, que lo verifica con Google y activa Pro.
Future<ResultadoCompra> verificarCompraEnServidor(String comprobante,
    {required String tokenSesion, http.Client? cliente}) async {
  final c = cliente ?? http.Client();
  try {
    final r = await c
        .post(Uri.parse('$kR2WorkerUrl/compras/verificar'),
            headers: {
              'Authorization': 'Bearer $tokenSesion',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({'token': comprobante}))
        .timeout(const Duration(seconds: 30));
    if (r.statusCode != 200) return ResultadoCompra.fallo;
    final j = jsonDecode(r.body) as Map<String, dynamic>;
    if (j['pro'] == true) return ResultadoCompra.activada;
    return j['pendiente'] == true
        ? ResultadoCompra.pendiente
        : ResultadoCompra.fallo;
  } catch (_) {
    return ResultadoCompra.fallo;
  } finally {
    if (cliente == null) c.close();
  }
}

/// Un plan que se puede comprar, con el precio que informa Google Play en la
/// moneda de la persona.
class OfertaPro {
  final String plan;
  final String precio;
  final ProductDetails? detalle;
  const OfertaPro(this.plan, this.precio, [this.detalle]);
}

/// De lo que devuelve Play, el precio de cada plan base (sin ofertas de prueba).
List<OfertaPro> ofertasDe(List<ProductDetails> productos) {
  final ofertas = <String, OfertaPro>{};
  for (final p in productos) {
    if (p is! GooglePlayProductDetails) continue;
    final indice = p.subscriptionIndex;
    final lista = p.productDetails.subscriptionOfferDetails;
    if (indice == null || lista == null || indice >= lista.length) continue;
    final oferta = lista[indice];
    if (oferta.offerId != null) continue;
    ofertas[oferta.basePlanId] = OfertaPro(oferta.basePlanId, p.price, p);
  }
  return [
    for (final plan in [kPlanMensual, kPlanAnual])
      if (ofertas[plan] != null) ofertas[plan]!,
  ];
}

/// Compra y restaura la suscripción con Google Play. Los avisos de Play llegan
/// por un flujo, incluso al volver a abrir la app con un pago que estaba a
/// medias; por eso se escucha mientras la pantalla de planes está abierta.
class CobroService {
  static InAppPurchase get _tienda => InAppPurchase.instance;

  static bool get disponible =>
      kCobroActivo &&
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android;

  static Future<List<OfertaPro>> ofertas() async {
    if (!await _tienda.isAvailable()) return const [];
    final r = await _tienda.queryProductDetails({kProductoPro});
    return ofertasDe(r.productDetails);
  }

  static StreamSubscription<List<PurchaseDetails>> escuchar(
          void Function(ResultadoCompra) alTerminar) =>
      _tienda.purchaseStream.listen((compras) async {
        for (final c in compras) {
          if (c.productID != kProductoPro) continue;
          if (c.status == PurchaseStatus.pending) {
            alTerminar(ResultadoCompra.pendiente);
            continue;
          }
          if (c.status == PurchaseStatus.error) {
            alTerminar(ResultadoCompra.fallo);
          } else if (c.status == PurchaseStatus.purchased ||
              c.status == PurchaseStatus.restored) {
            final sesion = await AuthService.currentUser?.getIdToken();
            final r = sesion == null
                ? ResultadoCompra.fallo
                : await verificarCompraEnServidor(
                    c.verificationData.serverVerificationData,
                    tokenSesion: sesion);
            alTerminar(r);
            // Si el servidor no pudo verificarla, se deja pendiente para
            // volver a intentarlo con "Restaurar compra".
            if (r != ResultadoCompra.activada) continue;
          }
          if (c.pendingCompletePurchase) await _tienda.completePurchase(c);
        }
      }, onError: (_) => alTerminar(ResultadoCompra.fallo));

  static Future<void> comprar(OfertaPro oferta) async {
    final uid = AuthService.currentUser!.uid;
    await _tienda.buyNonConsumable(
        purchaseParam: PurchaseParam(
            productDetails: oferta.detalle!,
            applicationUserName: huellaDeCuenta(uid)));
  }

  static Future<void> restaurar() => _tienda.restorePurchases(
      applicationUserName: huellaDeCuenta(AuthService.currentUser!.uid));
}

/// Los botones para suscribirse. No toca la tienda: recibe todo de afuera.
class OpcionesPro extends StatelessWidget {
  final List<OfertaPro> ofertas;
  final bool ocupado;
  final void Function(OfertaPro) alComprar;
  final VoidCallback alRestaurar;
  final VoidCallback alAdministrar;
  const OpcionesPro(
      {super.key,
      required this.ofertas,
      required this.ocupado,
      required this.alComprar,
      required this.alRestaurar,
      required this.alAdministrar});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final o in ofertas)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: FilledButton(
            onPressed: ocupado ? null : () => alComprar(o),
            child: Text(
                o.plan == kPlanAnual
                    ? l.proAnual(o.precio)
                    : l.proMensual(o.precio),
                textAlign: TextAlign.center),
          ),
        ),
      Text(l.proRenovacion,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: 8),
      OutlinedButton(
          onPressed: ocupado ? null : alRestaurar, child: Text(l.proRestaurar)),
      TextButton(onPressed: alAdministrar, child: Text(l.proAdministrar)),
    ]);
  }
}

/// La parte de la pantalla de planes que habla con Google Play.
class SeccionCompraPro extends StatefulWidget {
  const SeccionCompraPro({super.key});

  @override
  State<SeccionCompraPro> createState() => _SeccionCompraProState();
}

class _SeccionCompraProState extends State<SeccionCompraPro> {
  StreamSubscription<List<PurchaseDetails>>? _compras;
  List<OfertaPro>? _ofertas;
  bool _ocupado = false;

  @override
  void initState() {
    super.initState();
    _compras = CobroService.escuchar(_terminar);
    CobroService.ofertas().then((o) {
      if (mounted) setState(() => _ofertas = o);
    }).catchError((Object e) {
      debugPrint('Planes: $e');
      if (mounted) setState(() => _ofertas = const []);
    });
  }

  @override
  void dispose() {
    _compras?.cancel();
    super.dispose();
  }

  void _terminar(ResultadoCompra r) {
    if (!mounted) return;
    final l = context.l10n;
    setState(() => _ocupado = false);
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(
          content: Text(switch (r) {
        ResultadoCompra.activada => l.proActivada,
        ResultadoCompra.pendiente => l.proPendiente,
        ResultadoCompra.fallo => l.proError,
      })));
  }

  Future<void> _hacer(Future<void> Function() tarea) async {
    setState(() => _ocupado = true);
    try {
      await tarea();
    } catch (e) {
      debugPrint('Compra: $e');
      _terminar(ResultadoCompra.fallo);
      return;
    }
    // La respuesta llega por el flujo de compras; no se deja trabado el botón.
    if (mounted) setState(() => _ocupado = false);
  }

  @override
  Widget build(BuildContext context) {
    final ofertas = _ofertas;
    if (ofertas == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return OpcionesPro(
      ofertas: ofertas,
      ocupado: _ocupado,
      alComprar: (o) => _hacer(() => CobroService.comprar(o)),
      alRestaurar: () => _hacer(CobroService.restaurar),
      alAdministrar: () => launchUrl(Uri.parse(kUrlSuscripciones),
          mode: LaunchMode.externalApplication),
    );
  }
}
