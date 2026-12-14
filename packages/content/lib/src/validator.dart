import 'dart:convert';
import 'dart:io';

import 'package:benaa_core_models/benaa_core_models.dart' show ContentLocale;

import 'issue.dart';
import 'registry.dart';
import 'sha256.dart';

/// Result of one validation run.
final class ValidationReport {
  /// Creates a report.
  ValidationReport(List<ContentIssue> issues, this.counts)
    : issues = List.unmodifiable(issues.toList()..sort());

  /// All issues, sorted by file and path.
  final List<ContentIssue> issues;

  /// Number of files checked per kind (`activities`, `contentSets`, ...).
  final Map<String, int> counts;

  /// Errors only.
  Iterable<ContentIssue> get errors => issues.where((i) => i.isError);

  /// Warnings only.
  Iterable<ContentIssue> get warnings => issues.where((i) => !i.isError);

  /// Whether there is no error.
  bool get isValid => errors.isEmpty;
}

/// Validates a `content/` folder laid out per D17 (docs/17-content-production.md
/// 7.1) against the schemas, engine presets and skill taxonomy of a
/// [ContentRegistry] (docs/12-architecture.md 8.4).
final class ContentValidator {
  /// Creates a validator.
  ContentValidator(this.registry);

  /// Schemas, presets and skills.
  final ContentRegistry registry;

  /// Validates the content library in [contentRoot].
  ValidationReport validate(Directory contentRoot) =>
      _Run(registry, contentRoot).run();
}

final _locales = [for (final l in ContentLocale.values) l.wire];
const _ignoredNames = {'README.md', '.gitkeep', '.DS_Store'};

final class _Doc {
  _Doc(this.file, this.json, {required this.valid});
  final String file;
  final Map<String, Object?> json;
  final bool valid;

  String get stem {
    final name = file.split('/').last;
    return name.endsWith('.manifest.json')
        ? name.substring(0, name.length - '.manifest.json'.length)
        : name.substring(0, name.length - '.json'.length);
  }

  List<Object?> list(String key) => json[key]! as List<Object?>;
  Map<String, Object?> map(String key) => json[key]! as Map<String, Object?>;
}

final class _AssetEntry {
  _AssetEntry(this.manifest, this.index, this.json);
  final _Doc manifest;
  final int index;
  final Map<String, Object?> json;

  String get file => json['file']! as String;
  bool get isTts => json['audioOrigin'] == 'tts';
  bool get isPlaceholder => json['placeholder'] == true;
  JsonPath get path => JsonPath.of(['assets', index]);
}

/// An asset used by an activity or content set, with where it is referenced.
final class _Use {
  _Use(this.file, this.doc, this.path);
  final String file;
  final _Doc doc;

  /// A [JsonPath] or a path string.
  final Object path;
}

final class _Run {
  _Run(this.reg, Directory root) : root = root.absolute;

  final ContentRegistry reg;
  final Directory root;
  final List<ContentIssue> issues = [];

  final Map<String, _Doc> activities = {};
  final Map<String, Map<String, _Doc>> activityLocales = {};
  final Map<String, _Doc> sets = {};
  final Map<String, Map<String, _Doc>> setLocales = {};
  final List<_Doc> manifests = [];
  final Map<String, _AssetEntry> assets = {};
  final Set<String> assetFilesOnDisk = {};
  final Set<String> referenced = {};
  _Doc? budgets;

  void error(String code, String file, Object path, String message) =>
      issues.add(
        ContentIssue(
          severity: Severity.error,
          code: code,
          file: file,
          path: path.toString(),
          message: message,
        ),
      );

  void warn(String code, String file, Object path, String message) =>
      issues.add(
        ContentIssue(
          severity: Severity.warning,
          code: code,
          file: file,
          path: path.toString(),
          message: message,
        ),
      );

  ValidationReport run() {
    if (!root.existsSync()) {
      error('layout', '.', r'$', 'content folder ${root.path} does not exist');
      return ValidationReport(issues, const {});
    }
    _scan();
    _checkBudgetsFile();
    _checkManifests();
    for (final s in sets.values) {
      _checkContentSet(s);
    }
    _checkOrphanSetLocales();
    for (final a in activities.values) {
      _checkActivity(a);
    }
    _checkOrphanActivityLocales();
    for (final f in assetFilesOnDisk) {
      if (!assets.containsKey(f)) {
        warn(
          'orphan',
          f,
          r'$',
          'file is not listed in any manifest (origin and licence unknown)',
        );
      } else if (!referenced.contains(f) &&
          assets[f]!.json['variant'] == 'base') {
        warn(
          'orphan',
          f,
          r'$',
          'file is in a manifest but not used by any activity or content set',
        );
      }
    }
    return ValidationReport(issues, {
      'activities': activities.length,
      'activityLocaleFiles': activityLocales.values.fold(
        0,
        (n, m) => n + m.length,
      ),
      'contentSets': sets.length,
      'contentSetLocaleFiles': setLocales.values.fold(
        0,
        (n, m) => n + m.length,
      ),
      'manifests': manifests.length,
      'assets': assets.length,
    });
  }

  // ---------------------------------------------------------------- scan

