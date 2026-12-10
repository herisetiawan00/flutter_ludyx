import 'package:flutter_ludyx/flutter_ludyx.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(LudyxBundleManager.debugReset);

  test('callFn removes its return value from the Lua stack', () {
    final ludyx = FlutterLudyx();
    ludyx.state.loadString('''
      function Add(a, b)
        return a + b
      end
    ''');
    ludyx.state.call(0, 0);

    final before = ludyx.state.getTop();
    expect(ludyx.callFn<int>('Add', [2, 3]), 5);
    expect(ludyx.state.getTop(), before);
  });

  test('App.rebuild and Flutter.rebuild call the same host callback', () {
    final ludyx = FlutterLudyx();
    var rebuilds = 0;
    LudyxHelper(ludyx).withFlutterHelper(() => rebuilds++).setup();
    ludyx.state.loadString('''
      function Go()
        App.rebuild()
        Flutter.rebuild()
      end
    ''');
    ludyx.state.call(0, 0);

    ludyx.callFn('Go');
    expect(rebuilds, 2);
  });

  test(
    'a Lua error reported by the host names the script and the line',
    () async {
      await LudyxBundleManager.syncAndLoad(
        config: LudyxBundleAssetConfig(bundlePath: 'conformance'),
      );
      final ludyx = FlutterLudyx()..loadMain('boom.lua');

      expect(
        () => ludyx.callFn('Boom'),
        throwsA(
          predicate<Object>((error) {
            final message = error.toString();
            return message.contains('boom.lua:') &&
                message.contains('attempt to perform arithmetic');
          }),
        ),
      );
    },
  );

  test(
    'conformance smoke script returns a component table and rebuilds',
    () async {
      await LudyxBundleManager.syncAndLoad(
        config: LudyxBundleAssetConfig(bundlePath: 'conformance'),
      );
      final ludyx = FlutterLudyx();
      var rebuilds = 0;
      LudyxHelper(
        ludyx,
      ).withModuleSearcher().withFlutterHelper(() => rebuilds++).setup();
      ludyx.loadMain('smoke.lua');

      expect(ludyx.callFn('GetView', ['home']), {
        'component': 'text',
        'value': 'home',
      });
      expect(rebuilds, 1);
    },
  );
}
