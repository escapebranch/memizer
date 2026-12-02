import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:memizer/features/about/application/update_check.dart';
import 'package:memizer/features/about/domain/app_version.dart';
import 'package:memizer/features/about/domain/update_info.dart';

class _Feed implements UpdateFeed {
  _Feed(this._latest);

  final Future<UpdateInfo> Function() _latest;

  @override
  Future<UpdateInfo> latest() => _latest();
}

void main() {
  group('AppVersion', () {
    test('parses with a leading v and a build suffix', () {
      expect(AppVersion.parse('v1.4.2+7').parts, [1, 4, 2]);
    });

    test('compares part by part, not as text', () {
      expect(AppVersion.parse('1.10.0') > AppVersion.parse('1.9.9'), isTrue);
      expect(AppVersion.parse('1.0.1') > AppVersion.parse('1.0.1'), isFalse);
      expect(AppVersion.parse('2') > AppVersion.parse('1.9'), isTrue);
    });

    test('missing parts count as zero', () {
      expect(AppVersion.parse('1.0'), AppVersion.parse('1.0.0'));
      expect(
        AppVersion.parse('1.0').hashCode,
        AppVersion.parse('1.0.0').hashCode,
      );
    });

    test('rejects what is not a version', () {
      for (final text in ['', 'latest', '1.x', '1..2', '-1.0']) {
        expect(() => AppVersion.parse(text), throwsFormatException);
      }
    });
  });

  group('UpdateInfo', () {
    test('reads a feed', () {
      final info = UpdateInfo.fromJson({
        'version': '1.2.0',
        'url': 'https://example.com/memizer.apk',
        'notes': 'ignored',
      });
      expect(info.version, AppVersion.parse('1.2'));
      expect(info.download.host, 'example.com');
    });

    test('rejects a download that is not https, and other nonsense', () {
      for (final json in [
        {'version': '1.2.0', 'url': 'http://example.com/a.apk'},
        {'version': '1.2.0', 'url': 'javascript:alert(1)'},
        {'version': '1.2.0', 'url': 'https:///a.apk'},
        {'version': 'new', 'url': 'https://example.com/a.apk'},
        {'version': '1.2.0'},
        'not a map',
        null,
      ]) {
        expect(() => UpdateInfo.fromJson(json), throwsFormatException);
      }
    });
  });

  group('UpdateCheck', () {
    ProviderContainer containerWith(Future<UpdateInfo> Function() latest) {
      final container = ProviderContainer(
        overrides: [
          installedVersionProvider.overrideWithValue(AppVersion.parse('1.0.1')),
          updateFeedProvider.overrideWithValue(_Feed(latest)),
        ],
      );
      addTearDown(container.dispose);
      // Providers with no listeners are paused.
      container.listen(updateCheckProvider, (_, _) {});
      return container;
    }

    UpdateInfo release(String version) => UpdateInfo(
      version: AppVersion.parse(version),
      download: Uri.parse('https://example.com/memizer.apk'),
    );

    test('does nothing until asked', () {
      var asked = false;
      final container = containerWith(() async {
        asked = true;
        return release('9.0');
      });

      expect(container.read(updateCheckProvider), isA<UpdateNotChecked>());
      expect(asked, isFalse);
    });

    test('reports a newer release', () async {
      final container = containerWith(() async => release('1.1.0'));
      await container.read(updateCheckProvider.notifier).run();

      final status = container.read(updateCheckProvider);
      expect(status, isA<UpdateAvailable>());
      expect(
        (status as UpdateAvailable).update.version,
        AppVersion.parse('1.1'),
      );
    });

    test('the same or an older release means up to date', () async {
      for (final version in ['1.0.1', '0.9']) {
        final container = containerWith(() async => release(version));
        await container.read(updateCheckProvider.notifier).run();
        expect(container.read(updateCheckProvider), isA<UpToDate>());
      }
    });

    test('a feed that cannot be read is a failed check, not a crash', () async {
      final container = containerWith(
        () async => throw const FormatException('bad feed'),
      );
      await container.read(updateCheckProvider.notifier).run();
      expect(container.read(updateCheckProvider), isA<UpdateCheckFailed>());
    });
  });
}
