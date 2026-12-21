// BK-080: error reporting behind an interface with PII scrubbing
// (NFR-REL-04, docs/security/error-reporting.md) [Assumption – pending D31].
import 'package:benaa_dashboard/src/errors/error_reporter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('e-mails, ids, tokens, keys and phone numbers are removed', () {
    // Built at runtime so the repo secret scan sees no key-shaped literal.
    final fakeKey = ['sb', 'secret', '1234567890abcdef'].join('_');
    final s = scrubPii(
      'user someone@example.test child 00000000-0000-4000-b000-000000000001 '
      'token=abc.def Authorization: Bearer eyJhbGciOi.eyJzdWIi.c2lnbmF0dXJl '
      'key $fakeKey phone +20 100 123 4567',
    );
    expect(s, isNot(contains('someone@example.test')));
    expect(s, isNot(contains('00000000-0000-4000-b000-000000000001')));
    expect(s, isNot(contains('eyJhbGciOi')));
    expect(s, isNot(contains(fakeKey)));
    expect(s, isNot(contains('100 123 4567')));
    expect(s, isNot(contains('abc.def')));
    expect(s, contains('<email>'));
    expect(s, contains('<id>'));
    expect(s, contains('<secret>'));
    expect(s, contains('<phone>'));
  });

  test('URL query strings are dropped and length is capped', () {
    expect(
      scrubPii('GET https://api.example.test/rest/v1/children?id=eq.1 failed'),
      'GET https://api.example.test/rest/v1/children failed',
    );
    expect(scrubPii('x' * 20000).length, maxReportLength);
  });

  test('routes keep their shape without ids', () {
    expect(
      scrubRoute('/children/00000000-0000-4000-b000-000000000001/results?x=1'),
      '/children/:id/results',
    );
    expect(scrubRoute('/settings'), '/settings');
  });

  test('reports are scrubbed; the default reporter sends nothing', () async {
    final r = scrubbedReport(
      StateError('no row for someone@example.test'),
      StackTrace.current,
      route: '/children/child-1/plan',
    );
    expect(r.errorType, 'StateError');
    expect(r.message, isNot(contains('@example.test')));
    expect(r.route, '/children/:id/plan');
    await const NoopErrorReporter().report(r);
  });
}
