import 'package:flex/platform_page_route.dart';
import 'package:flex/home_page.dart';
import 'package:flex/responsive.dart';
import 'package:flex/settings/settings_content.dart';
import 'package:material_ui/material_ui.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  VoidCallback? _unregister;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (isDesktopLayout(context) && Navigator.of(context).canPop()) {
      _unregister ??= HomePage.registerNestedSettings(context);
    }
  }

  @override
  void dispose() {
    _unregister?.call();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!isDesktopLayout(context)) return const SettingsContent();

    final parentNavigator = Navigator.of(context);

    return NavigatorPopHandler(
      onPopWithResult: (result) => _navigatorKey.currentState!.pop(result),
      child: Navigator(
        key: _navigatorKey,
        onGenerateRoute: (settings) => FlexPageRoute(
          settings: settings,
          builder: (_) => SettingsContent(
            onBack: parentNavigator.canPop()
                ? () => parentNavigator.maybePop()
                : null,
          ),
        ),
      ),
    );
  }
}
