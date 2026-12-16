// Cronograma: integrantes, ajustes y edición de fechas. Parte de main.dart (ver su lista de `part`).
part of '../main.dart';

class _IntegrantesTab extends StatelessWidget {
  final GrupoCronograma grupo;
  final List<IntegranteGrupo> integrantes;
  final Future<void> Function() alCambiar;
  const _IntegrantesTab(
      {required this.grupo,
      required this.integrantes,
      required this.alCambiar});

  Future<void> _editar(BuildContext context, IntegranteGrupo? i) async {
    final l = context.l10n;
    final nombre = TextEditingController(text: i?.nombre ?? '');
    final correo = TextEditingController(text: i?.correo ?? '');
    String? error;
    // Corrección propuesta para un correo con el dominio mal escrito. La
    // primera vez se avisa; si la persona vuelve a tocar Guardar, se respeta.
    String? sugerencia;
    var avisado = false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setD) => AlertDialog(
          scrollable: true,
          title: Text(
              i == null ? l.cronoAgregarIntegrante : l.cronoEditarIntegrante),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
              controller: nombre,
              autofocus: true,
              maxLength: 80,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: l.cronoNombre),
            ),
            TextField(
              controller: correo,
              keyboardType: TextInputType.emailAddress,
              onChanged: (_) => setD(() {
                error = null;
                sugerencia = null;
                avisado = false;
              }),
              decoration:
                  InputDecoration(labelText: l.cronoCorreo, errorText: error),
            ),
            if (sugerencia != null)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  icon: const Icon(Icons.auto_fix_high, size: 18),
                  label: Text(l.cronoCorregir),
                  onPressed: () => setD(() {
                    correo.text = sugerencia!;
                    sugerencia = null;
                    error = null;
                    avisado = false;
                  }),
                ),
              ),
          ]),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: Text(l.cancelar)),
            FilledButton(
              onPressed: () {
                final texto = correo.text.trim();
                final norm = texto.isEmpty ? null : normalizarCorreo(texto);
                if (nombre.text.trim().isEmpty) return;
                if (texto.isNotEmpty && norm == null) {
                  setD(() => error = l.cronoCorreoInvalido);
                  return;
                }
                if (norm != null &&
                    integrantes.any((x) => x.id != i?.id && x.correo == norm)) {
                  setD(() => error = l.cronoCorreoRepetido);
                  return;
                }
                final propuesta = texto.isEmpty ? null : sugerirCorreo(texto);
                if (propuesta != null && !avisado) {
                  setD(() {
                    avisado = true;
                    sugerencia = propuesta;
                    error = l.cronoCorreoSugerencia(propuesta);
                  });
                  return;
                }
                Navigator.pop(c, true);
              },
              child: Text(l.guardar),
            ),
          ],
        ),
      ),
    );
    final n = nombre.text;
    final co = correo.text;
    _soltarDespues([nombre, correo]);
    if (ok != true) return;
    try {
      await GruposService.guardarIntegrante(grupo.id,
          id: i?.id,
          nombre: n,
          correo: co,
          correoAnterior: i?.correo,
          nombreGrupo: grupo.nombre,
          orden: i?.orden);
      await alCambiar();
    } catch (e) {
      if (context.mounted) _falloCrono(context, e);
    }
  }

  Future<void> _quitar(BuildContext context, IntegranteGrupo i) async {
    final l = context.l10n;
    if (!await _confirmarCrono(context, l.cronoConfirmarQuitar(i.nombre),
        boton: l.quitar)) {
      return;
    }
    try {
      await GruposService.eliminarIntegrante(grupo.id, i);
      await alCambiar();
    } catch (e) {
      if (context.mounted) _falloCrono(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _editar(context, null),
          icon: const Icon(Icons.person_add),
          label: Text(l.cronoAgregarIntegrante)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
        children: [
          OutlinedButton.icon(
              icon: const Icon(Icons.link),
              label: Text(l.invInvitar),
              onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => InvitarScreen(grupo: grupo)))),
          const SizedBox(height: 12),
          _SolicitudesDelGrupo(
              grupo: grupo, integrantes: integrantes, alCambiar: alCambiar),
          Text(l.cronoIntegrantesAyuda,
              style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 8),
          for (final i in integrantes)
            Card(
              child: ListTile(
                leading: const Icon(Icons.person),
                title: Text(i.nombre),
                subtitle: Text(i.correo.isEmpty ? l.cronoSinCorreo : i.correo),
                onTap: () => _editar(context, i),
                trailing: IconButton(
                    tooltip: l.quitar,
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _quitar(context, i)),
              ),
            ),
        ],
      ),
    );
  }
}

class _AjustesTab extends StatelessWidget {
  final GrupoCronograma grupo;
  final List<IntegranteGrupo> integrantes;
  final bool esDueno;
  final Future<void> Function() alCambiar;
  final VoidCallback alEliminar;
  const _AjustesTab({
    required this.grupo,
    required this.integrantes,
    required this.esDueno,
    required this.alCambiar,
    required this.alEliminar,
  });