  void _scan() {
    final rootPath = root.path;
    final files =
        root
            .listSync(recursive: true, followLinks: false)
            .whereType<File>()
            .map(
              (f) => f.path
                  .substring(rootPath.length + 1)
                  .replaceAll(Platform.pathSeparator, '/'),
            )
            .toList()
          ..sort();
    for (final rel in files) {
      final parts = rel.split('/');
      final name = parts.last;
      if (_ignoredNames.contains(name) || name.endsWith('.md')) continue;
      final top = parts.first;
      if (parts.length == 1) {
        if (name == 'budgets.json') {
          budgets = _load(rel, 'budgets.schema.json');
        } else {
          warn('layout', rel, r'$', 'unexpected file at the content root');
        }
        continue;
      }
      if (top != 'shared' && !_locales.contains(top)) {
        error(
          'layout',
          rel,
          r'$',
          'unexpected top-level folder "$top" (expected shared/, ar/ or en/, D17)',
        );
        continue;
      }
      final sub = parts[1];
      final isJson = name.endsWith('.json');
      final isManifest = name.endsWith('.manifest.json');
      if (top == 'shared' && sub == 'activities' && parts.length == 3) {
        if (isManifest) {
          _addManifest(rel);
        } else if (isJson) {
          final d = _load(rel, 'activity.schema.json');
          if (d != null) activities[d.stem] = d;
        } else {
          error('layout', rel, r'$', 'only .json files belong here');
        }
      } else if (top == 'shared' &&
          sub == 'content-sets' &&
          parts.length == 3) {
        if (isManifest) {
          _addManifest(rel);
        } else if (isJson) {
          final d = _load(rel, 'content-set.schema.json');
          if (d != null) sets[d.stem] = d;
        } else {
          error('layout', rel, r'$', 'only .json files belong here');
        }
      } else if (top == 'shared' && (sub == 'images' || sub == 'sounds')) {
        assetFilesOnDisk.add(rel);
      } else if (top != 'shared' && sub == 'activities' && parts.length == 3) {
        final d = isJson ? _load(rel, 'activity-locale.schema.json') : null;
        if (!isJson) error('layout', rel, r'$', 'only .json files belong here');
        if (d != null) {
          (activityLocales[d.stem] ??= {})[top] = d;
          _checkLocaleField(d, top);
        }
      } else if (top != 'shared' &&
          sub == 'content-sets' &&
          parts.length == 3) {
        final d = isJson ? _load(rel, 'content-set-locale.schema.json') : null;
        if (!isJson) error('layout', rel, r'$', 'only .json files belong here');
        if (d != null) {
          (setLocales[d.stem] ??= {})[top] = d;
          _checkLocaleField(d, top);
        }
      } else if (top != 'shared' && sub == 'audio') {
        assetFilesOnDisk.add(rel);
      } else if (isJson) {
        error(
          'layout',
          rel,
          r'$',
          'JSON file in an unexpected place; it would be ignored '
              '(layout: docs/17-content-production.md 7.1)',
        );
      } else {
        warn('layout', rel, r'$', 'file in an unexpected place');
      }
    }
  }

  void _checkLocaleField(_Doc d, String folder) {
    if (d.valid && d.json['locale'] != folder) {
      error(
        'locale-path',
        d.file,
        r'$.locale',
        'is "${d.json['locale']}" but the file is in the $folder/ folder',
      );
    }
  }

  void _addManifest(String rel) {
    final d = _load(rel, 'manifest.schema.json');
    if (d == null) return;
    manifests.add(d);
  }

  /// Parses [rel] and validates it against [schema]. Returns null if the
  /// file is not a JSON object.
  _Doc? _load(String rel, String schema) {
    final text = File('${root.path}/$rel').readAsStringSync();
    Object? json;
    try {
      json = jsonDecode(text);
    } on FormatException catch (e) {
      final offset = e.offset ?? 0;
      final before = text.substring(0, offset.clamp(0, text.length));
      final line = '\n'.allMatches(before).length + 1;
      final col = offset - before.lastIndexOf('\n');
      error(
        'json',
        rel,
        r'$',
        'invalid JSON at line $line, column $col: ${e.message}',
      );
      return null;
    }
    if (json is! Map<String, Object?>) {
      error('schema', rel, r'$', 'expected a JSON object');
      return null;
    }
    final violations = reg.schemas.validate(schema, json);
    for (final v in violations) {
      error('schema', rel, v.path, v.message);
    }
    final doc = _Doc(rel, json, valid: violations.isEmpty);
    // The ID field must match the file name.
    final idKey = switch (schema) {
      'activity.schema.json' || 'activity-locale.schema.json' => 'activityId',
      'content-set.schema.json' ||
      'content-set-locale.schema.json' => 'contentSetId',
      'manifest.schema.json' => 'ownerId',
      _ => null,
    };
    if (idKey != null && json[idKey] is String && json[idKey] != doc.stem) {
      error(
        'id',
        rel,
        JsonPath.root.key(idKey),
        '"${json[idKey]}" does not match the file name "${doc.stem}"',
      );
    }
    return doc;
  }

  // -------------------------------------------------------------- budgets

  int? _budget(String key) {
    final b = budgets;
    if (b == null || !b.valid) return null;
    return b.json[key] as int?;
  }

  void _checkBudgetsFile() {
    if (budgets == null) {
      error(
        'budget',
        'budgets.json',
        r'$',
        'missing: asset budgets must be defined (NFR-PERF-05); use null for '
            'a budget that is not set yet',
      );
    }
  }

