import 'dart:convert';

import 'package:crm_admin_portal/common/common_helpers.dart';
import 'package:crm_admin_portal/theme/theme.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:web/web.dart' as web;

import '../../core/injection_container.dart';
import '../../login/services/loginService.dart';
import '../../siteConfig/siteConfig.dart';
import '../services/webStorage.dart';
import 'navigation.dart';

// ignore: must_be_immutable
class ShreeAppBar extends StatefulWidget implements PreferredSizeWidget {
  final String title;
  final double titleSize;
  final bool notifications = false;
  Stream? stream;
  ShreeAppBar({
    super.key,
    this.stream,
    required this.title,
    this.titleSize = 14.0,
  });
  @override
  State<ShreeAppBar> createState() => _ShreeAppBarState();
  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 20.0);
}

class _ShreeAppBarState extends State<ShreeAppBar> with WidgetsBindingObserver {
  final LoginServices _loginService = LoginServices(sl<WebStorage>());
  final CommonHelpers commonHelpers = CommonHelpers();
  WebStorage webStorage = WebStorage();
  double leftMargin = 0.0;
  bool wait = true;
  List zones = [];
  String? userName, userRoleString;

  @override
  void initState() {
    super.initState();
    checkForActiveToken();
  }

  navigateToLogin() {
    Navigator.of(context, rootNavigator: true);
    context.go('/login');
  }

  checkForActiveToken() async {
    final router = GoRouter.of(context);
    try {
      var userId = await webStorage.getUserId();
      if (userId != null) {
        var post = await _loginService.checkTokenActive();
        if (post['statusCode'] == '200') {
          await initData();
        } else {
          var refreshTokenFlag =
              await _loginService.getRefreshTokenFromAccessToken();
          if (refreshTokenFlag) {
            await initData();
          } else {
            navigateToLogin();
          }
        }
      } else {
        navigateToLogin();
      }
    } catch (e) {}
  }

  initData() async {
    setLeftMarginBasedOnTitle(widget.title.length);
    await getUserInfo();
    Future.delayed(const Duration(seconds: 0), () async {
      await updateActiveNav();
    });
  }

  setLeftMarginBasedOnTitle(length) {
    if (length > 25) {
      setState(() {
        leftMargin = 240.0;
      });
    }
    if (length > 20 && length <= 25) {
      setState(() {
        leftMargin = 230.0;
      });
    }
    if (length > 15 && length <= 20) {
      setState(() {
        leftMargin = 200.0;
      });
    }
    if (length > 10 && length <= 15) {
      setState(() {
        leftMargin = 160.0;
      });
    }
    if (length <= 10) {
      setState(() {
        leftMargin = 120.0;
      });
    }
  }

  List permissions = [];

  @override
  void dispose() {
    super.dispose();
  }

  getUserInfo() async {
    userName = await webStorage.getUserName();
    userRoleString = await webStorage.getUserRoleString();
    String userZonesFromCache = await webStorage.getUserZones();
    String? permissionString = await webStorage.getUserPermissions();
    if (permissionString != null) {
      permissions = json.decode(permissionString);
    }
    zones = userZonesFromCache.split(",");
    setState(() {});
  }

  updateActiveNav() async {
    setState(() {
      wait = true;
    });
    var url = web.window.location.href;
    var urlList = url.split('/');
    await onHighlight('/${urlList[urlList.length - 1]}');
  }

  onHighlight(String route) async {
    switch (route) {
      case '/usermanagement':
        changeHighlight(3);
        break;
      default:
        changeHighlight(0);
        break;
    }
  }

