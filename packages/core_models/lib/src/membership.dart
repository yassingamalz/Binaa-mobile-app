import 'enums.dart';
import 'internal/json.dart';

/// Role of a user in a center: table `memberships` (docs/11 6.1, 11.1).
///
/// One account can hold several roles: one row per role (FR-ID-04).
/// Revoking keeps the row and sets [revokedAt].
final class Membership {
  /// Creates a validated membership.
  Membership({
    required String id,
    required String centerId,
    required String userId,
    required this.role,
    String? grantedBy,
    required DateTime grantedAt,
    String? revokedBy,
    DateTime? revokedAt,
  }) : id = requireUuid(id, _m, 'id'),
       centerId = requireUuid(centerId, _m, 'center_id'),
       userId = requireUuid(userId, _m, 'user_id'),
       grantedBy = optionalUuid(grantedBy, _m, 'granted_by'),
       grantedAt = utc(grantedAt),
       revokedBy = optionalUuid(revokedBy, _m, 'revoked_by'),
       revokedAt = optionalUtc(revokedAt);

  /// Parses a `memberships` row.
  factory Membership.fromJson(Map<String, Object?> json) {
    final r = JsonReader(json, _m);
    return Membership(
      id: r.string('id'),
      centerId: r.string('center_id'),
      userId: r.string('user_id'),
      role: r.field('role', AppRole.fromWire),
      grantedBy: r.optString('granted_by'),
      grantedAt: r.dateTime('granted_at'),
      revokedBy: r.optString('revoked_by'),
      revokedAt: r.optDateTime('revoked_at'),
    );
  }

  static const _m = 'Membership';

  /// Row ID.
  final String id;

  /// Tenant.
  final String centerId;

  /// Profile (= auth user ID).
  final String userId;

  /// Role in this center.
  final AppRole role;

  /// Admin who granted the role.
  final String? grantedBy;

  /// When the role was granted (UTC).
  final DateTime grantedAt;

  /// Admin who revoked the role.
  final String? revokedBy;

  /// When the role was revoked (UTC); null while active.
  final DateTime? revokedAt;

  /// Whether the role is currently held.
  bool get isActive => revokedAt == null;

  /// JSON form (snake_case column names).
  Map<String, Object?> toJson() => {
    'id': id,
    'center_id': centerId,
    'user_id': userId,
    'role': role.wire,
    'granted_by': grantedBy,
    'granted_at': grantedAt.toIso8601String(),
    'revoked_by': revokedBy,
    'revoked_at': revokedAt?.toIso8601String(),
  };

  @override
  bool operator ==(Object other) =>
      other is Membership &&
      other.id == id &&
      other.centerId == centerId &&
      other.userId == userId &&
      other.role == role &&
      other.grantedBy == grantedBy &&
      other.grantedAt == grantedAt &&
      other.revokedBy == revokedBy &&
      other.revokedAt == revokedAt;

  @override
  int get hashCode => Object.hash(
    id,
    centerId,
    userId,
    role,
    grantedBy,
    grantedAt,
    revokedBy,
    revokedAt,
  );

  @override
  String toString() =>
      'Membership(id: $id, role: ${role.wire}, active: $isActive)';
}