  void _checkBudget(
    String key,
    int bytes,
    String file,
    Object path,
    String what,
  ) {
    final max = _budget(key);
    if (max != null && bytes > max) {
      error(
        'budget',
        file,
        path,
        '$what is $bytes bytes, above the budget $key = $max (budgets.json)',
      );
    }
  }

  // ------------------------------------------------------------ manifests

  void _checkManifests() {
    for (final m in manifests) {
      if (!m.valid) continue;
      final owner = m.json['ownerId']! as String;
      final ownerKind = owner.startsWith('CS-') ? 'content-sets' : 'activities';
      if (!m.file.startsWith('shared/$ownerKind/')) {
        error(
          'manifest',
          m.file,
          r'$.ownerId',
          '$owner manifests belong in shared/$ownerKind/',
        );
      }
      final assetsList = m.list('assets');
      for (var i = 0; i < assetsList.length; i++) {
        final entry = _AssetEntry(m, i, assetsList[i]! as Map<String, Object?>);
        final previous = assets[entry.file];
        if (previous != null) {
          error(
            'manifest-duplicate',
            m.file,
            entry.path.key('file'),
            '${entry.file} is already listed in ${previous.manifest.file} '
                '${previous.path}',
          );
          continue;
        }
        assets[entry.file] = entry;
        _checkAssetEntry(entry);
      }
    }
    // Variants point to an existing base asset.
    for (final e in assets.values) {
      final variantOf = e.json['variantOf'] as String?;
      final isBase = e.json['variant'] == 'base';
      final p = e.path.key('variantOf');
      if (isBase && variantOf != null) {
        error('manifest', e.manifest.file, p, 'must be null for a base asset');
      } else if (!isBase && variantOf == null) {
        error(
          'manifest',
          e.manifest.file,
          p,
          'a ${e.json['variant']} variant needs the file of its base asset',
        );
      } else if (variantOf != null && !assets.containsKey(variantOf)) {
        error(
          'manifest',
          e.manifest.file,
          p,
          '$variantOf is not listed in any manifest',
        );
      } else if (variantOf != null) {
        referenced.add(e.file);
      }
    }
  }

  void _checkAssetEntry(_AssetEntry e) {
    final mf = e.manifest.file;
    final j = e.json;
    final file = e.file;
    final ext = file.split('.').last;
    final kind = j['kind'];
    final expectedKind = (ext == 'png' || ext == 'webp') ? 'image' : 'audio';
    if (kind != expectedKind) {
      error(
        'manifest',
        mf,
        e.path.key('kind'),
        'is "$kind" but $file is a .$ext file ($expectedKind)',
      );
    }
    final top = file.split('/').first;
    final expectedLocale = top == 'shared' ? null : top;
    if (j['locale'] != expectedLocale) {
      error(
        'locale-path',
        mf,
        e.path.key('locale'),
        'must be ${expectedLocale == null ? 'null (locale-neutral, shared/)' : '"$expectedLocale"'} '
            'for $file',
      );
    }
    if (kind == 'image') {
      if (!j.containsKey('mirrorInRtl')) {
        error(
          'manifest',
          mf,
          e.path.key('mirrorInRtl'),
          'required for images (content images are not mirrored by default, '
              'catalog 2.8)',
        );
      }
      for (final k in ['widthPx', 'heightPx']) {
        if (!j.containsKey(k)) {
          error(
            'manifest',
            mf,
            e.path.key(k),
            'required for images (null until filled by --fill-manifests)',
          );
        }
      }
      if (j.containsKey('audioOrigin')) {
        error('manifest', mf, e.path.key('audioOrigin'), 'only for audio');
      }
    } else if (kind == 'audio') {
      if (!j.containsKey('audioOrigin')) {
        error(
          'manifest',
          mf,
          e.path.key('audioOrigin'),
          'required for audio: "recorded" or "tts" (D18)',
        );
      }
      if (j.containsKey('mirrorInRtl')) {
        error('manifest', mf, e.path.key('mirrorInRtl'), 'only for images');
      }
    }
    _checkNaming(e);

    final f = File('${root.path}/$file');
    if (!f.existsSync()) {
      error('asset-missing', mf, e.path.key('file'), '$file does not exist');
      return;
    }
    final bytes = f.readAsBytesSync();
    if (j['bytes'] != null && j['bytes'] != bytes.length) {
      error(
        'asset-meta',
        mf,
        e.path.key('bytes'),
        'is ${j['bytes']} but $file has ${bytes.length} bytes '
            '(run --fill-manifests after changing a file)',
      );
    }
    if (j['sha256'] != null && j['sha256'] != sha256Hex(bytes)) {
      error(
        'asset-meta',
        mf,
        e.path.key('sha256'),
        'does not match the content of $file (a changed asset is a new '
            'file and a new version, docs/17 7.4)',
      );
    }
    if (kind == 'image') {
      final dims = pngSize(bytes);
      if (ext == 'png' && dims == null) {
        error('asset-meta', mf, e.path.key('file'), '$file is not a valid PNG');
      }
      if (dims != null) {
        if (j['widthPx'] != null && j['widthPx'] != dims.width) {
          error(
            'asset-meta',
            mf,
            e.path.key('widthPx'),
            'is ${j['widthPx']} but the PNG is ${dims.width} px wide',
          );
        }
        if (j['heightPx'] != null && j['heightPx'] != dims.height) {
          error(
            'asset-meta',
            mf,
            e.path.key('heightPx'),
            'is ${j['heightPx']} but the PNG is ${dims.height} px high',
          );
        }
        final maxPx = _budget('maxImagePx');
        if (maxPx != null && (dims.width > maxPx || dims.height > maxPx)) {
          error(
            'budget',
            mf,
            e.path.key('file'),
            '$file is ${dims.width} x ${dims.height} px, above the budget '
                'maxImagePx = $maxPx (budgets.json)',
          );
        }
      }
      _checkBudget('maxImageBytes', bytes.length, mf, e.path.key('file'), file);
    } else {
      _checkBudget('maxAudioBytes', bytes.length, mf, e.path.key('file'), file);
    }
  }

