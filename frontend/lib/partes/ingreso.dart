// Inicio de sesión, registro y verificación. Parte de main.dart (ver su lista de `part`).
part of '../main.dart';

// --- PANTALLA DE LOGIN / REGISTRO ---

class AuthScreen extends StatefulWidget {
  /// Abre el formulario ya en modo "Crear cuenta" (botón de la pantalla de
  /// presentación).
  final bool modoRegistroInicial;

  const AuthScreen({super.key, this.modoRegistroInicial = false});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  @override
  void initState() {
    super.initState();
    _modoRegistro = widget.modoRegistroInicial;
  }

  final _formKey = GlobalKey<FormState>();

  final _nombreController = TextEditingController();

  final _rolController = TextEditingController();

  final _emailController = TextEditingController();

  final _passwordController = TextEditingController();

  bool _modoRegistro = false;

  bool _procesando = false;

  Future<void> _irAIngreso() async {
    if (!mounted) return;
    final nav = Navigator.of(context);
    if (await AuthService.faltaVerificarCorreo()) {
      nav.pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const VerificarCorreoScreen()),
        (route) => false,
      );
      return;
    }
    irAlInicioConCuenta(nav);
  }

  void _mostrarError(Object error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text(AuthService.mensajeError(error)),
          backgroundColor: Colors.redAccent),
    );
  }

  Future<void> _enviarFormulario() async {
    if (_procesando) return;

    if (_modoRegistro && !(_formKey.currentState?.validate() ?? false)) return;

    if (!_modoRegistro &&
        (_emailController.text.trim().isEmpty ||
            _passwordController.text.isEmpty)) {
      _mostrarError(Exception(context.l10n.completaEmailYContrasena));

      return;
    }

    setState(() => _procesando = true);

    try {
      if (_modoRegistro) {
        final credential = await AuthService.registerWithEmail(
          _emailController.text,
          _passwordController.text,
        );

        final uid = credential.user?.uid;

        if (uid != null) {
          await UsuarioService.guardarPerfil(
            uid: uid,
            nombre: _nombreController.text.trim(),
            rol: _rolController.text.trim(),
            email: credential.user?.email,
          );

          await FrasesService.copiarFrasesBaseParaUsuario(uid);

          // Sin el correo verificado no se ven los cronogramas donde te
          // agregaron: se manda el aviso de verificación desde el registro.
          unawaited(AuthService.enviarVerificacionDeCorreo());
        }
      } else {
        await AuthService.signInWithEmail(
            _emailController.text, _passwordController.text);
      }

      await _irAIngreso();
    } catch (e) {
      if (mounted) _mostrarError(e);
    } finally {
      if (mounted) setState(() => _procesando = false);
    }
  }

  Future<void> _continuarConGoogle() async {
    if (_procesando) return;

    setState(() => _procesando = true);

    try {
      await entrarConGoogle(context);

      await _irAIngreso();
    } catch (e) {
      if (mounted) _mostrarError(e);
    } finally {
      if (mounted) setState(() => _procesando = false);
    }
  }

  Future<void> _olvideMiContrasena() async {
    final controller = TextEditingController(text: _emailController.text);

    final email = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(context.l10n.recuperarContrasena),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(
              labelText: context.l10n.tuEmail,
              border: const OutlineInputBorder()),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(context.l10n.cancelar)),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: Text(context.l10n.enviarEmail),
          ),
        ],
      ),
    );

    if (email == null || email.isEmpty) return;

    try {
      await AuthService.sendPasswordResetEmail(email);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.teEnviamosUnEmailPara)),
      );
    } catch (e) {
      _mostrarError(e);
    }
  }

  @override
  void dispose() {
    _nombreController.dispose();

    _rolController.dispose();

    _emailController.dispose();

    _passwordController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppBarAtras(title: Text('Sound Check Pro')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: rellenoFormulario(context),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const LogoApp(tamano: 72),
                const SizedBox(height: 16),
                Text(
                  _modoRegistro
                      ? context.l10n.crearCuenta
                      : context.l10n.iniciarSesion,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                if (AuthService.salaPendiente != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0x3322D3EE),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFF22D3EE)),
                    ),
                    child: Text(
                      context.l10n
                          .entrarSalaNecesitaCuenta(AuthService.salaPendiente!),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 15),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                FilledButton.icon(
                  onPressed: _procesando ? null : _continuarConGoogle,
                  icon: const Icon(Icons.g_mobiledata, size: 28),
                  label: Text(context.l10n.continuarConGoogle),
                  style:
                      FilledButton.styleFrom(padding: const EdgeInsets.all(16)),
                ),
                const SizedBox(height: 16),
                Row(children: [
                  const Expanded(child: Divider()),
                  Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text(context.l10n.oConTuCorreo)),
                  const Expanded(child: Divider())
                ]),
                const SizedBox(height: 16),
                if (_modoRegistro) ...[
                  TextFormField(
                    controller: _nombreController,
                    decoration: InputDecoration(
                        labelText: context.l10n.tuNombre,
                        border: const OutlineInputBorder()),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? context.l10n.requerido
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _rolController,
                    decoration: InputDecoration(
                      labelText: context.l10n.tuRolEjSonidistaGuitarrista2,
                      border: const OutlineInputBorder(),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? context.l10n.requerido
                        : null,
                  ),
                  const SizedBox(height: 12),
                ],
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                      labelText: context.l10n.email,
                      border: const OutlineInputBorder()),
                  validator: (v) => (v == null || !v.contains('@'))
                      ? context.l10n.emailInvalido
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _passwordController,
                  obscureText: true,
                  decoration: InputDecoration(
                      labelText: context.l10n.contrasena,
                      border: const OutlineInputBorder()),
                  validator: (v) => (v == null || v.length < 6)
                      ? context.l10n.minimo6Caracteres
                      : null,
                ),
                if (!_modoRegistro)
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton(
                      onPressed: _procesando ? null : _olvideMiContrasena,
                      child: Text(context.l10n.olvidasteTuContrasena),
                    ),
                  ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: _procesando ? null : _enviarFormulario,
                  style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.all(16)),
                  child: _procesando
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : Text(_modoRegistro
                          ? context.l10n.registrarme
                          : context.l10n.iniciarSesion2),
                ),
                TextButton(
                  onPressed: _procesando
                      ? null
                      : () => setState(() => _modoRegistro = !_modoRegistro),
                  child: Text(_modoRegistro
                      ? context.l10n.yaTenesCuentaIniciarSesion
                      : context.l10n.noTenesCuentaRegistrarme),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
