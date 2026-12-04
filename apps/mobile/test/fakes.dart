import 'package:minegocio/data/api/auth_api.dart';
import 'package:minegocio/data/api/models.dart';
import 'package:minegocio/data/auth/secret_store.dart';

/// API simulada con el mismo comportamiento observable que el servidor para el primer uso.
class FakeAuthApi implements AuthApi {
  FakeAuthApi(this.store, {this.existingName, this.memberships = const []});

  final SecretStore store;
  final String? existingName;
  List<MembershipInfo> memberships;
  final String validCode = '482915';
  bool offline = false;
  final List<String> calls = [];
  String? serverPin;
  String? fullName;
  String? _activeBusiness;

  void _net() {
    if (offline) throw ApiException.network();
  }

  @override
  Future<bool> hasSession() async => await store.read(SecretKeys.refreshToken) != null;

  @override
  Future<String?> activeBusinessId() async => _activeBusiness ?? await store.read('active_business_id');

  @override
  Future<int> requestOtp(String phoneE164) async {
    _net();
    calls.add('otp:$phoneE164');
    return 300;
  }

  @override
  Future<VerifyResult> verify(String phoneE164, String code, DeviceInfo device) async {
    _net();
    calls.add('verify');
    if (code != validCode) {
      throw ApiException(
        status: 400,
        code: 'auth.otp_invalid',
        userMessage: 'El código no es correcto. Revisa el mensaje e inténtalo de nuevo.',
      );
    }
    await store.write(SecretKeys.accessToken, 'access');
    await store.write(SecretKeys.refreshToken, 'refresh');
    fullName = existingName ?? 'Nuevo usuario';
    return VerifyResult(userId: 'u1', fullName: fullName!, isNewUser: existingName == null);
  }

  @override
  Future<MeInfo> me() async {
    _net();
    return MeInfo(userId: 'u1', fullName: fullName ?? 'Nuevo usuario', memberships: memberships);
  }

  @override
  Future<void> updateName(String name) async {
    _net();
    calls.add('name:$name');
    fullName = name;
  }

  @override
  Future<BusinessSession> createBusiness({
    required String id,
    required String name,
    required String businessType,
    required DeviceInfo device,
  }) async {
    _net();
    calls.add('business:$businessType:$name');
    _activeBusiness = id;
    await store.write('active_business_id', id);
    return BusinessSession(businessId: id, businessName: name, roleCode: 'owner', deviceCode: 1);
  }

  @override
  Future<BusinessSession> switchBusiness(String businessId, DeviceInfo device) async {
    _net();
    calls.add('switch:$businessId');
    _activeBusiness = businessId;
    await store.write('active_business_id', businessId);
    final m = memberships.firstWhere((m) => m.businessId == businessId);
    return BusinessSession(
      businessId: businessId,
      businessName: m.businessName,
      roleCode: m.roleCode,
      deviceCode: 2,
    );
  }

  @override
  Future<void> setServerPin(String pin) async {
    _net();
    serverPin = pin;
  }

  @override
  Future<void> logout() async {
    calls.add('logout');
    await store.delete(SecretKeys.accessToken);
    await store.delete(SecretKeys.refreshToken);
    await store.delete('active_business_id');
    _activeBusiness = null;
  }
}