  void _checkNaming(_AssetEntry e) {
    final file = e.file;
    final parts = file.split('/');
    final name = parts.last;
    final top = parts.first;
    String? expected;
    if (top == 'shared' && parts[1] == 'images') {
      expected = 'img_';
    } else if (top == 'shared' && parts[1] == 'sounds') {
      expected = 'snd_';
    } else if (top != 'shared' && parts[1] == 'audio') {
      expected = 'aud_${top}_';
    } else {
      error(
        'layout',
        e.manifest.file,
        e.path.key('file'),
        'assets go in shared/images/, shared/sounds/ or <locale>/audio/ '
            '(docs/17 7.1)',
      );
      return;
    }
    if (!name.startsWith(expected)) {
      warn(
        'naming',
        e.manifest.file,
        e.path.key('file'),
        '$name should start with "$expected" (docs/17 6.1)',
      );
    }
  }

  /// Records a reference to an asset file and checks it exists and is in a
  /// manifest. Returns the manifest entry, if any.
  _AssetEntry? _ref(_Use use, {required String kind}) {
    referenced.add(use.file);
    if (!File('${root.path}/${use.file}').existsSync()) {
      error(
        'asset-missing',
        use.doc.file,
        use.path,
        '${use.file} does not exist',
      );
    }
    final entry = assets[use.file];
    if (entry == null) {
      error(
        'manifest-missing',
        use.doc.file,
        use.path,
        '${use.file} is not listed in any manifest (origin and licence '
            'required, NFR-CONT-05)',
      );
      return null;
    }
    if (entry.json['kind'] != kind) {
      error(
        'asset-kind',
        use.doc.file,
        use.path,
        '${use.file} is listed as ${entry.json['kind']}, expected $kind',
      );
    }
    return entry;
  }

  // ---------------------------------------------------------- content sets

  void _checkContentSet(_Doc s) {
    if (!s.valid) return;
    final id = s.json['contentSetId']! as String;
    final version = s.json['version']! as int;
    final status = _status(s);
    final uses = <_Use>[];

    final itemIds = <String>{};
    final items = s.list('items').cast<Map<String, Object?>>();
    for (var i = 0; i < items.length; i++) {
      final item = items[i];
      final p = JsonPath.of(['items', i]);
      final itemId = item['itemId']! as String;
      if (!itemIds.add(itemId)) {
        error('id', s.file, p.key('itemId'), 'duplicate itemId "$itemId"');
      }
      uses.add(_Use(item['image']! as String, s, p.key('image')));
      _ref(uses.last, kind: 'image');
      final sound = item['sound'] as String?;
      if (sound != null) {
        uses.add(_Use(sound, s, p.key('sound')));
        _ref(uses.last, kind: 'audio');
      }
    }
    for (var i = 0; i < items.length; i++) {
      final tags = items[i]['tags']! as Map<String, Object?>;
      final p = JsonPath.of(['items', i, 'tags']);
      final variantOf = tags['variantOf'] as String?;
      if (variantOf != null) {
        if (variantOf == items[i]['itemId']) {
          error(
            'content-set',
            s.file,
            p.key('variantOf'),
            'an item cannot be a variant of itself',
          );
        } else if (!itemIds.contains(variantOf)) {
          error(
            'content-set',
            s.file,
            p.key('variantOf'),
            'unknown itemId "$variantOf"',
          );
        }
        if (tags['variation'] == null) {
          error(
            'content-set',
            s.file,
            p.key('variation'),
            'required when variantOf is set',
          );
        }
      } else if (tags['variation'] != null) {
        error(
          'content-set',
          s.file,
          p.key('variantOf'),
          'required when variation is set',
        );
      }
    }
    final categoryIds = <String>{};
    final categories = s.list('categories').cast<Map<String, Object?>>();
    for (var i = 0; i < categories.length; i++) {
      final p = JsonPath.of(['categories', i]);
      final cid = categories[i]['categoryId']! as String;
      if (!categoryIds.add(cid)) {
        error('id', s.file, p.key('categoryId'), 'duplicate categoryId "$cid"');
      }
      uses.add(_Use(categories[i]['image']! as String, s, p.key('image')));
      _ref(uses.last, kind: 'image');
    }

    // Locale files: one per listed locale, covering every item and category.
    final setLocaleList = s.list('locales').cast<String>();
    final localeDocs = setLocales[id] ?? const {};
    for (var i = 0; i < setLocaleList.length; i++) {
      final loc = setLocaleList[i];
      final ld = localeDocs[loc];
      if (ld == null) {
        error(
          'locale-missing',
          s.file,
          JsonPath.of(['locales', i]),
          'locale "$loc" is listed but $loc/content-sets/$id.json is missing '
              '(NFR-CONT-03)',
        );
        continue;
      }
      if (!ld.valid) continue;
      if (ld.json['version'] != version) {
        error(
          'version',
          ld.file,
          r'$.version',
          'is ${ld.json['version']} but ${s.file} is version $version',
        );
      }
      for (final section in ['items', 'categories']) {
        final known = section == 'items' ? itemIds : categoryIds;
        final entries = ld.map(section);
        for (final k in known) {
          if (!entries.containsKey(k)) {
            error(
              'locale-missing',
              ld.file,
              JsonPath.of([section, k]),
              'missing label for "$k" (every ${section == 'items' ? 'item' : 'category'} '
                  'of ${s.file} needs one)',
            );
          }
        }
        for (final e in entries.entries) {
          final p = JsonPath.of([section, e.key]);
          if (!known.contains(e.key)) {
            error(
              'content-set',
              ld.file,
              p,
              'unknown ${section == 'items' ? 'itemId' : 'categoryId'} "${e.key}"',
            );
          }
          final audio = (e.value! as Map<String, Object?>)['audio'] as String?;
          if (audio != null) {
            _checkLocalePath(ld, p.key('audio'), audio, loc);
            uses.add(_Use(audio, ld, p.key('audio')));
            _ref(uses.last, kind: 'audio');
          }
        }
      }
    }
    for (final loc in localeDocs.keys) {
      if (!setLocaleList.contains(loc)) {
        error(
          'locale-extra',
          localeDocs[loc]!.file,
          r'$.locale',
          '"$loc" is not in the locales of ${s.file}',
        );
      }
    }

    _checkReleaseRules(s, status, uses, what: 'content set');
    _checkBudget(
      'maxContentSetBytes',
      _sumBytes(uses.map((u) => u.file)),
      s.file,
      r'$',
      'content set $id (all files)',
    );
  }