  Future<void> _guardar(BuildContext context, Map<String, dynamic> c) async {
    try {
      await GruposService.actualizar(grupo.id, c);
      await alCambiar();
    } catch (e) {
      if (context.mounted) _falloCrono(context, e);
    }
  }

  Future<void> _nombre(BuildContext context) async {
    final t = await _pedirTextoCrono(context, context.l10n.cronoNombreGrupo,
        inicial: grupo.nombre);
    if (t == null || t.trim().isEmpty || !context.mounted) return;
    await _guardar(context, {'nombre': t.trim()});
  }

  Future<void> _aviso(BuildContext context) async {
    final t = await _pedirTextoCrono(context, context.l10n.cronoAviso,
        inicial: grupo.aviso,
        varias: true,
        ayuda: context.l10n.cronoAvisoAyuda);
    if (t == null || !context.mounted) return;
    await _guardar(context, {'aviso': t.trim()});
  }

  Future<void> _tipos(BuildContext context) async {
    final l = context.l10n;
    final tipos = [...grupo.tipos];
    final nuevo = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setD) => AlertDialog(
          title: Text(l.cronoTiposReunion),
          content: SizedBox(
            width: 360,
            child: SingleChildScrollView(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(l.cronoTiposAyuda, style: Theme.of(c).textTheme.bodySmall),
              const SizedBox(height: 8),
              for (final t in tipos)
                ListTile(
                  dense: true,
                  title: Text(t.nombre),
                  trailing: IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => setD(() => tipos.remove(t))),
                ),
              Row(children: [
                Expanded(
                    child: TextField(
                        controller: nuevo,
                        decoration: InputDecoration(labelText: l.cronoNombre))),
                IconButton(
                    icon: const Icon(Icons.add),
                    onPressed: () {
                      final n = nuevo.text.trim();
                      if (n.isEmpty || tipos.length >= 20) return;
                      setD(() {
                        tipos.add(TipoReunionGrupo(id: _idCorto(), nombre: n));
                        nuevo.clear();
                      });
                    }),
              ]),
            ])),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: Text(l.cancelar)),
            FilledButton(
                onPressed: () => Navigator.pop(c, true),
                child: Text(l.guardar)),
          ],
        ),
      ),
    );
    _soltarDespues([nuevo]);
    if (ok != true || !context.mounted) return;
    await _guardar(context, {
      'tiposReunion': [for (final t in tipos) t.aMapa()]
    });
  }

  Future<void> _editores(BuildContext context) async {
    final l = context.l10n;
    final elegidos = {...grupo.editores};
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setD) => AlertDialog(
          title: Text(l.cronoEditores),
          content: SizedBox(
            width: 360,
            child: ListView(shrinkWrap: true, children: [
              Text(l.cronoEditoresAyuda,
                  style: Theme.of(c).textTheme.bodySmall),
              for (final i in integrantes.where((x) => x.correo.isNotEmpty))
                CheckboxListTile(
                  dense: true,
                  title: Text(i.nombre),
                  subtitle: Text(i.correo),
                  value: elegidos.contains(i.correo),
                  onChanged: (v) => setD(() {
                    if (v == true) {
                      elegidos.add(i.correo);
                    } else {
                      elegidos.remove(i.correo);
                    }
                  }),
                ),
            ]),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: Text(l.cancelar)),
            FilledButton(
                onPressed: () => Navigator.pop(c, true),
                child: Text(l.guardar)),
          ],
        ),
      ),
    );
    if (ok != true || !context.mounted) return;
    await _guardar(context, {'editores': elegidos.toList()});
  }

  Future<void> _eliminar(BuildContext context) async {
    final l = context.l10n;
    if (!await _confirmarCrono(context, l.cronoConfirmarEliminarGrupo)) return;
    try {
      await GruposService.eliminarGrupo(grupo.id);
      alEliminar();
    } catch (e) {
      if (context.mounted) _falloCrono(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return ListView(
      padding: rellenoFormulario(context),
      children: [
        ListTile(
          leading: const Icon(Icons.edit),
          title: Text(l.cronoNombreGrupo),
          subtitle: Text(grupo.nombre),
          onTap: () => _nombre(context),
        ),
        ListTile(
          leading: const Icon(Icons.view_column),
          title: Text(l.cronoColumnas),
          subtitle: Text(grupo.columnas.map((c) => c.nombre).join(', ')),
          onTap: () async {
            final cambio = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                    builder: (_) => ColumnasEditorScreen(grupo: grupo)));
            if (cambio == true) await alCambiar();
          },
        ),
        ListTile(
          leading: const Icon(Icons.event),
          title: Text(l.cronoTiposReunion),
          subtitle: Text(grupo.tipos.isEmpty
              ? l.cronoSinTipos
              : grupo.tipos.map((t) => t.nombre).join(', ')),
          onTap: () => _tipos(context),
        ),
        ListTile(
          leading: const Icon(Icons.campaign),
          title: Text(l.cronoAviso),
          subtitle: Text(grupo.aviso.trim().isEmpty ? '—' : grupo.aviso.trim(),
              maxLines: 2, overflow: TextOverflow.ellipsis),
          onTap: () => _aviso(context),
        ),
        if (esDueno)
          SwitchListTile(
            secondary: const Icon(Icons.meeting_room),
            title: Text(l.cronoSalasAutomaticas),
            subtitle: Text(l.cronoSalasAutomaticasAyuda),
            value: grupo.salasAutomaticas,
            onChanged: (v) => _guardar(context, {'salasAutomaticas': v}),
          ),
        if (esDueno)
          ListTile(
            leading: const Icon(Icons.admin_panel_settings),
            title: Text(l.cronoEditores),
            subtitle: Text(grupo.editores.isEmpty
                ? l.cronoSoloLider
                : '${grupo.editores.length}'),
            onTap: () => _editores(context),
          ),
        ListTile(
          leading: const Icon(Icons.auto_delete_outlined),
          title: Text(l.cronoVencimientoNota(kMesesDeVidaDeUnaFecha)),
        ),
        if (esDueno) ...[
          const Divider(),
          ListTile(
            leading: Icon(Icons.delete_forever,
                color: Theme.of(context).colorScheme.error),
            title: Text(l.cronoEliminarGrupo,
                style: TextStyle(color: Theme.of(context).colorScheme.error)),
            onTap: () => _eliminar(context),
          ),
        ],
      ],
    );
  }
}

