import 'package:flutter_test/flutter_test.dart';
import 'package:qinglong_app/base/app_lifecycle_provider.dart';
import 'package:qinglong_app/base/http/http_cache.dart';
import 'package:qinglong_app/module/others/dependencies/dependency_viewmodel.dart';

void main() {
  group('HttpCache.pruneForMemoryPressure', () {
    tearDown(HttpCache.clearAll);

    test('轻度内存压力只清过期与超出保留上限的 LRU，保留热数据与账号实例', () {
      HttpCache.clearAll();
      final c9 = HttpCache(9);
      final c10 = HttpCache(10);

      c9.set<String>('expired-key', 'x', ttl: const Duration(milliseconds: 1));
      // 放入 120 条有效缓存（LRU 顺序 k0 最旧，k119 最新）
      for (int i = 0; i < 120; i++) {
        c9.set<String>('k$i', 'v$i');
      }
      c10.set<String>('other-account', 'keep');
      Future<void>.delayed(const Duration(milliseconds: 5)).ignore();

      // 直接通过 prune 触发（先人为让 expired-key 过期时间小于当前：等待 5ms 真实时间）
      final stopwatch = Stopwatch()..start();
      while (stopwatch.elapsedMilliseconds < 8) {
        // busy-wait 极短 8ms，确定性跨过 1ms TTL
      }
      final removed = HttpCache.pruneForMemoryPressure(keepEntriesPerAccount: 100);

      expect(removed, greaterThanOrEqualTo(20));
      expect(c9.get<String>('expired-key'), isNull);
      expect(c9.get<String>('k0'), isNull, reason: '最旧条目应先淘汰');
      expect(c9.get<String>('k119'), 'v119', reason: '最新热数据必须保留');
      expect(c10.get<String>('other-account'), 'keep', reason: '其它账号热缓存保留');
      expect(identical(c9, HttpCache(9)), isTrue, reason: '实例不被销毁重建');
    });
  });

  group('AppLifecycleProvider.cleanMemoryForLevel 分级策略', () {
    test('轻度压力：收缩未在屏图片 LRU 并裁剪 HTTP，绝不清全量图片/HTTP 缓存', () {
      int shrinkImage = 0, clearImg = 0, clearLive = 0, pruneHttp = 0;
      int? httpKeep;
      AppLifecycleProvider.cleanMemoryForLevel(
        aggressive: false,
        onClearImages: () => clearImg++,
        onClearLiveImages: () => clearLive++,
        onShrinkImageCache: () => shrinkImage++,
        onPruneHttp: (keep) {
          pruneHttp++;
          httpKeep = keep;
        },
      );
      expect(shrinkImage, 1);
      expect(pruneHttp, 1);
      expect(httpKeep, 100);
      expect(clearImg, 0, reason: '轻度 TRIM 不得清空整个 imageCache');
      expect(clearLive, 0);
    });

    test('COMPLETE 重度压力：清图片与 HTTP 缓存但不清 live 引用；KILL 才清 live 引用', () {
      int clearImg = 0, clearLive = 0, shrink = 0;
      AppLifecycleProvider.cleanMemoryForLevel(
        aggressive: true,
        onClearImages: () => clearImg++,
        onClearLiveImages: () => clearLive++,
        onShrinkImageCache: () => shrink++,
      );
      expect(clearImg, 1);
      expect(shrink, 0);
      expect(clearLive, 0);

      AppLifecycleProvider.cleanMemoryForLevel(
        aggressive: true,
        clearLiveImagesOnKill: true,
        onClearImages: () {},
        onClearLiveImages: () => clearLive++,
        onShrinkImageCache: () {},
      );
      expect(clearLive, 1);
    });
  });

  group('安装轮询超时上限', () {
    test('严格 15 分钟上限，替代旧 450×3s=22.5 分钟', () {
      final t0 = DateTime(2026, 1, 1, 0, 0, 0);
      expect(DependencyViewModel.kMaxInstallPollDuration, const Duration(minutes: 15));
      expect(DependencyViewModel.isInstallPollExpired(t0, t0.add(const Duration(minutes: 14, seconds: 59))), isFalse);
      expect(DependencyViewModel.isInstallPollExpired(t0, t0.add(const Duration(minutes: 15, seconds: 1))), isTrue);
    });
  });
}