  void _checkOrphanSetLocales() {
    for (final e in setLocales.entries) {
      if (!sets.containsKey(e.key)) {
        for (final d in e.value.values) {
          error(
            'locale-extra',
            d.file,
            r'$.contentSetId',
            'no shared/content-sets/${e.key}.json for this locale file',
          );
        }
      }
    }
  }

  void _checkLocalePath(_Doc d, JsonPath p, String file, String locale) {
    if (!file.startsWith('$locale/')) {
      error(
        'locale-path',
        d.file,
        p,
        '$file is not in the $locale/ folder of this $locale file',
      );
    }
  }

  String _status(_Doc d) => (d.map('review'))['status']! as String;

  /// D18 / NFR-CONT-04: TTS audio only in draft. CLAUDE.md section 7:
  /// placeholders never ship. Approved content needs approver, date and
  /// file hashes.
  void _checkReleaseRules(
    _Doc d,
    String status,
    List<_Use> uses, {
    required String what,
  }) {
    final review = d.map('review');
    if (status == 'approved') {
      for (final k in ['approvedBy', 'date']) {
        if (review[k] == null) {
          error(
            'review',
            d.file,
            JsonPath.of(['review', k]),
            'required when status is "approved" (FR-LIB-07)',
          );
        }
      }
    } else if (review['approvedBy'] != null) {
      warn(
        'review',
        d.file,
        r'$.review.approvedBy',
        'is set but status is "$status"',
      );
    }
    for (final u in uses) {
      final e = assets[u.file];
      if (e == null) continue;
      if (e.isTts && status != 'draft') {
        error(
          'tts-status',
          u.doc.file,
          u.path,
          '${u.file} is text-to-speech audio; TTS is allowed only in draft, '
              'but this $what is "$status" (D18, NFR-CONT-04)',
        );
      }
      if (e.isPlaceholder && status != 'draft') {
        error(
          'placeholder-status',
          u.doc.file,
          u.path,
          '${u.file} is a placeholder; placeholders are allowed only in '
              'draft, but this $what is "$status" (CLAUDE.md section 7)',
        );
      }
      if (status == 'approved' &&
          (e.json['sha256'] == null || e.json['bytes'] == null)) {
        error(
          'manifest-hash',
          e.manifest.file,
          e.path,
          'bytes and sha256 are required for assets of approved content '
              '(run --fill-manifests)',
        );
      }
    }
  }

  int _sumBytes(Iterable<String> files) {
    var total = 0;
    for (final f in files.toSet()) {
      final file = File('${root.path}/$f');
      if (file.existsSync()) total += file.lengthSync();
    }
    return total;
  }

  // ------------------------------------------------------------ activities

