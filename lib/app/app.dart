import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../application/auth/auth_controller.dart';
import '../domain/repositories/event_feature_repository.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import '../shared_ui/constants/app_strings.dart';
import '../shared_ui/theme/app_theme.dart';
import 'app_dependencies.dart';
import 'app_router.dart';

class VietLineageApp extends StatefulWidget {
  const VietLineageApp({super.key});
  @override
  State<VietLineageApp> createState() => _VietLineageAppState();
}

class _VietLineageAppState extends State<VietLineageApp> {
  late final AppDependencies dependencies;
  late final GoRouter router;

  @override
  void initState() {
    super.initState();
    dependencies = AppDependencies();
    router = createRouter(dependencies);
    dependencies.auth.restore();
  }

  @override
  void dispose() {
    router.dispose();
    dependencies.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthController>.value(
              value: dependencies.auth),
          Provider<EventFeatureRepository>.value(
              value: dependencies.eventFeatures)
        ],
        child: MaterialApp.router(
            title: AppStrings.appName,
            debugShowCheckedModeBanner: false,
            theme: appTheme(),
            routerConfig: router,
            builder: (_, child) => GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  excludeFromSemantics: true,
                  onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
                  child: child,
                ),
            locale: const Locale('vi'),
            supportedLocales: const [Locale('vi'), Locale('en')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates),
      );
}