/// El editor de las columnas de un grupo: agregar, renombrar, cambiar el tipo,
/// elegir quién las ve, ordenar y borrar.
class ColumnasEditorScreen extends StatefulWidget {
  final GrupoCronograma grupo;
  const ColumnasEditorScreen({super.key, required this.grupo});

  @override
  State<ColumnasEditorScreen> createState() => _ColumnasEditorScreenState();
}

class _ColumnasEditorScreenState extends State<ColumnasEditorScreen> {
  late final List<ColumnaCronograma> _cols = [...widget.grupo.columnas];
  bool _guardando = false;

  Future<void> _editar(int? indice) async {
    final l = context.l10n;
    final existente = indice == null ? null : _cols[indice];
    final nombre = TextEditingController(text: existente?.nombre ?? '');
    final opciones =
        TextEditingController(text: existente?.opciones.join(', ') ?? '');
    var tipo = existente?.tipo ?? TipoColumna.texto;
    var visible = existente?.visible ?? true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setD) => AlertDialog(
          title: Text(
              existente == null ? l.cronoAgregarColumna : l.cronoEditarColumna),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(
                controller: nombre,
                autofocus: true,
                maxLength: 40,
                decoration: InputDecoration(labelText: l.cronoNombre),
              ),
              DropdownButtonFormField<TipoColumna>(
                initialValue: tipo,
                decoration: InputDecoration(labelText: l.cronoTipoColumna),
                items: [
                  for (final t in TipoColumna.values)
                    DropdownMenuItem(
                        value: t, child: Text(_nombreTipoColumna(l, t))),
                ],
                onChanged: (v) => setD(() => tipo = v ?? tipo),
              ),
              if (tipo == TipoColumna.lista)
                TextField(
                  controller: opciones,
                  decoration: InputDecoration(labelText: l.cronoOpciones),
                ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l.cronoVisibleTodos),
                value: visible,
                onChanged: (v) => setD(() => visible = v),
              ),
            ]),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: Text(l.cancelar)),
            FilledButton(
                onPressed: () {
                  if (nombre.text.trim().isEmpty) return;
                  Navigator.pop(c, true);
                },
                child: Text(l.guardar)),
          ],
        ),
      ),
    );
    final n = nombre.text.trim();
    final ops = [
      for (final o in opciones.text.split(','))
        if (o.trim().isNotEmpty) o.trim()
    ];
    _soltarDespues([nombre, opciones]);
    if (ok != true) return;
    setState(() {
      final nueva = existente == null
          ? ColumnaCronograma.nueva(n, tipo, visible: visible, opciones: ops)
          : existente.copiar(
              nombre: n, tipo: tipo, visible: visible, opciones: ops);
      if (indice == null) {
        _cols.add(nueva);
      } else {
        _cols[indice] = nueva;
      }
    });
  }

  Future<void> _guardar() async {
    final l = context.l10n;
    if (columnaDePersona(_cols) == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l.cronoColumnaPersonaFalta)));
      return;
    }
    setState(() => _guardando = true);
    try {
      await GruposService.actualizar(widget.grupo.id, {
        'columnas': [for (final c in _cols) c.aMapa()]
      });
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) _falloCrono(context, e);
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBarAtras(
        title: Text(l.cronoColumnas),
        actions: [
          TextButton(
              onPressed: _guardando ? null : _guardar, child: Text(l.guardar)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
          onPressed: _cols.length >= 30 ? null : () => _editar(null),
          icon: const Icon(Icons.add),
          label: Text(l.cronoAgregarColumna)),
      body: ReorderableListView.builder(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 96),
        itemCount: _cols.length,
        onReorder: (a, b) => setState(() {
          if (b > a) b -= 1;
          _cols.insert(b, _cols.removeAt(a));
        }),
        itemBuilder: (context, i) {
          final c = _cols[i];
          return Card(
            key: ValueKey(c.id),
            child: ListTile(
              title: Text(c.nombre),
              subtitle: Text(
                  '${_nombreTipoColumna(l, c.tipo)}${c.visible ? '' : ' · ${l.cronoSoloLider}'}'),
              onTap: () => _editar(i),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(
                    tooltip: l.eliminar,
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => setState(() => _cols.removeAt(i))),
                ReorderableDragStartListener(
                    index: i, child: const Icon(Icons.drag_handle)),
              ]),
            ),
          );
        },
      ),
    );
  }
}