  void _checkActivity(_Doc a) {
    // Engine and parameters are checked even if other fields are invalid.
    final engineId = a.json['engineId'];
    EnginePresetInfo? preset;
    var paramsValid = false;
    if (engineId is String) {
      preset = reg.presets[engineId];
      if (preset == null) {
        error(
          'engine',
          a.file,
          r'$.engineId',
          reg.catalogEngineIds.contains(engineId)
              ? '$engineId has no preset with a parameter schema yet (MVP '
                    'engines: ${reg.presets.keys.join(', ')}; docs/14 section 4)'
              : 'unknown engine ID "$engineId" (not in docs/04 4.1)',
        );
      } else {
        final params = a.json['engineParams'];
        if (params is Map<String, Object?>) {
          final violations = reg.schemas.validate(
            preset.paramsSchema,
            params,
            at: JsonPath.root.key('engineParams'),
          );
          for (final v in violations) {
            error('engine-params', a.file, v.path, '${v.message} ($engineId)');
          }
          paramsValid = violations.isEmpty;
        }
        final sv = a.json['schemaVersion'];
        if (sv is int && sv > preset.maxSchemaVersion) {
          error(
            'engine',
            a.file,
            r'$.schemaVersion',
            '$engineId supports schemaVersion <= ${preset.maxSchemaVersion}',
          );
        }
        final id = a.json['activityId'];
        if (id is String && id.split('-').length == 3) {
          final prefix = id.split('-')[1];
          if (prefix != preset.activityPrefix) {
            warn(
              'naming',
              a.file,
              r'$.activityId',
              'activities of $engineId are named ACT-${preset.activityPrefix}-nnnn '
                  '(docs/17 6.1)',
            );
          }
        }
      }
    }
    _checkSkills(a, preset);
    if (!a.valid) return;

    final id = a.json['activityId']! as String;
    final version = a.json['version']! as int;
    final status = _status(a);
    final locales = a.list('locales').cast<String>();
    final uses = <_Use>[];
    final setUses = <_Use>[];

    // Locale files (D17, NFR-CONT-03, NFR-L10N-05, NFR-L10N-10).
    final localeDocs = activityLocales[id] ?? const {};
    for (var i = 0; i < locales.length; i++) {
      final loc = locales[i];
      final ld = localeDocs[loc];
      if (ld == null) {
        error(
          'locale-missing',
          a.file,
          JsonPath.of(['locales', i]),
          'locale "$loc" is listed but $loc/activities/$id.json is missing '
              '(texts and instruction audio per locale, NFR-CONT-03)',
        );
        continue;
      }
      if (!ld.valid) continue;
      if (ld.json['version'] != version) {
        error(
          'version',
          ld.file,
          r'$.version',
          'is ${ld.json['version']} but ${a.file} is version $version',
        );
      }
      final audio = (ld.map('instructions'))['audio']! as String;
      final p = JsonPath.of(['instructions', 'audio']);
      _checkLocalePath(ld, p, audio, loc);
      uses.add(_Use(audio, ld, p));
      _ref(uses.last, kind: 'audio');
    }
    for (final loc in localeDocs.keys) {
      if (!locales.contains(loc)) {
        error(
          'locale-extra',
          localeDocs[loc]!.file,
          r'$.locale',
          '"$loc" is not in the locales of ${a.file} (an activity is offered '
              'only in its listed locales, FR-LIB-08)',
        );
      }
    }

    _checkAdaptation(a);

    // Content set.
    final ref = a.map('contentRef');
    final setId = ref['contentSetId']! as String;
    final set = sets[setId];
    if (set == null) {
      error(
        'content-ref',
        a.file,
        r'$.contentRef.contentSetId',
        'content set $setId does not exist (shared/content-sets/$setId.json)',
      );
    } else if (set.valid) {
      if (ref['contentSetVersion'] != set.json['version']) {
        error(
          'content-ref',
          a.file,
          r'$.contentRef.contentSetVersion',
          'is ${ref['contentSetVersion']} but $setId is version '
              '${set.json['version']}',
        );
      }
      final setLocaleList = set.list('locales').cast<String>();
      for (var i = 0; i < locales.length; i++) {
        if (!setLocaleList.contains(locales[i])) {
          error(
            'content-ref',
            a.file,
            JsonPath.of(['locales', i]),
            'content set $setId has no "${locales[i]}" labels',
          );
        }
      }
      if (status == 'approved' && _status(set) != 'approved') {
        error(
          'review',
          a.file,
          r'$.review.status',
          'an approved activity needs an approved content set; $setId is '
              '"${_status(set)}"',
        );
      }
      if (preset != null && paramsValid) {
        setUses.addAll(_checkEngineContent(a, preset, set, locales));
      }
    }

    _checkReleaseRules(a, status, uses, what: 'activity');
    if (status != 'draft') {
      // Content-set files are reported once per activity, here; the set
      // itself is checked against its own status.
      for (final (flag, code, rule) in [
        ('tts', 'tts-status', 'TTS audio (D18, NFR-CONT-04)'),
        (
          'placeholder',
          'placeholder-status',
          'placeholders (CLAUDE.md section 7)',
        ),
      ]) {
        final hits = {
          for (final u in setUses)
            if (assets[u.file] case final e?
                when flag == 'tts' ? e.isTts : e.isPlaceholder)
              u.file,
        }.toList()..sort();
        if (hits.isNotEmpty) {
          error(
            code,
            a.file,
            r'$.review.status',
            'is "$status" but the activity uses ${hits.length} content-set '
                'file(s) with $rule, allowed only in draft; first: ${hits.first}',
          );
        }
      }
    }
    _checkBudget(
      'maxActivityBytes',
      _sumBytes([...uses, ...setUses].map((u) => u.file)),
      a.file,
      r'$',
      'activity $id (instruction audio and used content)',
    );
  }

  void _checkOrphanActivityLocales() {
    for (final e in activityLocales.entries) {
      if (!activities.containsKey(e.key)) {
        for (final d in e.value.values) {
          error(
            'locale-extra',
            d.file,
            r'$.activityId',
            'no shared/activities/${e.key}.json for this locale file',
          );
        }
      }
    }
  }

