import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config.dart';
import '../../../core/ids.dart';
import '../../../core/pin.dart';
import '../../../data/api/auth_api.dart';
import '../../../data/api/models.dart';
import '../../../data/auth/secret_store.dart';
import '../../../data/db/database.dart';

/// Etapas del primer uso y del arranque (docs/ux/FIRST_SALE_FLOW.md §2–§3).
enum SessionStage {
  starting,
  enterPhone,
  enterCode,
  enterName,
  chooseBusiness,
  createBusiness,
  createPin,
  locked,
  ready,
}

class SessionState {
  const SessionState({
    required this.stage,
    this.busy = false,
    this.error,
    this.phone,
    this.userName,
    this.businessName,
    this.roleCode,
    this.memberships = const [],
    this.lockedUntil,
  });

  final SessionStage stage;
  final bool busy;
  final String? error;
  final String? phone;
  final String? userName;
  final String? businessName;
  final String? roleCode;
  final List<MembershipInfo> memberships;
  final DateTime? lockedUntil;

  SessionState copyWith({
    SessionStage? stage,
    bool? busy,
    String? error,
    bool clearError = false,
    String? phone,
    String? userName,
    String? businessName,
    String? roleCode,
    List<MembershipInfo>? memberships,
    DateTime? lockedUntil,
  }) {
    return SessionState(
      stage: stage ?? this.stage,
      busy: busy ?? this.busy,
      error: clearError ? null : (error ?? this.error),
      phone: phone ?? this.phone,
      userName: userName ?? this.userName,
      businessName: businessName ?? this.businessName,
      roleCode: roleCode ?? this.roleCode,
      memberships: memberships ?? this.memberships,
      lockedUntil: lockedUntil ?? this.lockedUntil,
    );
  }
}

/// Dependencias inyectables (se reemplazan en las pruebas).
final secretStoreProvider = Provider<SecretStore>((ref) => SecureSecretStore());
final authApiProvider = Provider<AuthApi>(
  (ref) => HttpAuthApi(baseUrl: apiBaseUrl, store: ref.watch(secretStoreProvider)),
);
final databaseProvider = Provider<AppDatabase>(
  (ref) => throw UnimplementedError('databaseProvider se configura en main()'),
);

final sessionControllerProvider = NotifierProvider<SessionController, SessionState>(SessionController.new);

/// Normaliza un celular peruano: "987 654 321" -> "+51987654321". Acepta E.164 con "+".
String? normalizePhone(String input) {
  final cleaned = input.replaceAll(RegExp(r'[\s\-()]'), '');
  if (RegExp(r'^9[0-9]{8}$').hasMatch(cleaned)) return '+51$cleaned';
  if (RegExp(r'^51 ?9[0-9]{8}$').hasMatch(cleaned)) return '+$cleaned';
  if (RegExp(r'^\+[1-9][0-9]{7,14}$').hasMatch(cleaned)) return cleaned;
  return null;
}

const newUserName = 'Nuevo usuario';
const maxPinFailures = 5;

class SessionController extends Notifier<SessionState> {
  int _pinFailures = 0;

  AuthApi get _api => ref.read(authApiProvider);
  SecretStore get _store => ref.read(secretStoreProvider);
  AppDatabase get _db => ref.read(databaseProvider);

  @override
  SessionState build() {
    Future.microtask(start);
    return const SessionState(stage: SessionStage.starting);
  }

  Future<DeviceInfo> _device() async =>
      DeviceInfo(installId: await installIdOf(_store), appVersion: appVersion);

  /// Arranque: funciona sin conexión si ya hay negocio y PIN (se pide el PIN local).
  Future<void> start() async {
    await _db.recoverInterruptedSends();
    if (!await _api.hasSession()) {
      state = const SessionState(stage: SessionStage.enterPhone);
      return;
    }
    final businessId = await _api.activeBusinessId();
    final businessName = await _db.getState('business_name');
    if (businessId != null && businessName != null) {
      final hasPin = await _store.read(SecretKeys.pinHash) != null;
      state = SessionState(
        stage: hasPin ? SessionStage.locked : SessionStage.createPin,
        businessName: businessName,
        roleCode: await _db.getState('role_code'),
        userName: await _db.getState('user_name'),
      );
      return;
    }
    await _afterIdentity();
  }

  Future<void> _run(Future<void> Function() action) async {
    state = state.copyWith(busy: true, clearError: true);
    try {
      await action();
    } on ApiException catch (e) {
      state = state.copyWith(busy: false, error: e.message);
      return;
    }
    state = state.copyWith(busy: false);
  }

  Future<void> submitPhone(String input) async {
    final phone = normalizePhone(input);
    if (phone == null) {
      state = state.copyWith(error: 'Escribe tu número de celular de 9 dígitos (empieza con 9).');
      return;
    }
    await _run(() async {
      await _api.requestOtp(phone);
      state = state.copyWith(stage: SessionStage.enterCode, phone: phone);
    });
  }