  void changeHighlight(int newIndex) async {
    setState(() {
      SiteConfig.globalNavIndex = newIndex;
    });
    setState(() {
      wait = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AppBar(
      automaticallyImplyLeading: false,
      iconTheme: const IconThemeData(
        color: Colors.white,
      ),
      title: Container(
        decoration: const BoxDecoration(
            border: Border(
          bottom: BorderSide(
            width: 1.5,
            color: Colors.white,
          ),
        )),
        child: Text(
          widget.title,
          textAlign: TextAlign.left,
          style: TextStyle(
            fontSize: widget.titleSize,
            fontWeight: FontWeight.w500,
            fontFamily: SiteTheme.themeFont,
            color: Colors.white,
          ),
        ),
      ),
      backgroundColor: SiteTheme.themeColor,
      flexibleSpace: Container(
        margin: EdgeInsets.only(left: leftMargin, top: 15),
        child: !wait ? const SiteNavigationBar() : Container(),
      ),
      actions: [
        SizedBox(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            mainAxisSize: MainAxisSize.max,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (userName != null)
                SizedBox(
                  width: permissions
                          .any((item) => item['code'] != 'USER_MANAGEMENT')
                      ? userName.toString().length <= 10
                          ? 80
                          : userName.toString().length > 10 &&
                                  userName.toString().length <= 15
                              ? 100
                              : userName.toString().length > 15
                                  ? 120
                                  : 120
                      : widget.title.length <= 10
                          ? 140
                          : widget.title.length > 10 &&
                                  widget.title.length <= 15
                              ? 130
                              : 100,
                  child: Text(
                    userName.toString(),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 2,
                    style: const TextStyle(
                      fontSize: 14.0,
                      color: Colors.white,
                    ),
                  ),
                ),
              const SizedBox(
                width: 18,
              ),
              if (userRoleString != null)
                Container(
                  child: Text(
                    'Role: ${userRoleString!.replaceAll('_', ' ')}',
                    style: const TextStyle(
                      fontSize: 14.0,
                      color: Colors.white,
                    ),
                  ),
                ),
              const SizedBox(
                width: 18,
              ),
              if (zones.isNotEmpty)
                if (zones.length == 1) ...[
                  Container(
                    child: Text(
                      'Zones: ${zones.join(',')}',
                      style: const TextStyle(
                        fontSize: 14.0,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ] else if (zones.length == 2) ...[
                  Container(
                    child: Text(
                      'Zones: ${zones.join(',')}',
                      style: const TextStyle(
                        fontSize: 14.0,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ] else if (zones.length > 2) ...[
                  MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: Tooltip(
                      padding: const EdgeInsets.all(5),
                      decoration: const BoxDecoration(
                          color: Color.fromARGB(255, 98, 94, 150)),
                      richMessage: WidgetSpan(
                        alignment: PlaceholderAlignment.baseline,
                        baseline: TextBaseline.alphabetic,
                        child: Container(
                          constraints: const BoxConstraints(maxWidth: 300),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.start,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.max,
                            children: [
                              for (int i = 0; i < zones.length; i++) ...[
                                Text(
                                  zones[i].toString().trim(),
                                  style: const TextStyle(
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      child: const Text(
                        'Zones: Multiple',
                        style: TextStyle(
                          fontSize: 14.0,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ]
            ],
          ),
        ),
        const SizedBox(
          width: 18,
        ),
        Container(
          padding: const EdgeInsets.all(3.0),
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: () {
                showLogoutAlert();
              },
              child: const Icon(
                Icons.power_settings_new_sharp,
                color: Colors.white,
              ),
            ),
          ),
        ),
        const SizedBox(
          width: 18,
        ),
      ],
    );
  }

  showLogoutAlert() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          scrollable: true,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(
              Radius.circular(4.0),
            ),
          ),
          content: Container(
            width: 340,
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const Text(
                  'Are you sure, you want to logout?',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Color(0xff4F4F4F),
                    height: 1.2,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(
                  height: 25,
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Flexible(
                      child: ElevatedButton(
                        onPressed: () async {
                          await _loginService.logOutUser();
                          await webStorage.removeTokens();
                          context.go('/login');
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: SiteTheme.primaryBtnColor,
                          side: BorderSide(
                            color: SiteTheme.primaryBtnColor,
                            width: 1,
                          ),
                        ),
                        child: const Text(
                          'Yes',
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.white,
                            fontWeight: FontWeight.w500,
                          ),
                          semanticsLabel: 'logoutYesButton',
                        ),
                      ),
                    ),
                    Flexible(
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.pop(context);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          side: const BorderSide(
                            color: Colors.black,
                            width: 1,
                          ),
                        ),
                        child: const Text(
                          'No',
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.black,
                            fontWeight: FontWeight.w500,
                          ),
                          semanticsLabel: 'logoutNoButton',
                        ),
                      ),
                    )
                  ],
                )
              ],
            ),
          ),
        );
      },
    );
  }
}
