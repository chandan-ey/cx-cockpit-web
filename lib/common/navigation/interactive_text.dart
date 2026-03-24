import 'package:crm_admin_portal/theme/theme.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:universal_html/html.dart' as html;

class InteractiveNavItem extends MouseRegion {
  static final appContainer =
      html.window.document.querySelectorAll('flt-glass-pane')[0];

  InteractiveNavItem(
      {super.key,
      required Widget child,
      required String text,
      required String routeName,
      required bool selected})
      : super(
          onHover: (PointerHoverEvent evt) {
            appContainer.style.cursor = 'pointer';
          },
          onExit: (PointerExitEvent evt) {
            appContainer.style.cursor = 'default';
          },
          child: InteractiveText(
            text: text,
            routeName: routeName,
            selected: selected,
          ),
        );
}

class InteractiveText extends StatefulWidget {
  final String text;
  final String routeName;
  final bool selected;

  const InteractiveText({
    super.key,
    required this.text,
    required this.routeName,
    required this.selected,
  });

  @override
  InteractiveTextState createState() => InteractiveTextState();
}

class InteractiveTextState extends State<InteractiveText> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onHover: (_) => _hovered(true),
      onExit: (_) => _hovered(false),
      child: Container(
        padding: const EdgeInsets.all(3.0),
        decoration: BoxDecoration(
          border: _hovering || widget.selected
              ? const Border(
                  bottom: BorderSide(
                    width: 1.5,
                    color: Colors.white,
                  ),
                )
              : Border(
                  bottom: BorderSide(
                    width: 1.5,
                    color: SiteTheme.primaryBtnColor,
                  ),
                ),
        ),
        child: Text(
          widget.text,
          style: _hovering
              ? const TextStyle(fontSize: 14.0).copyWith(
                  color: Colors.white,
                )
              : (widget.selected)
                  ? const TextStyle(fontSize: 14.0).copyWith(
                      color: Colors.white,
                    )
                  : const TextStyle(
                      fontSize: 14.0,
                      color: Colors.white,
                    ),
        ),
      ),
    );
  }

  _hovered(bool hovered) {
    setState(() {
      _hovering = hovered;
    });
  }
}
