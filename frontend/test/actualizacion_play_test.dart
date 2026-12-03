// Ofrecer la actualización de Google Play al abrir la app.
import 'package:appsonido_frontend/main.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_update/in_app_update.dart';

AppUpdateInfo _info(UpdateAvailability disponible, {bool inmediata = true}) =>
    AppUpdateInfo(
      updateAvailability: disponible,
      immediateUpdateAllowed: inmediata,
      immediateAllowedPreconditions: null,
      flexibleUpdateAllowed: true,
      flexibleAllowedPreconditions: null,
      availableVersionCode: 10,
      installStatus: InstallStatus.unknown,
      packageName: 'com.soundcheckpro.app',
      clientVersionStalenessDays: null,
      updatePriority: 0,
    );

void main() {
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  Future<int> ofrecidas(Future<AppUpdateInfo> Function() consultar,
      {TargetPlatform plataforma = TargetPlatform.android}) async {
    debugDefaultTargetPlatformOverride = plataforma;
    var veces = 0;
    await ActualizacionPlay.revisar(
        consultar: consultar, actualizar: () async => veces++);
    return veces;
  }

  test('con una versión nueva la ofrece', () async {
    expect(
        await ofrecidas(() async => _info(UpdateAvailability.updateAvailable)),
        1);
  });

  test('retoma una actualización que quedó a medias', () async {
    expect(
        await ofrecidas(() async => _info(
            UpdateAvailability.developerTriggeredUpdateInProgress,
            inmediata: false)),
        1);
  });

  test('sin versión nueva, o si Play no la permite, no hace nada', () async {
    expect(
        await ofrecidas(
            () async => _info(UpdateAvailability.updateNotAvailable)),
        0);
    expect(
        await ofrecidas(() async =>
            _info(UpdateAvailability.updateAvailable, inmediata: false)),
        0);
  });

  test('si la consulta falla (sin red o fuera de Play) la app sigue', () async {
    expect(await ofrecidas(() async => throw StateError('sin Play')), 0);
  });

  test('fuera de Android ni siquiera consulta', () async {
    var consultas = 0;
    await ofrecidas(() async {
      consultas++;
      return _info(UpdateAvailability.updateAvailable);
    }, plataforma: TargetPlatform.iOS);
    expect(consultas, 0);
  });
}
