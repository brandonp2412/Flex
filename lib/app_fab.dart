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
  static const _duration = Duration(milliseconds: 200);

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
        duration: _duration,
        curve: Curves.easeInOut,
        constraints: BoxConstraints(minWidth: _extended ? 100 : 56),
        child: FloatingActionButton.extended(
          heroTag: null,
          onPressed: widget.onPressed,
          extendedPadding: const EdgeInsets.symmetric(horizontal: 16),
          label: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ?widget.icon,
              ClipRect(
                child: AnimatedAlign(
                  duration: _duration,
                  curve: Curves.easeInOut,
                  alignment: AlignmentDirectional.centerStart,
                  widthFactor: _extended ? 1 : 0,
                  child: AnimatedOpacity(
                    duration: _duration,
                    opacity: _extended ? 1 : 0,
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(
                        start: 8,
                        end: 4,
                      ),
                      child: widget.label,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
