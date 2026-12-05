import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'collapsible_controls133.dart';

/// Explain the layout on the first menu visit for this user on this device.
class MenuLayoutControls142 extends StatefulWidget {
  const MenuLayoutControls142({
    super.key,
    required this.child,
    this.actor = 'local',
    this.isActive = true,
  });
  final Widget child;
  final String actor;
  final bool isActive;

  @override
  State<MenuLayoutControls142> createState() => _MenuLayoutControls142State();
}

class _MenuLayoutControls142State extends State<MenuLayoutControls142> {
  bool? _expanded;
  int _visit = 0;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    if (widget.isActive) _loadVisit();
  }

  @override
  void didUpdateWidget(covariant MenuLayoutControls142 oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.actor != oldWidget.actor ||
        widget.isActive != oldWidget.isActive) {
      _request++;
      _expanded = null;
      _visit++;
      if (widget.isActive) _loadVisit();
    }
  }

  Future<void> _loadVisit() async {
    final request = ++_request;
    final key = 'sko_menu_intro142_${widget.actor}';
    final prefs = await SharedPreferences.getInstance();
    if (!mounted || request != _request || !widget.isActive) return;
    final firstVisit = !(prefs.getBool(key) ?? false);
    setState(() => _expanded = firstVisit);
    if (firstVisit) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && request == _request && widget.isActive) {
          prefs.setBool(key, true);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isActive || _expanded == null) return const SizedBox.shrink();
    return CollapsibleControls133(
      key: ValueKey('${widget.actor}:$_visit:$_expanded'),
      initiallyExpanded: _expanded!,
      explanation: true,
      child: widget.child,
    );
  }
}