/// Armar o editar una fecha: día, tipo, nota y una fila por persona, con los
/// campos que pidan las columnas del grupo.
class ReunionEditorScreen extends StatefulWidget {
  final GrupoCronograma grupo;
  final List<IntegranteGrupo> integrantes;
  final ReunionCronograma? reunion;
  final DateTime fechaInicial;

  /// Si el mes ya es "solo para quienes figuran", una fecha nueva también.
  final bool soloDelMesInicial;
  const ReunionEditorScreen({
    super.key,
    required this.grupo,
    required this.integrantes,
    required this.reunion,
    required this.fechaInicial,
    this.soloDelMesInicial = false,
  });

  @override
  State<ReunionEditorScreen> createState() => _ReunionEditorScreenState();
}

class _ReunionEditorScreenState extends State<ReunionEditorScreen> {
  late DateTime _fecha = widget.fechaInicial;
  late String _tipoId = widget.reunion?.tipoId ?? '';
  late bool _soloParticipantes = widget.reunion?.soloParticipantes ?? false;
  late final bool _soloDelMes =
      widget.reunion?.soloDelMes ?? widget.soloDelMesInicial;
  late final TextEditingController _nota =
      TextEditingController(text: widget.reunion?.nota ?? '');
  final List<FilaCronograma> _filas = [];
  final Map<String, TextEditingController> _ctrl = {};
  bool _guardando = false;
  bool _repetir = false;
  int _semanasMas = 3;
  bool _tipoManual = false;
  bool _tipoInicializado = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_tipoInicializado) return;
    _tipoInicializado = true;
    if (widget.reunion == null && _tipoId.isEmpty) {
      _tipoId = _tipoDelDia(_fecha);
    }
  }

  /// El tipo de reunión que lleva el nombre del día de la semana de [d] ('' si
  /// el grupo no tiene uno).
  String _tipoDelDia(DateTime d) {
    final dia = MaterialLocalizations.of(context)
        .formatFullDate(d)
        .split(RegExp(r'[ ,]'))
        .first;
    return tipoParaDia(dia, widget.grupo.tipos);
  }

  @override
  void initState() {
    super.initState();
    final r = widget.reunion;
    if (r != null) {
      for (final f in r.filas) {
        _filas.add(FilaCronograma(id: f.id, valores: {...f.valores}));
      }
      _cargarPrivados(r);
    }
  }

  Future<void> _cargarPrivados(ReunionCronograma r) async {
    final privados = await GruposService.cargarPrivados(widget.grupo.id, r.id);
    if (!mounted || privados.isEmpty) return;
    setState(() {
      for (final f in _filas) {
        final p = privados[f.id];
        if (p == null) continue;
        f.valores.addAll(p);
        // Los campos de texto ya pueden estar creados (vacíos) antes de que
        // lleguen los datos privados: se les pone el valor para que se vea y
        // para que guardar no lo borre.
        for (final e in p.entries) {
          final c = _ctrl['${f.id}|${e.key}'];
          if (c != null && (e.value is String || e.value is num)) {
            c.text = '${e.value}';
          }
        }
      }
    });
  }

  @override
  void dispose() {
    _nota.dispose();
    for (final c in _ctrl.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _controlador(String filaId, String colId, String ini) =>
      _ctrl.putIfAbsent(
          '$filaId|$colId', () => TextEditingController(text: ini));

  Future<void> _copiarDeOtra() async {
    final origen = await showDialog<ReunionCronograma>(
      context: context,
      builder: (_) => _ElegirReunionDialog(
          grupoId: widget.grupo.id,
          mesInicial: DateTime(_fecha.year, _fecha.month - 1, 1)),
    );
    if (origen == null || !mounted) return;
    final privados =
        await GruposService.cargarPrivados(widget.grupo.id, origen.id);
    if (!mounted) return;
    setState(() {
      // Los campos de texto se vuelven a crear con los valores copiados.
      final viejos = _ctrl.values.toList();
      _ctrl.clear();
      _soltarDespues(viejos);
      _filas
        ..clear()
        ..addAll(copiarFilas([
          for (final f in origen.filas)
            FilaCronograma(
                id: f.id, valores: {...f.valores, ...?privados[f.id]})
        ]));
      _tipoId = origen.tipoId;
      _tipoManual = true;
      _nota.text = origen.nota;
    });
  }

  Future<void> _elegirFecha() async {
    final f = await showDatePicker(
      context: context,
      initialDate: _fecha,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (f == null) return;
    setState(() {
      _fecha = f;
      if (widget.reunion == null && !_tipoManual) _tipoId = _tipoDelDia(f);
    });
  }

  /// Si lo que ven los integrantes quedó distinto.
  bool _huboCambios(ReunionCronograma antes) {
    final visibles = {
      for (final c in widget.grupo.columnas)
        if (c.visible) c.id
    };
    String firma(List<FilaCronograma> filas) => jsonEncode([
          for (final f in filas)
            {
              for (final k
                  in (f.valores.keys.where(visibles.contains).toList()..sort()))
                if (f.valores[k] != null &&
                    f.valores[k] != '' &&
                    f.valores[k] != false)
                  k: f.valores[k]
            }
        ]);
    return antes.fecha != fechaIso(_fecha) ||
        antes.tipoId != _tipoId ||
        antes.nota != _nota.text.trim() ||
        firma(antes.filas) != firma(_filas);
  }

  /// Quiénes figuran, según la columna de personas.
  List<String> _personasDe(List<FilaCronograma> filas) {
    final col = columnaDePersona(widget.grupo.columnas);
    if (col == null) return const [];
    return [
      for (final f in filas)
        if (f.valores[col] is String && (f.valores[col] as String).isNotEmpty)
          f.valores[col] as String
    ];
  }

  Future<void> _guardar() async {
    final l = context.l10n;
    final mensajero = ScaffoldMessenger.of(context);
    final antes = widget.reunion;
    var cambio = antes?.cambio;
    var avisar = false;
    // Al cambiar una fecha que todavía no pasó se ofrece avisar a quienes
    // figuran en ella.
    if (antes != null &&
        fechaIso(_fecha).compareTo(fechaIso(DateTime.now())) >= 0 &&
        _huboCambios(antes) &&
        _personasDe(_filas).isNotEmpty) {
      final elegido = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(l.cronoAvisarCambioTitulo),
          content: Text(l.cronoAvisarCambioTexto),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: Text(l.cronoNoAvisar)),
            FilledButton(
                onPressed: () => Navigator.pop(c, true),
                child: Text(l.cronoAvisar)),
          ],
        ),
      );
      // Cerrar el cuadro sin elegir deja todo sin guardar.
      if (elegido == null || !mounted) return;
      avisar = elegido;
      if (avisar) {
        final previas = _personasDe(antes.filas).toSet();
        cambio = CambioFecha(
            id: DateTime.now().millisecondsSinceEpoch,
            porUid: AuthService.currentUser?.uid ?? '',
            sumados: [
              for (final p in _personasDe(_filas).toSet())
                if (!previas.contains(p)) p
            ]);
      }
    }
    setState(() => _guardando = true);
    try {
      final fechas = widget.reunion == null && _repetir
          ? fechasSemanales(_fecha, _semanasMas)
          : [_fecha];
      for (var i = 0; i < fechas.length; i++) {
        await GruposService.guardarReunion(
          widget.grupo.id,
          id: i == 0 ? widget.reunion?.id : null,
          fecha: fechaIso(fechas[i]),
          tipoId: _tipoId,
          nota: _nota.text,
          filas: i == 0 ? _filas : copiarFilas(_filas),
          columnas: widget.grupo.columnas,
          soloParticipantes: _soloParticipantes,
          soloDelMes: _soloDelMes,
          cambio: i == 0 ? cambio : null,
        );
      }
      if (avisar) {
        // Sin esperar: la pantalla se cierra y el resultado aparece abajo.
        avisarDesdeLaApp(
                l: l,
                grupoId: widget.grupo.id,
                tipo: 'cambio',
                reunionId: antes!.id,
                integrantes: widget.integrantes)
            .then((t) => mensajero.showSnackBar(SnackBar(content: Text(t))));
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) _falloCrono(context, e);
      if (mounted) setState(() => _guardando = false);
    }
  }

  Future<void> _eliminar() async {
    final l = context.l10n;
    if (!await _confirmarCrono(context, l.cronoConfirmarEliminarFecha)) return;
    try {
      await GruposService.eliminarReunion(widget.grupo.id, widget.reunion!.id);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) _falloCrono(context, e);
    }
  }

  /// Instrumentos agregados en esta pantalla (todavía pueden no estar en el
  /// grupo si falló el guardado).
  final List<String> _instrumentosNuevos = [];

  List<String> _instrumentosDe(ColumnaCronograma c) {
    final base = instrumentosParaCanal(c, widget.grupo.columnas);
    return [
      ...base,
      for (final n in _instrumentosNuevos)
        if (!base.any((o) => o.toLowerCase() == n.toLowerCase())) n
    ];
  }

  /// Suma un instrumento escrito por la persona a la lista del grupo, para que
  /// quede disponible la próxima vez y para los demás editores.
  Future<void> _agregarInstrumento(
      ColumnaCronograma canal, String nombre) async {
    final actuales = _instrumentosDe(canal);
    if (actuales.any((o) => o.toLowerCase() == nombre.toLowerCase())) return;
    setState(() => _instrumentosNuevos.add(nombre));
    try {
      final nuevas = [
        for (final c in widget.grupo.columnas)
          (c.id == canal.id ? c.copiar(opciones: _instrumentosDe(canal)) : c)
              .aMapa()
      ];
      await GruposService.actualizar(widget.grupo.id, {'columnas': nuevas});
    } catch (e) {
      if (mounted) _falloCrono(context, e);
    }
  }

  Widget _campo(FilaCronograma f, ColumnaCronograma c) {
    final v = f.valores[c.id];
    switch (c.tipo) {
      case TipoColumna.persona:
        final ids = widget.integrantes.map((i) => i.id).toSet();
        return DropdownButtonFormField<String>(
          initialValue: ids.contains(v) ? v as String : null,
          isExpanded: true,
          decoration: InputDecoration(labelText: c.nombre),
          items: [
            for (final i in widget.integrantes)
              DropdownMenuItem(value: i.id, child: Text(i.nombre)),
          ],
          onChanged: (x) => setState(() => f.valores[c.id] = x ?? ''),
        );
      case TipoColumna.canal:
        return _CanalesEditor(
          key: ValueKey('canales${f.id}${c.id}'),
          titulo: c.nombre,
          inicial: v is List
              ? [for (final x in v) _mapaDe(x)]
              : const <Map<String, dynamic>>[],
          instrumentos: _instrumentosDe(c),
          onChanged: (lista) => setState(() => f.valores[c.id] = lista),
          onInstrumentoNuevo: (nombre) => _agregarInstrumento(c, nombre),
        );
      case TipoColumna.siNo:
        return SwitchListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          title: Text(c.nombre),
          value: v == true,
          onChanged: (x) => setState(() => f.valores[c.id] = x),
        );
      case TipoColumna.numero:
        return TextField(
          controller: _controlador(f.id, c.id, v == null ? '' : '$v'),
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: c.nombre),
          onChanged: (t) => f.valores[c.id] = num.tryParse(t.trim()),
        );
      case TipoColumna.hora:
        return ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          title: Text(c.nombre),
          subtitle:
              Text((v as String?)?.isNotEmpty == true ? v as String : '—'),
          trailing: const Icon(Icons.schedule),
          onTap: () async {
            final h = await showTimePicker(
                context: context, initialTime: TimeOfDay.now());
            if (h == null) return;
            setState(() => f.valores[c.id] =
                '${h.hour.toString().padLeft(2, '0')}:${h.minute.toString().padLeft(2, '0')}');
          },
        );
      case TipoColumna.lista:
        final opciones = c.opciones;
        return DropdownButtonFormField<String>(
          initialValue: opciones.contains(v) ? v as String : null,
          isExpanded: true,
          decoration: InputDecoration(labelText: c.nombre),
          items: [
            for (final o in opciones)
              DropdownMenuItem(value: o, child: Text(o)),
          ],
          onChanged: (x) => setState(() => f.valores[c.id] = x ?? ''),
        );
      case TipoColumna.texto:
        return TextField(
          controller: _controlador(f.id, c.id, (v as String?) ?? ''),
          maxLength: 200,
          decoration: InputDecoration(labelText: c.nombre),
          onChanged: (t) => f.valores[c.id] = t,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final ml = MaterialLocalizations.of(context);
    final g = widget.grupo;
    final nombres = {for (final i in widget.integrantes) i.id: i.nombre};
    final avisos = avisosDeFilas(g.columnas, _filas, nombres);
    return Scaffold(
      appBar: AppBarAtras(
        title: Text(
            widget.reunion == null ? l.cronoAgregarFecha : l.cronoEditarFecha),
        actions: [
          if (widget.reunion != null)
            IconButton(
                tooltip: l.eliminar,
                icon: const Icon(Icons.delete_outline),
                onPressed: _eliminar),
          TextButton(
              onPressed: _guardando ? null : _guardar, child: Text(l.guardar)),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: rellenoFormulario(context),
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.calendar_today),
              title: Text(l.cronoFecha),
              subtitle: Text(ml.formatFullDate(_fecha)),
              onTap: _elegirFecha,
            ),
            if (g.tipos.isNotEmpty)
              DropdownButtonFormField<String>(
                key: ValueKey('tipo$_tipoId'),
                initialValue:
                    g.tipos.any((t) => t.id == _tipoId) ? _tipoId : null,
                decoration: InputDecoration(labelText: l.cronoTipoReunion),
                items: [
                  for (final t in g.tipos)
                    DropdownMenuItem(value: t.id, child: Text(t.nombre)),
                ],
                onChanged: (x) => setState(() {
                  _tipoId = x ?? '';
                  _tipoManual = true;
                }),
              ),
            TextField(
              controller: _nota,
              maxLength: 300,
              decoration: InputDecoration(labelText: l.cronoNota),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: const Icon(Icons.lock_outline),
              title: Text(l.cronoSoloParticipantes),
              subtitle: Text(l.cronoSoloParticipantesAyuda),
              value: _soloParticipantes,
              onChanged: (x) => setState(() => _soloParticipantes = x),
            ),
            if (avisos.isNotEmpty)
              Card(
                color: Theme.of(context).colorScheme.errorContainer,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final a in avisos)
                        Row(children: [
                          const Icon(Icons.warning_amber, size: 18),
                          const SizedBox(width: 6),
                          Expanded(child: Text(_textoAviso(l, a))),
                        ]),
                    ],
                  ),
                ),
              ),
            if (widget.reunion == null) ...[
              OutlinedButton.icon(
                icon: const Icon(Icons.copy_all),
                label: Text(l.cronoCopiarDeOtra),
                onPressed: _copiarDeOtra,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l.cronoRepetirSemanal),
                value: _repetir,
                onChanged: (x) => setState(() => _repetir = x),
              ),
              if (_repetir)
                Row(children: [
                  Expanded(child: Text(l.cronoRepetirSemanasMas)),
                  DropdownButton<int>(
                    value: _semanasMas,
                    items: [
                      for (var n = 1; n <= 12; n++)
                        DropdownMenuItem(value: n, child: Text('$n')),
                    ],
                    onChanged: (x) => setState(() => _semanasMas = x ?? 3),
                  ),
                ]),
              if (_repetir)
                Text(l.cronoRepetirResumen(_semanasMas + 1),
                    style: Theme.of(context).textTheme.bodySmall),
            ],
            const SizedBox(height: 8),
            for (final f in _filas)
              Card(
                key: ValueKey(f.id),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 4, 12),
                  child: Column(children: [
                    Align(
                      alignment: Alignment.centerRight,
                      child: IconButton(
                          tooltip: l.quitar,
                          icon: const Icon(Icons.close),
                          onPressed: () => setState(() => _filas.remove(f))),
                    ),
                    for (final c in g.columnas)
                      Padding(
                        padding: const EdgeInsets.only(right: 8, bottom: 4),
                        child: _campo(f, c),
                      ),
                  ]),
                ),
              ),
            OutlinedButton.icon(
              icon: const Icon(Icons.person_add_alt),
              label: Text(l.cronoAgregarFila),
              onPressed: _filas.length >= 80
                  ? null
                  : () => setState(() => _filas.add(FilaCronograma())),
            ),
          ],
        ),
      ),
    );
  }
}

