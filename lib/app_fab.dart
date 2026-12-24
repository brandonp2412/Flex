import 'package:flex/bottom_nav.dart';
import 'package:flex/responsive.dart';
import 'package:material_ui/material_ui.dart';

double appFabBottomPadding(BuildContext context) {
  final resizeForKeyboard =
      Scaffold.maybeOf(context)?.widget.resizeToAvoidBottomInset ?? true;
  return isDesktopLayout(context) ||
          (resizeForKeyboard && MediaQuery.viewInsetsOf(context).bottom > 0)
      ? 16
      : bottomNavHeight;
}

class AppFab extends StatefulWidget {
  final VoidCallback onPressed;
  final Widget label;
  final ScrollController? scroll;
  final Widget? icon;
  final double? bottomPadding;

  const AppFab({
    super.key,
    required this.onPressed,
    required this.label,
    required this.icon,
    this.scroll,
    this.bottomPadding,
  });

  @override
  State<AppFab> createState() => _AppFabState();
}

class _AppFabState extends State<AppFab> {
  bool _extended = true;

  @override
  void initState() {
    super.initState();
    widget.scroll?.addListener(_onScroll);
  }

  @override
  void didUpdateWidget(AppFab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scroll == widget.scroll) return;
    oldWidget.scroll?.removeListener(_onScroll);
    widget.scroll?.addListener(_onScroll);
    _extended = true;
  }

  @override
  void dispose() {
    widget.scroll?.removeListener(_onScroll);
    super.dispose();
  }

  void _onScroll() {
    final scroll = widget.scroll;
    if (scroll == null || !scroll.hasClients) return;
    final extended = scroll.position.pixels <= scroll.position.minScrollExtent;
    if (_extended != extended) setState(() => _extended = extended);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: widget.bottomPadding ?? appFabBottomPadding(context),
      ),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        width: _extended ? 100 : 56,
        height: 56,
        child: FloatingActionButton.extended(
          heroTag: null,
          onPressed: widget.onPressed,
          isExtended: _extended,
          label: AnimatedOpacity(
            duration: const Duration(milliseconds: 200),
            opacity: _extended ? 1.0 : 0.0,
            child: widget.label,
          ),
          icon: widget.icon,
        ),
      ),
    );
  }
}
