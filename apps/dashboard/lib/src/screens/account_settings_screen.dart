import 'package:benaa_core_models/benaa_core_models.dart';
import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../backend/models.dart';
import '../scope.dart';
import '../widgets/common.dart';

/// W11 – account settings (BK-045, FR-LC-05, FR-ID-02): display name,
/// interface language, password, session rule, MFA note
/// ([Unverified], Later, NFR-SEC-11). Admins also set the center defaults
/// here (FR-AD-05, D16).
class AccountSettingsScreen extends StatelessWidget {
  const AccountSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scope = DashboardScope.of(context);
    final user = scope.session.user!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(title: l.dashSettingsTitle),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final left = [
                _ProfileCard(user: user),
                const SizedBox(height: BenaaSpacing.md),
                const _PasswordCard(),
              ];
              final right = [
                _SecurityCard(minutes: scope.config.idleTimeout.inMinutes),
                if (user.isAdmin) ...[
                  const SizedBox(height: BenaaSpacing.md),
                  const _CenterCard(),
                ],
              ];
              const padding = EdgeInsets.fromLTRB(
                BenaaSpacing.lg,
                0,
                BenaaSpacing.lg,
                BenaaSpacing.lg,
              );
              if (constraints.maxWidth < 900) {
                return ListView(
                  padding: padding,
                  children: [
                    ...left,
                    const SizedBox(height: BenaaSpacing.md),
                    ...right,
                  ],
                );
              }
              return SingleChildScrollView(
                padding: padding,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: left,
                      ),
                    ),
                    const SizedBox(width: BenaaSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: right,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ProfileCard extends StatefulWidget {
  const _ProfileCard({required this.user});

  final StaffUser user;

  @override
  State<_ProfileCard> createState() => _ProfileCardState();
}

class _ProfileCardState extends State<_ProfileCard> {
  late final _name = TextEditingController(text: widget.user.displayName);
  late String _locale = widget.user.uiLocale;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    final scope = DashboardScope.of(context);
    if (_name.text.trim().isEmpty) {
      showMessage(context, l.dashFieldRequired);
      return;
    }
    setState(() => _busy = true);
    await runAction(context, () async {
      final user = await scope.backend.updateOwnProfile(
        displayName: _name.text,
        uiLocale: _locale,
      );
      scope.session.update(user);
      scope.locale.value = Locale(user.uiLocale);
    }, done: l.dashSaved);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final user = widget.user;
    return SectionCard(
      key: const Key('profileCard'),
      title: l.dashProfileSection,
      icon: Icons.person_outline,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            key: const Key('settingsName'),
            controller: _name,
            maxLength: 80,
            decoration: InputDecoration(labelText: l.dashNameLabel),
          ),
          InputDecorator(
            decoration: InputDecoration(labelText: l.dashEmailLabel),
            child: Text(user.email, textDirection: TextDirection.ltr),
          ),
          const SizedBox(height: BenaaSpacing.md),
          Text(
            l.dashLanguageLabel,
            style: Theme.of(context).textTheme.labelLarge,
          ),
          const SizedBox(height: BenaaSpacing.xs),
          SegmentedButton<String>(
            key: const Key('settingsLanguage'),
            segments: [
              ButtonSegment(value: 'ar', label: Text(l.dashLocaleArabic)),
              ButtonSegment(value: 'en', label: Text(l.dashLocaleEnglish)),
            ],
            selected: {_locale},
            onSelectionChanged: (s) => setState(() => _locale = s.first),
          ),
          const SizedBox(height: BenaaSpacing.md),
          Text(l.dashYourRoles, style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: BenaaSpacing.xs),
          Wrap(
            spacing: BenaaSpacing.xs,
            children: [
              for (final r in AppRole.values)
                if (user.roles.contains(r))
                  StatusChip(roleLabel(l, r), tone: ChipTone.brand),
            ],
          ),
          const SizedBox(height: BenaaSpacing.md),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: FilledButton(
              key: const Key('settingsSave'),
              onPressed: _busy ? null : _save,
              child: Text(l.dashSave),
            ),
          ),
        ],
      ),
    );
  }
}

class _PasswordCard extends StatefulWidget {
  const _PasswordCard();

  @override
  State<_PasswordCard> createState() => _PasswordCardState();
}

class _PasswordCardState extends State<_PasswordCard> {
  final _password = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _change() async {
    final l = AppLocalizations.of(context);
    if (_password.text.length < 8) {
      showMessage(context, l.dashPasswordTooShort);
      return;
    }
    final backend = DashboardScope.of(context).backend;
    setState(() => _busy = true);
    final ok = await runAction(
      context,
      () => backend.changePassword(_password.text),
      done: l.dashPasswordChanged,
    );
    if (ok) _password.clear();
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SectionCard(
      title: l.dashPasswordSection,
      icon: Icons.lock_outline,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            key: const Key('settingsPassword'),
            controller: _password,
            obscureText: true,
            textDirection: TextDirection.ltr,
            decoration: InputDecoration(labelText: l.dashNewPasswordLabel),
          ),
          const SizedBox(height: BenaaSpacing.md),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: OutlinedButton(
              key: const Key('settingsChangePassword'),
              onPressed: _busy ? null : _change,
              child: Text(l.dashChangePassword),
            ),
          ),
        ],
      ),
    );
  }
}