  Future<void> submitCode(String code) async {
    final phone = state.phone;
    if (phone == null) return;
    if (!RegExp(r'^[0-9]{6}$').hasMatch(code)) {
      state = state.copyWith(error: 'El código tiene 6 números.');
      return;
    }
    await _run(() async {
      final result = await _api.verify(phone, code, await _device());
      if (result.isNewUser || result.fullName == newUserName) {
        state = state.copyWith(stage: SessionStage.enterName);
      } else {
        state = state.copyWith(userName: result.fullName);
        await _afterIdentity();
      }
    });
  }

  Future<void> backToPhone() async {
    state = const SessionState(stage: SessionStage.enterPhone);
  }

  Future<void> submitName(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      state = state.copyWith(error: '¿Cómo te llamas?');
      return;
    }
    await _run(() async {
      await _api.updateName(trimmed);
      state = state.copyWith(userName: trimmed);
      await _afterIdentity();
    });
  }

  Future<void> _afterIdentity() async {
    await _run(() async {
      final me = await _api.me();
      await _db.setState('user_name', me.fullName);
      final active = me.activeMemberships;
      state = state.copyWith(userName: me.fullName, memberships: active);
      if (active.isEmpty) {
        state = state.copyWith(stage: SessionStage.createBusiness);
      } else if (active.length == 1) {
        await _enterBusiness(await _api.switchBusiness(active.single.businessId, await _device()));
      } else {
        state = state.copyWith(stage: SessionStage.chooseBusiness);
      }
    });
  }

  Future<void> chooseBusiness(String businessId) async {
    await _run(() async {
      await _enterBusiness(await _api.switchBusiness(businessId, await _device()));
    });
  }

  /// P1 del onboarding: rubro + nombre del negocio.
  Future<void> createBusiness({required String name, required String businessType}) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      state = state.copyWith(error: 'Escribe el nombre de tu negocio.');
      return;
    }
    await _run(() async {
      final session = await _api.createBusiness(
        id: newId(),
        name: trimmed,
        businessType: businessType,
        device: await _device(),
      );
      await _enterBusiness(session);
    });
  }

  Future<void> _enterBusiness(BusinessSession session) async {
    await _db.setState('business_id', session.businessId);
    await _db.setState('business_name', session.businessName);
    await _db.setState('role_code', session.roleCode);
    await _db.setState('device_code', session.deviceCode.toString());
    if (session.deviceId != null) await _db.setState('device_id', session.deviceId!);
    final hasPin = await _store.read(SecretKeys.pinHash) != null;
    state = state.copyWith(
      stage: hasPin ? SessionStage.ready : SessionStage.createPin,
      businessName: session.businessName,
      roleCode: session.roleCode,
    );
  }

  /// Crea el PIN: se guarda el hash localmente (abrir sin conexión) y se envía al servidor
  /// (autorizar anulaciones desde otros celulares). Sin conexión se guarda igual y se avisa.
  Future<void> createPin(String pin, String confirmation) async {
    final problem = pinProblem(pin);
    if (problem != null) {
      state = state.copyWith(error: problem);
      return;
    }
    if (pin != confirmation) {
      state = state.copyWith(error: 'Los PIN no coinciden. Escríbelo de nuevo.');
      return;
    }
    state = state.copyWith(busy: true, clearError: true);
    await _store.write(SecretKeys.pinHash, hashPinLocal(pin));
    String? warning;
    try {
      await _api.setServerPin(pin);
    } on ApiException catch (e) {
      if (e.code == 'network.unavailable') {
        await _db.setState('pin_sync_pending', 'true');
        warning = 'Tu PIN funciona en este celular. Lo guardaremos en la nube cuando haya internet.';
      } else {
        await _store.delete(SecretKeys.pinHash);
        state = state.copyWith(busy: false, error: e.message);
        return;
      }
    }
    state = state.copyWith(busy: false, stage: SessionStage.ready, error: warning);
  }

  Future<void> unlock(String pin) async {
    final until = state.lockedUntil;
    if (until != null && DateTime.now().isBefore(until)) {
      state = state.copyWith(error: 'Espera unos segundos antes de intentar otra vez.');
      return;
    }
    final stored = await _store.read(SecretKeys.pinHash);
    if (stored != null && verifyPinLocal(pin, stored)) {
      _pinFailures = 0;
      state = state.copyWith(stage: SessionStage.ready, clearError: true);
      return;
    }
    _pinFailures++;
    if (_pinFailures >= maxPinFailures) {
      // Espera creciente: 30 s, 60 s, 120 s…
      final wait = Duration(seconds: 30 * (1 << (_pinFailures - maxPinFailures)));
      state = state.copyWith(
        error: 'PIN incorrecto varias veces. Espera ${wait.inSeconds} segundos.',
        lockedUntil: DateTime.now().add(wait),
      );
    } else {
      state = state.copyWith(error: 'PIN incorrecto. Te quedan ${maxPinFailures - _pinFailures} intentos.');
    }
  }

  Future<void> signOut() async {
    await _api.logout();
    await _store.delete(SecretKeys.pinHash);
    await _db.clearState();
    _pinFailures = 0;
    state = const SessionState(stage: SessionStage.enterPhone);
  }
}
