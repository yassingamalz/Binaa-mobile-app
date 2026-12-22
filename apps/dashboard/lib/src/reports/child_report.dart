/// Printable progress report of one child (BK-088, FR-RP-02, FR-RP-05).
///
/// Built on the W07 data (BK-072): per skill (primary and secondary apart,
/// place and source apart, without help and with help as two values, no
/// total across skills: FR-RA-04 – FR-RA-06), the goals of the plan with
/// their criteria state, the recommendations released to the family (D26),
/// the non-diagnostic notice (FR-RA-09), the date and the author.
///
/// [childReportHtml] renders the same content as a standalone HTML page
/// (RTL for Arabic) that the browser prints or saves as PDF. Colours come
/// from the design tokens, never literals.
library;

import 'package:binaa_core_models/binaa_core_models.dart';
import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:binaa_l10n/taxonomy_names.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../backend/backend.dart';
import '../widgets/common.dart';
import '../widgets/labels.dart';

/// Everything the printable report shows.
@immutable
class ChildReportData {
  const ChildReportData({
    required this.childName,
    required this.author,
    required this.generatedAt,
    required this.results,
    required this.recommendations,
  });

  final String childName;
  final String author;
  final DateTime generatedAt;
  final ChildResults results;

  /// Active (not revoked) released recommendations, newest first.
  final List<ReleaseInfo> recommendations;

  /// Builds the report data from the W07 results and the releases.
  static ChildReportData from({
    required String childName,
    required String author,
    required DateTime generatedAt,
    required ChildResults results,
    required List<ReleaseInfo> releases,
  }) => ChildReportData(
    childName: childName,
    author: author,
    generatedAt: generatedAt,
    results: results,
    recommendations: [
      for (final r in releases)
        if (r.active && r.kind == ReleaseKind.recommendation) r,
    ]..sort((a, b) => b.releasedAt.compareTo(a.releasedAt)),
  );
}

String _sourceLabel(AppLocalizations l, ResultSource s) => switch (s) {
  ResultSource.game => l.dashSourceGame,
  ResultSource.parentReport => l.dashSourceParentReport,
  ResultSource.specialistObservation => l.dashSourceObservation,
};

/// Cells of one per-skill row, as printed (values, never colour only).
List<String> reportSkillCells(AppLocalizations l, SkillResultRow r) {
  String countPct(int count, int? pct) =>
      pct == null ? '$count' : l.dashCountPct('$count', '$pct');
  return [
    skillName(l, r.skillId),
    r.role == SkillRole.primary ? l.dashRolePrimary : l.dashRoleSecondary,
    contextLabel(l, r.context),
    _sourceLabel(l, r.source),
    '${r.daysPractised}',
    r.trials == 0 ? '–' : '${r.trials}',
    r.trials == 0 ? '–' : countPct(r.correctIndependent, r.independentPct),
    r.trials == 0 ? '–' : countPct(r.correctAssisted, r.assistedPct),
  ];
}

List<String> reportSkillHeader(AppLocalizations l) => [
  l.dashColSkill,
  l.dashColRole,
  l.dashColContext,
  l.dashColSource,
  l.dashColDays,
  l.dashColTrials,
  l.dashColIndependent,
  l.dashColAssisted,
];

String reportGoalState(AppLocalizations l, GoalProgress g) => !g.criteriaSet
    ? l.dashCriteriaNotSet
    : (g.met ?? false)
    ? l.dashGoalCriteriaMet
    : l.dashGoalCriteriaNotYet;

/// "12 Mar 2027" with western digits.
String reportDay(String languageCode, DateTime d) =>
    westernDigits(DateFormat.yMMMd(languageCode).format(d.toLocal()));

String _esc(String s) => s
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');

String _css(Color c) =>
    'rgb(${(c.r * 255).round()}, ${(c.g * 255).round()}, ${(c.b * 255).round()})';