  void _checkSkills(_Doc a, EnginePresetInfo? preset) {
    final ts = a.json['targetSkills'];
    if (ts is! Map<String, Object?>) return;
    final primary = ts['primary'];
    if (primary is String) {
      const p = r'$.targetSkills.primary';
      if (!reg.skillIds.contains(primary)) {
        error(
          'skill',
          a.file,
          p,
          '"$primary" is not a skill ID of docs/03-skill-taxonomy.md',
        );
      } else if (preset != null && !preset.eligibleSkills.contains(primary)) {
        error(
          'skill-eligible',
          a.file,
          p,
          '$primary is not eligible for ${preset.engineId} (eligible: '
              '${(preset.eligibleSkills.toList()..sort()).join(', ')}; FR-LIB-03)',
        );
      }
      final domain = a.json['domain'];
      if (domain is String &&
          primary.length >= 3 &&
          reg.domains.contains(domain)) {
        if (!primary.startsWith('$domain.')) {
          error(
            'domain',
            a.file,
            r'$.domain',
            'is $domain but the primary skill $primary is in domain '
                '${primary.substring(0, 3)}',
          );
        }
      }
    }
    final secondary = ts['secondary'];
    if (secondary is List) {
      for (var i = 0; i < secondary.length; i++) {
        final s = secondary[i];
        if (s is! String) continue;
        final p = JsonPath.of(['targetSkills', 'secondary', i]);
        if (!reg.skillIds.contains(s)) {
          error(
            'skill',
            a.file,
            p,
            '"$s" is not a skill ID of docs/03-skill-taxonomy.md',
          );
        } else if (s == primary) {
          error('skill', a.file, p, '$s is already the primary skill');
        }
      }
    }
  }

  void _checkAdaptation(_Doc a) {
    final params = a.map('engineParams');
    final bounds = (a.map('adaptation'))['bounds']! as Map<String, Object?>;
    for (final e in bounds.entries) {
      final p = JsonPath.of(['adaptation', 'bounds', e.key]);
      final range = (e.value! as List).cast<num>();
      final value = params[e.key];
      if (value is! int) {
        error(
          'adaptation',
          a.file,
          p,
          '"${e.key}" is not an integer parameter in engineParams',
        );
        continue;
      }
      if (range[0] > range[1]) {
        error(
          'adaptation',
          a.file,
          p,
          'min ${range[0]} is above max ${range[1]}',
        );
      } else if (value < range[0] || value > range[1]) {
        error(
          'adaptation',
          a.file,
          p,
          'engineParams.${e.key} = $value is outside [${range[0]}, ${range[1]}]',
        );
      }
    }
  }

