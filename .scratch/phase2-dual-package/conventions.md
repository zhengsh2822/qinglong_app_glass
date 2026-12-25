# 阶段 2 实施约定（给所有实施者，包括子代理）

依据：`spec.md`、《合并清单》（实验区根目录 `docs/合并清单.md`，下称「清单」）、各票结论（`../phase1-merge-checklist/research/NN-*.md`，逐文件列了 ① 外壳差异形态、② 主题版一侧必须保留、③ 壁纸版一侧独有、④ 漂移）。清单第 6 节的拍板结果优先于结论文件里的建议。

## 源码位置

- 要改的工程：本仓库（以主题版为底的合并版）。`lib/` 是工作目标。
- 壁纸版参照（只读，绝对不要改）：`../wall_ref/lib/`。对比用 `git -c core.autocrlf=false diff --no-index -U3 -w <本仓库文件> <wall_ref 文件>`。
- 不访问 `F:\mimo`。不做 git 提交（主会话负责）。

## 版本开关

- 只用 `kWallpaperEdition`，来自 `package:qinglong_app/base/edition.dart`。全项目只有这一个文件读 `WALLPAPER_EDITION`，别处不要再写 `bool.fromEnvironment`。
- `kWallpaperEdition == false` 是主题包，行为与合并前的主题版一致；`true` 是壁纸包，行为与合并前的壁纸版一致（除了清单第 6 节已经拍板的可见变化）。
- 分支写法：`kWallpaperEdition ? <壁纸版写法> : <主题版写法>`。它是 `const`，两个分支都会被编译器检查，所以两边都必须能编译。

## 四类文件怎么做（清单第 2 节标了每个文件属于哪一类）

- **取主题版**：不动。
- **取壁纸版**：用 `../wall_ref/lib/` 的同名文件整体替换（先确认它在本仓库里能编译：壁纸版独有的存储键、`CyberColors.cardStroke`、`AppleColors.radiusInput`、`ThemeViewModel.refresh()` 都已经加进来了）。如果这个文件和外壳有关（清单「封装覆盖」不是 `—`），不能整体替换，按「外壳合并」处理。
- **两边合并**：以主题版文件为底，把结论文件 ③「壁纸版一侧独有」逐条移植进来；两边都有的修复都保留。
- **外壳合并**：看清单「决定」一列有没有括号：
  - 「以主题版为底」：保持主题版文件，只在结论文件 ① 列出的外壳位置加 `kWallpaperEdition` 分支，把壁纸版的写法放进壁纸分支。
  - 没有括号（整体取壁纸版写法）：以壁纸版文件为底，把结论文件 ②「主题版一侧必须保留」逐条放回 `!kWallpaperEdition`（即三目的主题版一侧）。

## 各类外壳的统一写法

- **页面路由**：一律调用 `appPageRoute(builder, …)`（`package:qinglong_app/base/ui/app_page_route.dart`），不要直接 new `ContainerPageRoute` 或 `WallpaperPageRoute`。壁纸版写了 `blurSigma: 6, blurTintColor: CyberColors.bg.withValues(alpha: 0.50)` 的调用点，改成 `blurred: true`；其余参数（`settings:`、来源卡片参数 `sourceRect` / `sourceChild` 等）照两版原来的写法传，原来没传的不要加。路由表 `base/routes.dart` 由主会话负责，不用改。
- **卡片展开转场**（`CardTransitionSource`、账号页转场）：这类路由带来源参数，由任务 02 统一处理；页面只管调用。
- **页面背景**：不要再往页面里加 `backgroundColor: Colors.transparent`——壁纸包的页面底色由主题层统一给成透明。主题版写了实色背景的地方（如 `themeColor.codeBgColor()`、`themeColor.bg2Color()`、`appBarBg()`），写成 `kWallpaperEdition ? Colors.transparent : <主题版写法>`。`isCyber ? CyberBackground(scaffold) : scaffold` 这种包法保持不变（`CyberBackground` 在壁纸包里已经是透明的）。
- **卡片**：按位置写 `kWallpaperEdition ? GlassCard(...) : OtherPageCard(...)` 之类，参数各按两版原来的写法。
- **取色**：壁纸分支用壁纸版原来的表达式（多数是 `CyberColors.titleWhite` / `descColor`，这两个在壁纸包里会读壁纸版的自定义字色）；主题分支保持主题版写法（`themeColor.xxx()`）。不要在主题分支里引入写死的 `CyberColors.*`。
- **字重**：主题版有全局字重（`textWeightProvider`）。合并版的 `GlassTextField` 有字重参数 `fontWeight`（类型 `FontWeight?`，同时作用在输入文字和占位提示上），替换输入框时把原来的字重传进去，不要丢。
- **版本专属内容**（仓库地址、分享链接、功能清单、介绍文案）：用 `kWallpaperEdition` 分开，绝不能串。
- **圆角**：清单第 6 节第 4 条已定连续曲率圆角带进主题包，相关的一律用壁纸版的 `ShapeDecoration` + `appCornerBorder` 写法，不用分支。