/// Lista las fechas de un mes (con flechas para cambiar de mes) y devuelve la
/// elegida, para copiar sus filas a una fecha nueva.
class _ElegirReunionDialog extends StatefulWidget {
  final String grupoId;
  final DateTime mesInicial;
  const _ElegirReunionDialog({required this.grupoId, required this.mesInicial});

  @override
  State<_ElegirReunionDialog> createState() => _ElegirReunionDialogState();
}

class _ElegirReunionDialogState extends State<_ElegirReunionDialog> {
  late DateTime _mes =
      DateTime(widget.mesInicial.year, widget.mesInicial.month, 1);
  late Future<List<ReunionCronograma>> _futuro = _cargar();

  Future<List<ReunionCronograma>> _cargar() =>
      GruposService.cargarReunionesDelMes(
          widget.grupoId, _mes.year, _mes.month);

  void _cambiar(int delta) {
    setState(() {
      _mes = DateTime(_mes.year, _mes.month + delta, 1);
      _futuro = _cargar();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final ml = MaterialLocalizations.of(context);
    return AlertDialog(
      title: Text(l.cronoCopiarTitulo),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            IconButton(
                icon: const Icon(Icons.chevron_left),
                onPressed: () => _cambiar(-1)),
            Expanded(
                child: Text(ml.formatMonthYear(_mes),
                    textAlign: TextAlign.center)),
            IconButton(
                icon: const Icon(Icons.chevron_right),
                onPressed: () => _cambiar(1)),
          ]),
          Flexible(
            child: FutureBuilder<List<ReunionCronograma>>(
              future: _futuro,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()));
                }
                final rs = snap.data ?? const <ReunionCronograma>[];
                if (rs.isEmpty) {
                  return Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(l.cronoCopiarVacio,
                          textAlign: TextAlign.center));
                }
                return ListView(shrinkWrap: true, children: [
                  for (final r in rs)
                    ListTile(
                      title: Text(fechaDesdeIso(r.fecha) == null
                          ? r.fecha
                          : ml.formatMediumDate(fechaDesdeIso(r.fecha)!)),
                      subtitle: Text(l.cronoCopiarPersonas(r.filas.length)),
                      onTap: () => Navigator.pop(context, r),
                    ),
                ]);
              },
            ),
          ),
        ]),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context), child: Text(l.cancelar)),
      ],
    );
  }
}

