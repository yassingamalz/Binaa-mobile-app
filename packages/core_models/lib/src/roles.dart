import 'enums.dart';
import 'exceptions.dart';

/// Who is using a client right now: the three database roles plus the child
/// on the device (docs/11 section 3).
///
/// The child is **not** a database principal (D22, FR-ID-06): child mode runs
/// inside the session of the adult who started it (guardian at home,
/// specialist on a center tablet), protected by the parental gate and PIN
/// (D11). [childOnDevice] is a client-side mode only and is never stored in
/// `memberships`; its wire value `child_on_device` does not exist in the
/// `app_role` enum.
enum ClientRole implements WireEnum {
  /// Admin (`app_role` `admin`). Sees clinical data through audited
  /// functions (D32).
  admin('admin'),

  /// Specialist (`app_role` `specialist`).
  specialist('specialist'),

  /// Guardian / parent (`app_role` `guardian`). Edits comfort settings only
  /// (D33).
  guardian('guardian'),

  /// Child mode on the device, running in an adult session.
  childOnDevice('child_on_device');

  const ClientRole(this.wire);

  @override
  final String wire;

  /// The database role, or null for [childOnDevice].
  AppRole? get appRole => switch (this) {
    ClientRole.admin => AppRole.admin,
    ClientRole.specialist => AppRole.specialist,
    ClientRole.guardian => AppRole.guardian,
    ClientRole.childOnDevice => null,
  };

  /// Whether this role exists as a Supabase user with a membership.
  bool get isDatabasePrincipal => appRole != null;

  /// The client role for a database role.
  static ClientRole fromAppRole(AppRole role) => switch (role) {
    AppRole.admin => ClientRole.admin,
    AppRole.specialist => ClientRole.specialist,
    AppRole.guardian => ClientRole.guardian,
  };

  /// Parses a wire value. Throws [ModelValidationException] if unknown.
  static ClientRole fromWire(Object? wire) {
    for (final value in values) {
      if (value.wire == wire) return value;
    }
    throw ModelValidationException(
      'ClientRole',
      'value',
      'unknown value "$wire"',
    );
  }

  /// JSON form: [wire].
  String toJson() => wire;
}