## 不要碰的东西

- 版本号（`pubspec.yaml` 的 `version`）、`android/`、`ios/`、`.github/`、`build_apk.ps1`。
- `lib/base/edition.dart`、`lib/base/theme.dart`、`lib/base/app_colors.dart`、`lib/base/sp_const.dart`、`lib/main.dart`、`lib/base/routes.dart`、`lib/base/ui/app_page_route.dart`——这些由主会话改。发现它们有问题就报告，不要自己改。
- 不删除文件，不重命名类，不做清单以外的「顺手重构」。

## 验证

- Flutter 用 `F:\flutter_3.50.3\flutter\bin\flutter.bat`（PATH 上是旧版）。跑静态检查：`F:/flutter_3.50.3/flutter/bin/flutter.bat analyze`。你负责的文件必须 0 问题；别的文件若有报错（可能是别的实施者正在改），记下来报告，不要去修。
- 不要跑 `flutter build`、`flutter test`、`gradle`（主会话统一跑，避免编译工具抢占用）。
- 换行：本仓库是 LF。写文件的工具在 Windows 上可能写出 CRLF，改完用 Python 以二进制方式检查你动过的文件并转回 LF。
- 每个文件改完前对照结论文件的 ②③ 清单过一遍，确认没有漏项。

## 报告

完成后只报告：改了哪些文件（每个一行：做了什么）、没查清或拿不准的点、`flutter analyze` 的结果、需要主会话处理的事。不要贴整段代码。

## 写法示例

```dart
// 取色：壁纸分支用壁纸版原来的表达式，主题分支保持主题版写法
color: kWallpaperEdition ? CyberColors.titleWhite : themeColor.titleColor(),

// 卡片：两边的参数各按两版原来的写法
padding: …,
child: kWallpaperEdition ? GlassCard(…) : OtherPageCard(…),

// 主题版写了实色背景的地方
backgroundColor: kWallpaperEdition ? Colors.transparent : themeColor.bg2Color(),

// 页面里直接构造路由的地方：两版都改成统一出口；壁纸版原来带 blurSigma 的加 blurred: true
Navigator.of(context).push(
  appPageRoute(builder: (context) => const SomePage(), blurred: true),
);

// 整段语句不同
if (kWallpaperEdition) {
  // 壁纸版写法
} else {
  // 主题版写法
}
```

## 怎么做最省事（token 预算紧，照这个来）

- 你会拿到一份「逐文件简报」（清单的决定 + 研究结论原文 + 和壁纸版的差异）。**不要再去通读研究文件、清单或整个工程**；简报里差异太长被截断时，按简报给的命令自己看那一段。
- 决定是「外壳合并」且不带括号（以壁纸版为底）：先把 `../wall_ref/lib` 的同名文件整份复制过来（复制后把 CRLF 转成 LF），再按研究 ② 把主题版必须保留的点逐条放回 `!kWallpaperEdition` 一侧。去主题版文件里只找这几处（`git show HEAD:<路径> | grep -n 关键字`），差异只当索引，不必通读。
- 决定带「以主题版为底」或者是「两边合并」：不要复制，在现在的文件上按研究 ①③ 和差异逐处改。
- 研究 ④ 的漂移（和外壳无关）：两边都要有的修复直接并成一份代码，不分包；参数不一样时按清单第 6、7 节的取舍。
- 每个文件用一个 Python 补丁脚本一次改完：每段旧文本先核对出现次数，对不上就整份不写。不要几十次小步的 Edit。
- 要看文件内容时用 Read 的 `offset` / `limit` 只读要改的那一段，不要整份读大文件。
