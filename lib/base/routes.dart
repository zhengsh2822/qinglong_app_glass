import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qinglong_app/module/config/config_detail_page.dart';
import 'package:qinglong_app/module/config/config_edit_page.dart';
import 'package:qinglong_app/module/dashboard/dashboard_page.dart';
import 'package:qinglong_app/module/dashboard/dashboard_task_result_page.dart';
import 'package:qinglong_app/module/env/add_env_page.dart';
import 'package:qinglong_app/module/env/env_bean.dart';
import 'package:qinglong_app/module/env/env_detail_page.dart';
import 'package:qinglong_app/module/home/home_page.dart';
import 'package:qinglong_app/module/icloud/icloud_file_page.dart';
import 'package:qinglong_app/module/icloud/icloud_page.dart';
import 'package:qinglong_app/module/login/login_page.dart';
import 'package:qinglong_app/module/others/about_page.dart';
import 'package:qinglong_app/module/others/dependencies/add_dependency_page.dart';
import 'package:qinglong_app/module/others/dependencies/dependency_page.dart';
import 'package:qinglong_app/module/others/login_log/login_log_page.dart';
import 'package:qinglong_app/module/others/notify_log/notify_log_page.dart';
import 'package:qinglong_app/module/backup/backup_hub_page.dart';
import 'package:qinglong_app/module/webdav/webdav_page.dart';
import 'package:qinglong_app/module/others/scripts/script_add_page.dart';
import 'package:qinglong_app/module/others/scripts/script_detail_page.dart';
import 'package:qinglong_app/module/others/scripts/script_edit_page.dart';
import 'package:qinglong_app/module/others/scripts/script_page.dart';
import 'package:qinglong_app/module/others/task_log/task_log_page.dart';
import 'package:qinglong_app/module/others/jdck/jdck_page.dart';
import 'package:qinglong_app/module/others/update_password_page.dart';
import 'package:qinglong_app/module/setting_page.dart';
import 'package:qinglong_app/module/subscribe/subscribe_detail_page.dart';
import 'package:qinglong_app/module/subscribe/subscribe_page.dart';
import 'package:qinglong_app/module/task/task_bean.dart';
import 'package:qinglong_app/module/task/task_detail/task_detail_page.dart';
import 'package:qinglong_app/agent/agent_page.dart';
import 'package:qinglong_app/agent/agent_settings_page.dart';
import 'package:qinglong_app/base/ui/app_page_route.dart';
import 'package:qinglong_app/module/others/wallpaper_setting_page.dart';

class Routes {
  static const String routeHomePage = "/home/homepage";
  static const String routeLogin = "/login";
  static const String routeSubscribeList = "/task/subscribeList";
  static const String routeTaskDetail = "/task/detail";
  static const String routeSubscribeDetail = "/task/subscribeDetail";
  static const String routeEnvDetail = "/env/detail";
  static const String routeAddDependency = "/task/dependency";
  static const String routeAddEnv = "/env/add";
  static const String routeConfigEdit = "/config/edit";
  static const String routeConfigDetail = "/config/detail";
  static const String routeLoginLog = "/log/login";
  static const String routeNotifyLog = "/log/notify";
  static const String routeTaskLog = "/log/task";
  static const String routeFileBackup = "/filebackup";
  static const String routeWebDav = "/webdav";
  static const String routeScript = "/script";
  static const String routeScriptDetail = "/script/detail";
  static const String routeScriptUpdate = "/script/update";
  static const String routeScriptAdd = "/script/add";
  static const String routeDependency = "/Dependency";
  static const String routeSetting = "/setting";
  static const String routeUpdatePassword = "/updatePassword";
  static const String routeAbout = "/about";
  static const String routeTheme = "/theme";
  static const String routeICloud = "/icloud";
  static const String routeDashboard = "/dashboard";
  static const String routeDashboardTaskResult = "/dashboard/taskResult";
  static const String routeJdck = "/jdck";

  // AI 助手（同步自测试项目，2026-11-23）
  static const String routeAgent = "/agent";
  static const String routeAgentSettings = "/agent/settings";

  static const String routeIcloudFile = "/icloudfile";

  // 壁纸设置（只有壁纸模式里有入口）
  static const String routeWallpaperSetting = "/wallpaper_setting";

