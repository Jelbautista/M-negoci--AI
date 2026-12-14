/// Modelos del contrato HTTP (docs/architecture/API_CONTRACTS.md §2–§3).
library;

class ApiException implements Exception {
  ApiException({required this.status, required this.code, this.title, this.userMessage, this.extra});

  final int status;
  final String code;
  final String? title;
  final String? userMessage;
  final Map<String, dynamic>? extra;

  static ApiException network() => ApiException(
    status: 0,
    code: 'network.unavailable',
    userMessage: 'No hay conexión. Revisa tu internet e inténtalo de nuevo.',
  );

  /// Mensaje en lenguaje simple para mostrar en pantalla.
  String get message => userMessage ?? title ?? 'Algo salió mal. Inténtalo de nuevo.';

  @override
  String toString() => 'ApiException($status, $code)';
}

class DeviceInfo {
  const DeviceInfo({
    required this.installId,
    this.name = 'Celular Android',
    this.platform = 'android',
    this.appVersion,
  });

  final String installId;
  final String name;
  final String platform;
  final String? appVersion;

  Map<String, dynamic> toJson() => {
    'id': installId,
    'name': name,
    'platform': platform,
    'app_version': appVersion,
  };
}

class Tokens {
  const Tokens({required this.accessToken, required this.refreshToken, this.businessId});

  factory Tokens.fromJson(Map<String, dynamic> j) => Tokens(
    accessToken: j['access_token'] as String,
    refreshToken: j['refresh_token'] as String,
    businessId: j['business_id'] as String?,
  );

  final String accessToken;
  final String refreshToken;
  final String? businessId;
}

class VerifyResult {
  const VerifyResult({required this.userId, required this.fullName, required this.isNewUser});

  final String userId;
  final String fullName;
  final bool isNewUser;
}

class MembershipInfo {
  const MembershipInfo({
    required this.businessId,
    required this.businessName,
    required this.roleCode,
    required this.status,
    required this.hasPin,
  });

  factory MembershipInfo.fromJson(Map<String, dynamic> j) => MembershipInfo(
    businessId: j['business_id'] as String,
    businessName: j['business_name'] as String,
    roleCode: j['role_code'] as String,
    status: j['status'] as String,
    hasPin: j['has_pin'] as bool,
  );

  final String businessId;
  final String businessName;
  final String roleCode;
  final String status;
  final bool hasPin;
}

class MeInfo {
  const MeInfo({required this.userId, required this.fullName, required this.memberships});

  factory MeInfo.fromJson(Map<String, dynamic> j) {
    final user = j['user'] as Map<String, dynamic>;
    return MeInfo(
      userId: user['id'] as String,
      fullName: user['full_name'] as String,
      memberships: [
        for (final m in j['memberships'] as List<dynamic>) MembershipInfo.fromJson(m as Map<String, dynamic>),
      ],
    );
  }

  final String userId;
  final String fullName;
  final List<MembershipInfo> memberships;

  List<MembershipInfo> get activeMemberships => memberships.where((m) => m.status == 'active').toList();
}

class BusinessSession {
  const BusinessSession({
    required this.businessId,
    required this.businessName,
    required this.roleCode,
    required this.deviceCode,
    this.deviceId,
  });

  factory BusinessSession.fromJson(Map<String, dynamic> j) {
    final business = j['business'] as Map<String, dynamic>;
    final device = j['device'] as Map<String, dynamic>;
    return BusinessSession(
      businessId: business['id'] as String,
      businessName: business['name'] as String,
      roleCode: j['role_code'] as String,
      deviceCode: device['device_code'] as int,
      deviceId: device['id'] as String?,
    );
  }

  final String businessId;
  final String businessName;
  final String roleCode;
  final int deviceCode;
  final String? deviceId; // id del dispositivo dentro del negocio (devices.id)
}
