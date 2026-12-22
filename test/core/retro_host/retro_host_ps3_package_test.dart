import 'dart:io';

import 'package:anyps5_desktop/core/release_signing.dart';
import 'package:anyps5_desktop/core/retro_host/retro_host_release.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../../support/fixtures.dart';
import '../../support/retro_host_release_fixture.dart';

/// The PS3 package beside the host and LRPS2 packages, against the release in
/// test/fixtures/retro_host_release_ps3 ([retroHostPs3Fixture]). What every core package has in
/// common is tested with LRPS2 in retro_host_core_package_test.dart.
void main() {
  const lrps2 = RetroHostCorePackage.lrps2;
  const ps3 = RetroHostCorePackage.ps3;
  const systems = [RetroHostSystem.windowsX64, RetroHostSystem.linuxX64, RetroHostSystem.macosArm64];
  final keys = retroHostFixtureKeys();
  late Directory temp;
  setUp(() => temp = temporaryFolder('retro_host_ps3_package'));
  tearDown(() => temp.deleteSync(recursive: true));
  Directory installed() => Directory(p.join(temp.path, 'host'));
  String inHost(String name) => p.joinAll([installed().path, ...name.split('/')]);

  test("the recorded release is the packer's, signed, with each system's PS3 package", () {
    final sums = File(p.join(retroHostPs3Fixture, ReleaseSigning.sumsName)).readAsBytesSync();
    final listed = ReleaseSigning.parseSums(sums).keys.toSet();
    for (final system in systems) {
      final stem = 'anyps5-retro-host-1.3.0-${system.name}-ps3';
      expect(listed, containsAll(['$stem.zip', '$stem.files']));
      final package = RetroHostRelease.parseFileList(
        File(p.join(retroHostPs3Fixture, '$stem.files')).readAsBytesSync(),
      );
      expect(package.keys.toSet(), {
        'SOURCE-ps3.txt',
        'licenses/ps3-GPL-2.0-only.txt',
        system.ps3Core,
        if (system == RetroHostSystem.macosArm64) ...['libMoltenVK.dylib', 'licenses/ps3-moltenvk-Apache-2.0.txt'],
      });
    }
    expect(
      File(p.join(retroHostPs3Fixture, ReleaseSigning.signatureName)).readAsStringSync(),
      '${retroHostFixtureKey().signatureLine(sums)}\n',
    );
  });

  for (final system in systems) {
    test('${system.name}: offered, added, checked before every start, and removed, apart from LRPS2', () async {
      Future<RetroHostChecked> check() => RetroHostRelease.checkBeforeStart(installed(), keys: keys, system: system);
      await installRetroHostFixture(installed(), system: system, ps3: true, addPs2: true, addPs3: false);
      expect(RetroHostRelease.offeredCores(installed(), system: system), {lrps2, ps3});
      expect(RetroHostRelease.installedCores(installed(), system: system), {lrps2});
      expect(RetroHostRelease.installedHasCore(installed(), ps3, system: system), isFalse);
      var checked = await check();
      expect((checked.ps2Core, checked.ps3Core), (inHost(system.ps2Core), null));
      expect(checked.cores, {inHost(system.core), inHost(system.ps2Core)});
      checked.release();

      await RetroHostRelease.addCore(Directory(retroHostPs3Fixture), installed(), ps3, keys: keys, system: system);
      expect(RetroHostRelease.installedHasCore(installed(), ps3, system: system), isTrue);
      checked = await check();
      expect(checked.ps3Core, inHost(system.ps3Core));
      expect(checked.cores, contains(inHost(system.ps3Core)));
      checked.release();

      File(inHost(system.ps3Core)).writeAsStringSync('changed');
      await expectLater(
        check(),
        throwsA(isA<RetroHostReleaseFailure>().having((error) => error.file, 'file', system.ps3Core)),
      );

      RetroHostRelease.removeCore(installed(), ps3, keys: keys, system: system);
      expect(File(inHost(system.ps3Core)).existsSync(), isFalse);
      expect(RetroHostRelease.installedCores(installed(), system: system), {lrps2}, reason: 'LRPS2 stays');
      (await check()).release();
    });
  }

  test('the release with LRPS2 alone offers no PS3 package', () async {
    const system = RetroHostSystem.windowsX64;
    await installRetroHostFixture(installed(), system: system, ps2: true);
    expect(RetroHostRelease.offeredCores(installed(), system: system), {lrps2});
  });
}