// --- Editor de canales: una fila por canal (número + instrumento) ---

/// Valor interno de la opción "Agregar instrumento" de la lista.
const String _kAgregarInstrumento = '\u0000agregar';

class _FilaCanalEdit {
  static int _contador = 0;
  final int id = _contador++;
  final TextEditingController numero;
  String instrumento;
  _FilaCanalEdit(int? n, this.instrumento)
      : numero = TextEditingController(text: n == null ? '' : '$n');
}

/// Los canales de una persona en una fecha: cada uno es un número y un
/// instrumento, y "+ Canal" suma otra fila.
class _CanalesEditor extends StatefulWidget {
  final String titulo;
  final List<Map<String, dynamic>> inicial;
  final List<String> instrumentos;
  final ValueChanged<List<Map<String, dynamic>>> onChanged;

  /// Se llama cuando la persona escribe un instrumento que no estaba en la
  /// lista, para que se guarde en el grupo y quede disponible para todos.
  final Future<void> Function(String) onInstrumentoNuevo;
  const _CanalesEditor({
    super.key,
    required this.titulo,
    required this.inicial,
    required this.instrumentos,
    required this.onChanged,
    required this.onInstrumentoNuevo,
  });

  @override
  State<_CanalesEditor> createState() => _CanalesEditorState();
}

