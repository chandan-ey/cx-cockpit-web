import 'package:crm_admin_portal/common/navigation/interactive_text.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class NavigationItem extends StatelessWidget {
  final String title;
  final String routeName;
  final bool selected;
  final Function onHighlight;

  const NavigationItem({
    super.key,
    required this.title,
    required this.routeName,
    required this.selected,
    required this.onHighlight,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        context.go(routeName);
        onHighlight(routeName);
      },
      child: Padding(
        padding: const EdgeInsets.only(left: 18.0),
        child: InteractiveNavItem(
          text: title,
          routeName: routeName,
          selected: selected,
          child: Container(),
        ),
      ),
    );
  }
}
