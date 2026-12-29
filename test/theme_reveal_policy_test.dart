import 'package:flutter_test/flutter_test.dart';
import 'package:qinglong_app/utils/theme_reveal_policy.dart';

void main() {
  const int light = 0;
  const int white = 1;
  const int cyber = 3;
  const int wallpaper = 4;

  bool darkSide(int m) => m == cyber || m == wallpaper;

  group('resolveThemeSwitchToggleTarget 布尔外观开关目标解析', () {
    test('空闲浅色点壁纸开关 → 去壁纸模式', () {
      final int target = resolveThemeSwitchToggleTarget(
        isOn: (m) => m == wallpaper,
        onTarget: wallpaper,
        offTarget: cyber,
        displayMode: light,
        sessionActive: false,
        sessionSourceMode: light,
      );
      expect(target, wallpaper);
    });

    test('浅色→壁纸扩散途中再点壁纸开关 → 回来源浅色而非默认关闭目标赛博', () {
      final int target = resolveThemeSwitchToggleTarget(
        isOn: (m) => m == wallpaper,
        onTarget: wallpaper,
        offTarget: cyber,
        displayMode: wallpaper,
        sessionActive: true,
        sessionSourceMode: light,
      );
      expect(target, light);
    });

    test('回收途中（display 已回浅色）再点壁纸开关 → 回到目标壁纸端点继续正向', () {
      final int target = resolveThemeSwitchToggleTarget(
        isOn: (m) => m == wallpaper,
        onTarget: wallpaper,
        offTarget: cyber,
        displayMode: light,
        sessionActive: true,
        sessionSourceMode: light,
      );
      expect(target, wallpaper);
    });

    test('空闲已在壁纸模式点关闭 → 按契约回赛博深色', () {
      final int target = resolveThemeSwitchToggleTarget(
        isOn: (m) => m == wallpaper,
        onTarget: wallpaper,
        offTarget: cyber,
        displayMode: wallpaper,
        sessionActive: false,
        sessionSourceMode: wallpaper,
      );
      expect(target, cyber);
    });

    test('壁纸模式下深色开关显示开：关深色去浅色，连点不闪跳第三目标', () {
      final int target = resolveThemeSwitchToggleTarget(
        isOn: darkSide,
        onTarget: cyber,
        offTarget: light,
        displayMode: wallpaper,
        sessionActive: false,
        sessionSourceMode: wallpaper,
      );
      expect(target, light);
      final int reverse = resolveThemeSwitchToggleTarget(
        isOn: darkSide,
        onTarget: cyber,
        offTarget: light,
        displayMode: light,
        sessionActive: true,
        sessionSourceMode: wallpaper,
      );
      expect(reverse, cyber);
    });

    test('白色主题开关：白→浅→白往返解析正确', () {
      expect(
        resolveThemeSwitchToggleTarget(
          isOn: (m) => m == white,
          onTarget: white,
          offTarget: light,
          displayMode: white,
          sessionActive: false,
          sessionSourceMode: white,
        ),
        light,
      );
      expect(
        resolveThemeSwitchToggleTarget(
          isOn: (m) => m == white,
          onTarget: white,
          offTarget: light,
          displayMode: light,
          sessionActive: true,
          sessionSourceMode: white,
        ),
        white,
      );
    });
  });

  group('classifyRevealActiveTap 端点优先实时打断与 S1 排队', () {
    test('A(壁纸)→B(浅色) 正向中点 A → 立即反向到源端点（非 S1 队列）', () {
      expect(
        classifyRevealActiveTap(
          tappedTarget: wallpaper,
          circleTargetMode: light,
          circleFromMode: wallpaper,
        ),
        RevealActiveTapBranch.reverseEndpoint,
      );
    });

    test('A→B 回收途中点 B → 立即掉头正向到 1（核心：不等回收播完）', () {
      expect(
        classifyRevealActiveTap(
          tappedTarget: light,
          circleTargetMode: light,
          circleFromMode: wallpaper,
        ),
        RevealActiveTapBranch.forwardEndpoint,
      );
    });

    test('A→B 回收途中再点 B（同方向重复点）仍走端点正向', () {
      expect(
        classifyRevealActiveTap(
          tappedTarget: light,
          circleTargetMode: light,
          circleFromMode: wallpaper,
        ),
        RevealActiveTapBranch.forwardEndpoint,
      );
    });

    test('A→B 途中点第三主题 C → 走 S1 队列先回 A 再复用快照接力', () {
      expect(
        classifyRevealActiveTap(
          tappedTarget: cyber,
          circleTargetMode: light,
          circleFromMode: wallpaper,
        ),
        RevealActiveTapBranch.queueS1,
      );
    });
  });

  group('ThemeRevealOwnerRegistry 跨实例防误清', () {
    test('初始无持有者，释放 0 或未知编号无效', () {
      final ThemeRevealOwnerRegistry registry = ThemeRevealOwnerRegistry();
      expect(registry.activeOwner, 0);
      expect(registry.release(0), isFalse);
      expect(registry.release(99), isFalse);
      expect(registry.activeOwner, 0);
    });

    test('旧页面 dispose 不能释放已被新页面接管的全局标记', () {
      final ThemeRevealOwnerRegistry registry = ThemeRevealOwnerRegistry();
      final int oldOwner = registry.acquire();
      final int newOwner = registry.acquire();
      expect(newOwner, isNot(oldOwner));
      expect(registry.release(oldOwner), isFalse);
      expect(registry.activeOwner, newOwner);
      expect(registry.release(newOwner), isTrue);
      expect(registry.activeOwner, 0);
      // 幂等：同一 owner 二次释放无副作用
      expect(registry.release(newOwner), isFalse);
    });

    test('单调递增编号不复用，避免延迟微任务撞上未来新会话', () {
      final ThemeRevealOwnerRegistry registry = ThemeRevealOwnerRegistry();
      final int a = registry.acquire();
      expect(registry.release(a), isTrue);
      final int b = registry.acquire();
      expect(b, greaterThan(a));
      expect(registry.release(a), isFalse);
      expect(registry.activeOwner, b);
    });
  });
}