class _CanalesEditorState extends State<_CanalesEditor> {
  late final List<_FilaCanalEdit> _filas = [
    for (final m in widget.inicial)
      _FilaCanalEdit(m['n'] is int ? m['n'] as int : null,
          (m['e'] as String? ?? '').trim()),
  ];

  @override
  void dispose() {
    for (final f in _filas) {
      f.numero.dispose();
    }
    super.dispose();
  }

  /// Pide el nombre de un instrumento nuevo; null si se cancela o queda vacío.
  Future<String?> _pedirInstrumento() async {
    final l = context.l10n;
    final ctrl = TextEditingController();
    final r = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        scrollable: true,
        title: Text(l.cronoAgregarInstrumento),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          maxLength: 40,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(labelText: l.cronoColInstrumento),
          onSubmitted: (t) => Navigator.pop(c, t),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c), child: Text(l.cancelar)),
          FilledButton(
              onPressed: () => Navigator.pop(c, ctrl.text),
              child: Text(l.guardar)),
        ],
      ),
    );
    _soltarDespues([ctrl]);
    final t = r?.trim() ?? '';
    return t.isEmpty ? null : t;
  }

  void _avisar() => widget.onChanged(normalizarCanales([
        for (final f in _filas)
          {'n': int.tryParse(f.numero.text.trim()), 'e': f.instrumento}
      ]));

  /// Las opciones del instrumento, más el valor que ya tenía la fila si no
  /// está en la lista (para no perderlo).
  List<String> _opcionesDe(_FilaCanalEdit f) {
    final base = widget.instrumentos;
    if (f.instrumento.isEmpty) return base;
    for (final o in base) {
      if (o.toLowerCase() == f.instrumento.toLowerCase()) {
        f.instrumento = o;
        return base;
      }
    }
    return [...base, f.instrumento];
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 6),
          child:
              Text(widget.titulo, style: Theme.of(context).textTheme.bodySmall),
        ),
        for (final f in _filas)
          Padding(
            key: ValueKey('canal${f.id}'),
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                SizedBox(
                  width: 76,
                  child: TextField(
                    controller: f.numero,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(3),
                    ],
                    decoration: InputDecoration(labelText: l.cronoCanalNumero),
                    onChanged: (_) => _avisar(),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    key: ValueKey('inst${f.id}-${f.instrumento}'),
                    initialValue: f.instrumento.isEmpty ? null : f.instrumento,
                    isExpanded: true,
                    decoration:
                        InputDecoration(labelText: l.cronoColInstrumento),
                    items: [
                      for (final o in _opcionesDe(f))
                        DropdownMenuItem(value: o, child: Text(o)),
                      DropdownMenuItem(
                        value: _kAgregarInstrumento,
                        child: Row(children: [
                          Icon(Icons.add, size: 18, color: context.acento),
                          const SizedBox(width: 6),
                          Flexible(
                              child: Text(l.cronoAgregarInstrumento,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(color: context.acento))),
                        ]),
                      ),
                    ],
                    onChanged: (x) async {
                      if (x == _kAgregarInstrumento) {
                        final nuevo = await _pedirInstrumento();
                        if (nuevo == null || !mounted) {
                          // Vuelve a mostrar lo que tenía la fila.
                          setState(() {});
                          return;
                        }
                        await widget.onInstrumentoNuevo(nuevo);
                        if (!mounted) return;
                        setState(() => f.instrumento = nuevo);
                      } else {
                        setState(() => f.instrumento = x ?? '');
                      }
                      _avisar();
                    },
                  ),
                ),
                IconButton(
                  tooltip: l.cronoQuitarCanal,
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    setState(() => _filas.remove(f));
                    f.numero.dispose();
                    _avisar();
                  },
                ),
              ],
            ),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: () =>
                setState(() => _filas.add(_FilaCanalEdit(null, ''))),
            icon: const Icon(Icons.add, size: 18),
            label: Text(l.cronoAgregarCanal),
          ),
        ),
      ],
    );
  }
}