  /// Engine-specific content requirements. Returns the asset uses of the
  /// selected items (for TTS, placeholder and budget checks).
  List<_Use> _checkEngineContent(
    _Doc a,
    EnginePresetInfo preset,
    _Doc set,
    List<String> locales,
  ) {
    final uses = <_Use>[];
    final params = a.map('engineParams');
    final setId = set.json['contentSetId']! as String;
    final filter = (a.map('contentRef'))['itemTags']! as Map<String, Object?>;
    final items = set.list('items').cast<Map<String, Object?>>().where((item) {
      final tags = item['tags']! as Map<String, Object?>;
      return filter.entries.every((f) => tags[f.key] == f.value);
    }).toList();
    final categories = {
      for (final c in set.list('categories').cast<Map<String, Object?>>())
        c['categoryId']! as String: c,
    };
    final setLocaleDocs = setLocales[setId] ?? const {};
    const tagsPath = r'$.contentRef.itemTags';
    const paramsPath = 'engineParams';

    void need(String param, int count) {
      if (items.length < count) {
        error(
          'capacity',
          a.file,
          JsonPath.of([paramsPath, param]),
          '$param = $count needs at least $count items, but only '
              '${items.length} item(s) of $setId match contentRef.itemTags',
        );
      }
    }

    String? localeAudio(String loc, String section, String key) {
      final d = setLocaleDocs[loc];
      if (d == null || !d.valid) return null;
      final entry = d.map(section)[key] as Map<String, Object?>?;
      return entry?['audio'] as String?;
    }

    // Word audio of every selected item in every activity locale.
    void needWordAudio(String reason) {
      for (final loc in locales) {
        for (final item in items) {
          final itemId = item['itemId']! as String;
          final audio = localeAudio(loc, 'items', itemId);
          if (audio == null) {
            error(
              'engine-content',
              a.file,
              tagsPath,
              'item "$itemId" of $setId has no $loc word audio '
                  '($loc/content-sets/$setId.json), needed for $reason',
            );
          }
        }
      }
    }

    if (items.isEmpty) {
      error(
        'capacity',
        a.file,
        tagsPath,
        'no item of $setId matches the filter',
      );
      return uses;
    }

    // Uses: item pictures, sounds and word audio of the activity locales.
    for (final item in items) {
      final itemId = item['itemId']! as String;
      uses.add(_Use(item['image']! as String, set, r'$.items'));
      final sound = item['sound'] as String?;
      if (sound != null) uses.add(_Use(sound, set, r'$.items'));
      for (final loc in locales) {
        final audio = localeAudio(loc, 'items', itemId);
        if (audio != null) {
          uses.add(
            _Use(
              audio,
              setLocaleDocs[loc]!,
              JsonPath.of(['items', itemId, 'audio']),
            ),
          );
        }
      }
    }

    final auditory = (a.map('prompts'))['auditory']! as Map<String, Object?>;
    if (auditory['itemNameOnFlip'] == true) {
      needWordAudio('prompts.auditory.itemNameOnFlip');
    }

    switch (preset.engineId) {
      case 'ENG.MEMORY_CARDS':
        need('pairCount', params['pairCount']! as int);
        switch (params['pairType']) {
          case 'picture_word':
            needWordAudio('pairType picture_word');
          case 'picture_sound':
            for (final item in items) {
              if (item['sound'] == null) {
                error(
                  'engine-content',
                  a.file,
                  tagsPath,
                  'item "${item['itemId']}" of $setId has no sound, needed '
                      'for pairType picture_sound',
                );
              }
            }
          case 'related':
            warn(
              'engine-content',
              a.file,
              r'$.engineParams.pairType',
              'related pairs need relation tags, which content schema v1 '
                  'does not model yet; not checked',
            );
        }
      case 'ENG.ODD_ONE_OUT':
        need('itemsPerTrial', params['itemsPerTrial']! as int);
        final basis = params['basis']! as String;
        final values = <Object?>{};
        for (final item in items) {
          final v = (item['tags']! as Map<String, Object?>)[basis];
          if (v == null) {
            error(
              'engine-content',
              a.file,
              tagsPath,
              'item "${item['itemId']}" of $setId has no "$basis" tag, '
                  'needed for basis $basis',
            );
          }
          values.add(v);
        }
        if (values.whereType<String>().length < 2) {
          error(
            'engine-content',
            a.file,
            r'$.engineParams.basis',
            'the selected items need at least 2 different "$basis" values '
                'to have an odd one out',
          );
        }
      case 'ENG.MATCH_IDENTICAL':
        need('optionsPerTarget', params['optionsPerTarget']! as int);
        final variations = (params['distractorVariation']! as List)
            .cast<String>();
        if (variations.isNotEmpty) {
          final found = items.any((item) {
            final tags = item['tags']! as Map<String, Object?>;
            return tags['variantOf'] != null &&
                variations.contains(tags['variation']);
          });
          if (!found) {
            error(
              'engine-content',
              a.file,
              r'$.engineParams.distractorVariation',
              'no selected item of $setId is a near-identical variant '
                  '(tags.variantOf + tags.variation in ${variations.join(', ')})',
            );
          }
        }
      case 'ENG.SOUND_PICTURE':
        need('optionsCount', params['optionsCount']! as int);
        switch (params['soundType']) {
          case 'environmental':
            for (final item in items) {
              if (item['sound'] == null) {
                error(
                  'engine-content',
                  a.file,
                  tagsPath,
                  'item "${item['itemId']}" of $setId has no sound, needed '
                      'for soundType environmental',
                );
              }
            }
          case 'spoken_word':
            needWordAudio('soundType spoken_word');
          default:
            warn(
              'engine-content',
              a.file,
              r'$.engineParams.soundType',
              '${params['soundType']} content is locale-specific and not '
                  'modelled in content schema v1; not checked',
            );
        }
      case 'ENG.CATEGORY_SORT':
        need('itemsCount', params['itemsCount']! as int);
        final used = <String>{};
        for (final item in items) {
          final c = (item['tags']! as Map<String, Object?>)['category'];
          if (c is! String) {
            error(
              'engine-content',
              a.file,
              tagsPath,
              'item "${item['itemId']}" of $setId has no "category" tag',
            );
            continue;
          }
          used.add(c);
        }
        final binCount = params['binCount']! as int;
        if (used.length < binCount) {
          error(
            'capacity',
            a.file,
            r'$.engineParams.binCount',
            'binCount = $binCount needs $binCount categories, but the selected '
                'items have ${used.length}',
          );
        }
        for (final c in used) {
          final cat = categories[c];
          if (cat == null) {
            error(
              'engine-content',
              a.file,
              tagsPath,
              'category "$c" has no bin picture in $setId categories',
            );
            continue;
          }
          uses.add(_Use(cat['image']! as String, set, r'$.categories'));
          for (final loc in locales) {
            final audio = localeAudio(loc, 'categories', c);
            if (audio != null) {
              uses.add(
                _Use(
                  audio,
                  setLocaleDocs[loc]!,
                  JsonPath.of(['categories', c, 'audio']),
                ),
              );
            } else if (params['binLabel'] == 'picture_audio') {
              error(
                'engine-content',
                a.file,
                r'$.engineParams.binLabel',
                'category "$c" has no $loc audio in $loc/content-sets/'
                    '$setId.json, needed for binLabel picture_audio',
              );
            }
          }
        }
    }
    return uses;
  }
}

/// Width and height of a PNG file, or null if [bytes] is not a PNG.
({int width, int height})? pngSize(List<int> bytes) {
  const signature = [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a];
  if (bytes.length < 24) return null;
  for (var i = 0; i < 8; i++) {
    if (bytes[i] != signature[i]) return null;
  }
  // IHDR chunk type at 12..15.
  if (String.fromCharCodes(bytes.sublist(12, 16)) != 'IHDR') return null;
  int be(int o) =>
      (bytes[o] << 24) |
      (bytes[o + 1] << 16) |
      (bytes[o + 2] << 8) |
      bytes[o + 3];
  return (width: be(16), height: be(20));
}
