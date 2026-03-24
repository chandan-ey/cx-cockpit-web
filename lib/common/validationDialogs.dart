import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:universal_html/html.dart' as html;

import '../theme/theme.dart';

class ValidationDialog extends StatefulWidget {
  final String type;
  final String text;
  final String desc;
  final bool isBranding;
  final bool isRefresh;
  final route;

  const ValidationDialog(
      {super.key,
      required this.type,
      required this.text,
      required this.desc,
      this.isBranding = false,
      this.isRefresh = false,
      required this.route});

  @override
  State<ValidationDialog> createState() => _ValidationDialogState();
}

class _ValidationDialogState extends State<ValidationDialog> {
  String type = '';
  String text = '';
  String desc = '';
  String route = '';
  String imagePath = '';

  @override
  void initState() {
    super.initState();
    setState(() {
      type = widget.type;
      text = widget.text;
      desc = widget.desc;
      route = widget.route;
    });
    setProperties();
  }

  setProperties() {
    if (type == 'success') {
      setState(() {
        imagePath = 'images/tick_circle_green.png';
      });
    } else if (type == 'error') {
      setState(() {
        imagePath = 'images/error_icon_dialog.png';
      });
    } else if (type == 'maintenance') {
      setState(() {
        imagePath = 'images/server_down.png';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.only(bottom: 20, top: 5),
            child: Image.asset(imagePath),
          ),
          Text(
            text,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w400,
              color: Colors.black,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(
            height: 10,
          ),
          Text(
            desc,
            style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w400,
                color: Color(0xff9FA1A4)),
            textAlign: TextAlign.center,
          ),
          const SizedBox(
            height: 10,
          ),
          ElevatedButton(
            onPressed: () async {
              if (route != '') {
                if (widget.isRefresh) {
                  html.window.location.reload();
                } else {
                  context.go(route);
                }
              } else {
                Navigator.pop(context);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: SiteTheme.primaryBtnColor,
              side: BorderSide(
                color: SiteTheme.primaryBtnColor,
                width: 1,
              ),
            ),
            child: const Text(
              'Close',
              style: TextStyle(
                fontSize: 18,
                color: Colors.white,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class CustomValidationDialog extends StatefulWidget {
  final String type;
  final String text;
  final String desc;
  final route;
  final String? routeType;
  final VoidCallback? onPressed; // from dart:ui

  const CustomValidationDialog(
      {super.key,
      required this.type,
      required this.text,
      required this.desc,
      required this.onPressed,
      required this.route,
      this.routeType = ''});

  @override
  State<CustomValidationDialog> createState() =>
      _ChandanValidationDialogState();
}

class _ChandanValidationDialogState extends State<CustomValidationDialog> {
  String type = '';
  String text = '';
  String desc = '';
  var route;
  String imagePath = '';

  @override
  void initState() {
    super.initState();
    setState(() {
      type = widget.type;
      text = widget.text;
      desc = widget.desc;
      route = widget.route;
    });
    setProperties();
  }

  setProperties() {
    if (type == 'success') {
      setState(() {
        imagePath = 'images/tick_circle_green.png';
      });
    } else if (type == 'error') {
      setState(() {
        imagePath = 'images/error_icon_dialog.png';
      });
    } else if (type == 'maintenance') {
      setState(() {
        imagePath = 'images/server_down.png';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.only(bottom: 20, top: 10),
            child: Image.asset(imagePath),
          ),
          Text(
            text,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w400,
              color: Colors.black,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(
            height: 10,
          ),
          Text(
            desc,
            style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w400,
                color: Color(0xff9FA1A4)),
            textAlign: TextAlign.center,
          ),
          TextButton(
            onPressed: widget.onPressed,
            child: Image.asset('images/dialog_next_arrow_red.png'),
          ),
        ],
      ),
    );
  }
}