/// The report as a standalone HTML page for print / PDF.
String childReportHtml(
  ChildReportData d,
  AppLocalizations l, {
  required String languageCode,
  required BinaaTokens tokens,
}) {
  final rtl = languageCode == 'ar';
  final r = d.results;
  final b = StringBuffer()
    ..write(
      '<!DOCTYPE html><html lang="$languageCode" dir="${rtl ? 'rtl' : 'ltr'}">',
    )
    ..write(
      '<head><meta charset="utf-8"><title>${_esc(l.dashReportTitle)}</title><style>',
    )
    ..write('body{font-family:"Noto Sans Arabic","Noto Sans",Arial,sans-serif;')
    ..write('color:${_css(tokens.ink)};margin:24px;line-height:1.5}')
    ..write('h1{color:${_css(tokens.primary)};font-size:22px;margin:0 0 4px}')
    ..write(
      'h2{font-size:16px;margin:20px 0 6px;color:${_css(tokens.primary)}}',
    )
    ..write('.muted{color:${_css(tokens.inkMuted)};font-size:14px}')
    ..write(
      '.notice{border:1px solid ${_css(tokens.outline)};padding:8px;margin:12px 0}',
    )
    ..write('table{border-collapse:collapse;width:100%;font-size:14px}')
    ..write(
      'th,td{border:1px solid ${_css(tokens.outline)};padding:4px 6px;text-align:start}',
    )
    ..write('footer{margin-top:24px}')
    ..write('@media print{body{margin:12mm}}')
    ..write('</style></head><body>')
    ..write('<h1>${_esc(l.dashReportTitle)}</h1>')
    ..write('<div>${_esc(l.dashReportChildLine(d.childName))}</div>')
    ..write(
      '<div>${_esc(l.dashReportPeriodLine(reportDay(languageCode, r.from), reportDay(languageCode, r.to)))}</div>',
    )
    ..write(
      '<div class="muted">${_esc(l.dashReportGeneratedLine(reportDay(languageCode, d.generatedAt), d.author))}</div>',
    )
    ..write('<p class="notice" id="notice">${_esc(l.dashResultsNotice)}</p>')
    ..write('<h2>${_esc(l.dashReportSkills)}</h2>')
    ..write('<p class="muted">${_esc(l.dashReportNoOverall)}</p>');
  if (r.skills.isEmpty) {
    b.write('<p>${_esc(l.dashResultsEmpty)}</p>');
  } else {
    b.write('<table id="skills"><thead><tr>');
    for (final h in reportSkillHeader(l)) {
      b.write('<th>${_esc(h)}</th>');
    }
    b.write('</tr></thead><tbody>');
    for (final row in r.skills) {
      b.write('<tr>');
      for (final c in reportSkillCells(l, row)) {
        b.write('<td>${_esc(c)}</td>');
      }
      b.write('</tr>');
    }
    b.write('</tbody></table>');
  }
  b.write('<h2>${_esc(l.dashReportGoals)}</h2>');
  if (r.goals.isEmpty) {
    b.write('<p>${_esc(l.dashResultsEmpty)}</p>');
  } else {
    b.write('<ul id="goals">');
    for (final g in r.goals) {
      b.write(
        '<li><b>${_esc(skillName(l, g.goal.skillId))}</b> · ${_esc(reportGoalState(l, g))}'
        '${g.goal.clinicalText.isEmpty ? '' : ' — ${_esc(g.goal.clinicalText)}'}</li>',
      );
    }
    b.write('</ul>');
  }
  b.write('<h2>${_esc(l.dashReportRecommendations)}</h2>');
  if (d.recommendations.isEmpty) {
    b.write('<p>${_esc(l.dashReportNoRecommendations)}</p>');
  } else {
    b.write('<ul id="recommendations">');
    for (final rec in d.recommendations) {
      b.write(
        '<li>${_esc(rec.text.of(languageCode))} '
        '<span class="muted">(${_esc(reportDay(languageCode, rec.releasedAt))})</span></li>',
      );
    }
    b.write('</ul>');
  }
  b.write(
    '<footer class="muted">${_esc(l.dashReportFooter)}</footer></body></html>',
  );
  return b.toString();
}