class _SecurityCard extends StatelessWidget {
  const _SecurityCard({required this.minutes});

  final int minutes;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tokens = BenaaTokens.of(context);
    final style = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(color: tokens.ink);
    return SectionCard(
      title: l.dashSecuritySection,
      icon: Icons.shield_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.dashSessionNote('$minutes'),
            key: const Key('sessionNote'),
            style: style,
          ),
          const SizedBox(height: BenaaSpacing.sm),
          Row(
            children: [
              Expanded(child: Text(l.dashMfaSection, style: style)),
              StatusChip(l.dashMfaLater),
            ],
          ),
        ],
      ),
    );
  }
}

class _CenterCard extends StatefulWidget {
  const _CenterCard();

  @override
  State<_CenterCard> createState() => _CenterCardState();
}

class _CenterCardState extends State<_CenterCard> {
  Future<CenterSettings>? _settings;
  CenterSettings? _edit;
  final _name = TextEditingController();
  final _hours = TextEditingController();
  bool _busy = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _settings ??= _load();
  }

  Future<CenterSettings> _load() async {
    final s = await DashboardScope.of(context).backend.centerSettings();
    _edit = s;
    _name.text = s.centerName;
    _hours.text = '${s.unsyncedThresholdHours}';
    return s;
  }

  @override
  void dispose() {
    _name.dispose();
    _hours.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    final scope = DashboardScope.of(context);
    final hours = int.tryParse(westernDigits(_hours.text.trim()));
    final edit = _edit;
    if (edit == null ||
        hours == null ||
        hours < 1 ||
        _name.text.trim().isEmpty) {
      showMessage(context, l.dashErrorInvalidInput);
      return;
    }
    setState(() => _busy = true);
    await runAction(context, () async {
      final saved = await scope.backend.updateCenterSettings(
        edit.copyWith(
          centerName: _name.text.trim(),
          unsyncedThresholdHours: hours,
        ),
      );
      _edit = saved;
      final user = scope.session.user;
      if (user != null) {
        scope.session.update(user.copyWith(centerName: saved.centerName));
      }
    }, done: l.dashSaved);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SectionCard(
      key: const Key('centerCard'),
      title: l.dashCenterSection,
      icon: Icons.apartment_outlined,
      child: Loader<CenterSettings>(
        future: _settings,
        onRetry: () => setState(() {
          _settings = _load();
        }),
        builder: (context, _) {
          final s = _edit!;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                key: const Key('centerNameField'),
                controller: _name,
                decoration: InputDecoration(labelText: l.dashCenterName),
              ),
              const SizedBox(height: BenaaSpacing.md),
              DropdownButtonFormField<ContentLocale>(
                isExpanded: true,
                key: const Key('centerLocale'),
                initialValue: s.defaultLocale,
                decoration: InputDecoration(labelText: l.dashDefaultLocale),
                items: [
                  for (final c in ContentLocale.values)
                    DropdownMenuItem(value: c, child: Text(localeLabel(l, c))),
                ],
                onChanged: (v) =>
                    setState(() => _edit = s.copyWith(defaultLocale: v)),
              ),
              const SizedBox(height: BenaaSpacing.md),
              DropdownButtonFormField<NumeralStyle>(
                isExpanded: true,
                key: const Key('centerNumerals'),
                initialValue: s.defaultNumeralStyle,
                decoration: InputDecoration(labelText: l.dashDefaultNumerals),
                items: [
                  for (final n in NumeralStyle.values)
                    DropdownMenuItem(value: n, child: Text(numeralLabel(l, n))),
                ],
                onChanged: (v) =>
                    setState(() => _edit = s.copyWith(defaultNumeralStyle: v)),
              ),
              const SizedBox(height: BenaaSpacing.md),
              DropdownButtonFormField<NewResultsWindow>(
                isExpanded: true,
                key: const Key('centerResultsWindow'),
                initialValue: s.newResultsWindow,
                decoration: InputDecoration(labelText: l.dashNewResultsWindow),
                items: [
                  DropdownMenuItem(
                    value: NewResultsWindow.sinceLastReview,
                    child: Text(l.dashWindowSinceReview),
                  ),
                  DropdownMenuItem(
                    value: NewResultsWindow.last7Days,
                    child: Text(l.dashWindowLast7Days),
                  ),
                ],
                onChanged: (v) =>
                    setState(() => _edit = s.copyWith(newResultsWindow: v)),
              ),
              const SizedBox(height: BenaaSpacing.md),
              TextField(
                key: const Key('centerHours'),
                controller: _hours,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: l.dashUnsyncedThreshold),
              ),
              const SizedBox(height: BenaaSpacing.md),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: FilledButton(
                  key: const Key('centerSave'),
                  onPressed: _busy ? null : _save,
                  child: Text(l.dashSave),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