  static Route<dynamic>? generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case routeHomePage:
        return appPageRoute(builder: (context) => const HomePage());
      case routeLogin:
        return appPageRoute(
          builder:
              (context) => LoginPage(
                fromAddNewAccount: (settings.arguments as bool?) ?? false,
              ),
        );
      case routeICloud:
        return appPageRoute(builder: (context) => const IcloudPage());
      case routeSubscribeList:
        return appPageRoute(builder: (context) => const SubscribePage());
      case routeDashboard:
        return appPageRoute(builder: (context) => const DashboardPage());
      case routeDashboardTaskResult:
        return appPageRoute(
          blurred: true,
          builder:
              (context) => DashboardTaskResultPage(
                isSuccess: (settings.arguments as bool?) ?? true,
              ),
        );
      case routeSetting:
        return appPageRoute(builder: (context) => const SettingPage());
      case routeIcloudFile:
        return appPageRoute(builder: (context) => const IcloudFilePage());

      case routeAddDependency:
        return appPageRoute(
          blurred: true,
          builder: (context) => const AddDependencyPage(),
        );
      case routeAddEnv:
        if (settings.arguments != null) {
          return appPageRoute(
            builder:
                (context) => AddEnvPage(envBean: settings.arguments as EnvBean),
          );
        } else {
          return appPageRoute(builder: (context) => const AddEnvPage());
        }
      case routeConfigEdit:
        return appPageRoute(
          blurred: true,
          builder:
              (context) => ConfigEditPage(
                (settings.arguments as Map)["title"],
                (settings.arguments as Map)["content"],
              ),
        );
      case routeConfigDetail:
        return appPageRoute(
          blurred: true,
          builder:
              (context) => ConfigDetailPage(
                bean: (settings.arguments as Map)["bean"],
                content: (settings.arguments as Map)["content"],
              ),
        );
      case routeLoginLog:
        return appPageRoute(
          blurred: true,
          builder: (context) => const LoginLogPage(),
        );
      case routeNotifyLog:
        return appPageRoute(
          blurred: true,
          builder: (context) => const NotifyLogPage(),
        );
      case routeFileBackup:
        return appPageRoute(
          blurred: true,
          builder: (context) => const BackupHubPage(),
        );
      case routeWebDav:
        return appPageRoute(
          blurred: true,
          builder: (context) => const WebDavPage(),
        );
      case routeTaskLog:
        if (settings.arguments != null) {
          return appPageRoute(
            blurred: true,
            builder:
                (context) => TaskLogPage(
                  searchText: (settings.arguments as Map)["search"],
                ),
          );
        } else {
          return appPageRoute(
          blurred: true,
          builder: (context) => TaskLogPage(),
        );
        }
      case routeScript:
        return appPageRoute(
          blurred: true,
          builder: (context) => const ScriptPage(),
        );
      case routeDependency:
        return appPageRoute(builder: (context) => const DependencyPage());
      case routeScriptDetail:
        return appPageRoute(
          blurred: true,
          builder:
              (context) => ScriptDetailPage(
                title: (settings.arguments as Map)["title"],
                path: (settings.arguments as Map)["path"],
              ),
        );
      case routeTaskDetail:
        return appPageRoute(
          blurred: true,
          builder: (context) => TaskDetailPage(settings.arguments as TaskBean),
        );
      case routeSubscribeDetail:
        return appPageRoute(
          blurred: true,
          builder:
              (context) => SubscribeDetailPage(
                settings.arguments as Map<String, dynamic>,
              ),
        );
      case routeEnvDetail:
        return appPageRoute(
          blurred: true,
          builder: (context) => EnvDetailPage(settings.arguments as EnvBean),
        );
      case routeUpdatePassword:
        return appPageRoute(
          builder: (context) => const UpdatePasswordPage(),
        );
      case routeAbout:
        return appPageRoute(builder: (context) => const AboutPage());
      case routeScriptUpdate:
        return appPageRoute(
          blurred: true,
          builder:
              (context) => ScriptEditPage(
                (settings.arguments as Map)["title"],
                (settings.arguments as Map)["path"],
                (settings.arguments as Map)["content"],
              ),
        );
      case routeScriptAdd:
        return appPageRoute(
          blurred: true,
          builder:
              (context) => ScriptAddPage(
                (settings.arguments as Map)["title"],
                (settings.arguments as Map)["path"],
              ),
        );
      case routeJdck:
        return appPageRoute(builder: (context) => const JdckPage());
      case routeAgent:
        // 入口显式传账号槽位，路由内不再猜「当前是哪个账号」
        return appPageRoute(
          blurred: true,
          builder:
              (context) => AgentPage(
                accountIndex:
                    settings.arguments is int
                        ? settings.arguments! as int
                        : null,
              ),
        );
      case routeAgentSettings:
        return appPageRoute(
          blurred: true,
          builder:
              (context) => AgentSettingsPage(
                accountIndex:
                    settings.arguments is int
                        ? settings.arguments! as int
                        : null,
              ),
        );
      case routeWallpaperSetting:
        return appPageRoute(builder: (context) => const WallpaperSettingPage());
    }

    return null;
  }
}
