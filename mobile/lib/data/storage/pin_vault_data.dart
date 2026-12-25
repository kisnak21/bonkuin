import 'dart:math';

import 'package:bonkuin/data/models/user_model.dart';

String randomAccessHex(int bytes) {
  final random = Random.secure();
  return List.generate(
    bytes,
    (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
}

String generateRecoveryCode() {
  final hex = randomAccessHex(32).toUpperCase();
  return 'BK1-${List.generate(8, (i) => hex.substring(i * 8, i * 8 + 8)).join('-')}';
}

bool isRecoveryCode(String value) =>
    RegExp(r'^BK1[0-9A-F]{64}$')
        .hasMatch(value.replaceAll(RegExp(r'[\s-]'), '').toUpperCase());

class PinVaultData {
  const PinVaultData({
    required this.accessId,
    required this.recoveryCode,
    this.pending = true,
    this.recoveryAcknowledged = false,
    this.hasAttempted = false,
    this.previousRecoveryCode,
    this.legacyToken,
    this.user,
    this.token,
    this.expiresAt,
  });

  final String accessId;
  final String recoveryCode;
  final bool pending;
  final bool recoveryAcknowledged;
  final bool hasAttempted;
  final String? previousRecoveryCode;
  final String? legacyToken;
  final UserModel? user;
  final String? token;
  final DateTime? expiresAt;

  factory PinVaultData.fromJson(Map<String, dynamic> json) {
    final data = PinVaultData(
      accessId: json['accessId'] as String,
      recoveryCode: json['recoveryCode'] as String,
      pending: json['pending'] as bool,
      recoveryAcknowledged: json['recoveryAcknowledged'] as bool,
      hasAttempted: json['hasAttempted'] as bool,
      previousRecoveryCode: json['previousRecoveryCode'] as String?,
      legacyToken: json['legacyToken'] as String?,
      user: json['user'] == null
          ? null
          : UserModel.fromJson(json['user'] as Map<String, dynamic>),
      token: json['token'] as String?,
      expiresAt: json['expiresAt'] == null
          ? null
          : DateTime.parse(json['expiresAt'] as String),
    );
    if (!RegExp(r'^[0-9a-f]{32}$').hasMatch(data.accessId) ||
        !isRecoveryCode(data.recoveryCode) ||
        (data.previousRecoveryCode != null &&
            !isRecoveryCode(data.previousRecoveryCode!)) ||
        (!data.pending &&
            (data.user == null ||
                data.token == null ||
                data.token!.isEmpty ||
                data.expiresAt == null))) {
      throw const FormatException('Invalid vault payload');
    }
    return data;
  }

  Map<String, dynamic> toJson() => {
    'accessId': accessId,
    'recoveryCode': recoveryCode,
    'pending': pending,
    'recoveryAcknowledged': recoveryAcknowledged,
    'hasAttempted': hasAttempted,
    'previousRecoveryCode': previousRecoveryCode,
    'legacyToken': legacyToken,
    'user': user?.toJson(),
    'token': token,
    'expiresAt': expiresAt?.toUtc().toIso8601String(),
  };

  PinVaultData withSession({
    required UserModel user,
    required String token,
    required DateTime expiresAt,
  }) => PinVaultData(
    accessId: accessId,
    recoveryCode: recoveryCode,
    pending: false,
    recoveryAcknowledged: recoveryAcknowledged,
    user: user,
    token: token,
    expiresAt: expiresAt,
  );

  PinVaultData acknowledgeRecovery() => PinVaultData(
    accessId: accessId,
    recoveryCode: recoveryCode,
    pending: pending,
    recoveryAcknowledged: true,
    user: user,
    token: token,
    expiresAt: expiresAt,
  );

  PinVaultData markAttempted() => PinVaultData(
    accessId: accessId,
    recoveryCode: recoveryCode,
    pending: pending,
    recoveryAcknowledged: recoveryAcknowledged,
    hasAttempted: true,
    previousRecoveryCode: previousRecoveryCode,
    legacyToken: legacyToken,
    user: user,
    token: token,
    expiresAt: expiresAt,
  );
}
