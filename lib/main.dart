import 'dart:convert';
import 'dart:html' as html;

import 'package:awesome_extensions/awesome_extensions.dart';
import 'package:crm_admin_portal/common/services/webStorage.dart';
import 'package:crm_admin_portal/core/injection_container.dart';
import 'package:crm_admin_portal/login/loginEmail.dart';
import 'package:crm_admin_portal/login/loginSSO.dart';
import 'package:crm_admin_portal/login/redirectHandler.dart';
import 'package:crm_admin_portal/modules/catalogue/catalogueDashboard.dart';
import 'package:crm_admin_portal/modules/catalogue/epodDashboard.dart';
import 'package:crm_admin_portal/modules/catalogue/retailerLiftingDashboard.dart';
import 'package:crm_admin_portal/modules/notifications/banner_form.dart';
import 'package:crm_admin_portal/modules/notifications/confirmations_form.dart';
import 'package:crm_admin_portal/modules/notifications/dashboard.dart';
import 'package:crm_admin_portal/siteConfig/siteConfig.dart';
import 'package:crm_admin_portal/theme/theme.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'common/errorPages/accessDenied.dart';
import 'modules/catalogue/popCatalogueDashboard.dart';
import 'modules/infodesk/infoDeskDashboard.dart' as info_desk;
import 'modules/infodesk/infoDeskForm.dart';
import 'modules/infodesk/schemesDuplicatorForm.dart';
import 'modules/notifications/high_priority_code_form.dart';
import 'modules/notifications/high_priority_form.dart';
import 'modules/notifications/push_notifications.dart';
import 'modules/notifications/survey_popup_form.dart';
import 'modules/usermanagement/userManagement.dart';

void main() {
  String? IDtoken = "";
  if (html.window.location.href.contains('/redirect')) {
    var urlfragments = html.window.location.hash;
    Uri uri =
        Uri.parse(urlfragments.replaceFirst("#", "?")); // Treat as query string
    IDtoken = uri.queryParameters["id_token"];
  }
  setPathUrlStrategy();
  disableBackSwipeGesture();
  getUserInfo();
  init();
  runApp(
    MyApp(fragment: IDtoken!), // Wrap your app
  );
}

List permissions = [];

getUserInfo() async {
  String? permissionString = await info_desk.webStorage.getUserPermissions();
  if (permissionString != null) {
    permissions = json.decode(permissionString);
  }
}

void disableBackNavigation() {
  html.window.history.pushState(null, '', html.window.location.href);
  html.window.onPopState.listen((event) {
    html.window.history.pushState(null, '', html.window.location.href);
  });
}

void disableBackSwipeGesture() {
  // Prevents the back swipe gesture in the browser
  html.window.addEventListener('gesturestart', (html.Event event) {
    event.preventDefault(); // Disable the swipe gesture
  });

  // Also, prevent the default behavior for browser back button (optional)
  // html.window.onPopState.listen((html.PopStateEvent event) {
  //   html.window.history.pushState(null, '', html.window.location.href);
  // });
}

final GoRouter _router = GoRouter(
  routes: <RouteBase>[
    GoRoute(
      path: '/',
      builder: (BuildContext context, GoRouterState state) {
        return const LoginSSO();
      },
      routes: <RouteBase>[
        GoRoute(
          path: '/login',
          builder: (BuildContext context, GoRouterState state) {
            return const LoginSSO();
          },
        ),
        GoRoute(
          path: '/redirect',
          builder: (BuildContext context, GoRouterState state) {
            return const RedirectHandler();
          },
        ),
        GoRoute(
          path: '/login-with-password',
          builder: (BuildContext context, GoRouterState state) {
            return const LoginEmail();
          },
        ),
        GoRoute(
          path: '/notifications/dashboard',
          onExit: (context, state) {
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
            return true;
          },
          builder: (BuildContext context, GoRouterState state) {
            return const DashboardPage();
          },
        ),
        GoRoute(
          path: '/notifications/udaanconnect/banners',
          builder: (BuildContext context, GoRouterState state) {
            return const BannerForm();
          },
        ),
        GoRoute(
          path: '/notifications/udaanpro/banners',
          builder: (BuildContext context, GoRouterState state) {
            return const BannerForm();
          },
        ),
        GoRoute(
          path: '/notifications/udaanconnect/push-notification',
          builder: (BuildContext context, GoRouterState state) {
            return const PushNotifications();
          },
        ),
        GoRoute(
          path: '/notifications/udaanpro/push-notification',
          builder: (BuildContext context, GoRouterState state) {
            return const PushNotifications();
          },
        ),
        GoRoute(
          path: '/notifications/udaanconnect/hpai',
          builder: (BuildContext context, GoRouterState state) {
            return const HighPriorityForm();
          },
        ),
        GoRoute(
          path: '/notifications/udaanpro/hpai',
          builder: (BuildContext context, GoRouterState state) {
            return const HighPriorityForm();
          },
        ),
        GoRoute(
          path: '/notifications/udaanconnect/hpai-code',
          builder: (BuildContext context, GoRouterState state) {
            return const HighPriorityCodeForm();
          },
        ),
        GoRoute(
          path: '/notifications/udaanpro/hpai-code',
          builder: (BuildContext context, GoRouterState state) {
            return const HighPriorityCodeForm();
          },
        ),
        GoRoute(
          path: '/notifications/udaanconnect/survey-popup',
          builder: (BuildContext context, GoRouterState state) {
            return const SurveyPopUpForm();
          },
        ),
        GoRoute(
          path: '/notifications/udaanpro/survey-popup',
          builder: (BuildContext context, GoRouterState state) {
            return const SurveyPopUpForm();
          },
        ),
        GoRoute(
          path: '/notifications/udaanconnect/confirmations',
          builder: (BuildContext context, GoRouterState state) {
            return const ConfirmationsForm();
          },
        ),
        GoRoute(
          path: '/notifications/udaanpro/confirmations',
          builder: (BuildContext context, GoRouterState state) {
            return const ConfirmationsForm();
          },
        ),
        GoRoute(
          path: '/infodeskmgmt/dashboard/:menuName',
          builder: (BuildContext context, GoRouterState state) {
            final menuName = state.pathParameters['menuName']!
                .toUpperCase()
                .replaceAll('-', '_');
            return info_desk.InfoDeskDashboardPage(menuName,
                key: ValueKey(menuName));
          },
        ),
        GoRoute(
          path: '/infodeskmgmt/udaanpro/addInformation',
          builder: (BuildContext context, GoRouterState state) {
            return const InfoDeskForm();
          },
        ),
        GoRoute(
          path: '/infodeskmgmt/schemes/duplicator',
          builder: (BuildContext context, GoRouterState state) {
            final data =
                state.extra != null ? state.extra as Map<String, dynamic> : {};
            return SchemesDuplicatorForm(
                selectedDataList: data['selectedSchemesData'] ?? []);
          },
        ),
        GoRoute(
          path: '/infodeskmgmt/udaanconnect/addInformation',
          builder: (BuildContext context, GoRouterState state) {
            return const InfoDeskForm();
          },
        ),
        GoRoute(
          path: '/usermanagement',
          builder: (BuildContext context, GoRouterState state) {
            return const UserManagement();
          },
        ),
        GoRoute(
          path: '/catalogue/dashboard',
          builder: (context, state) {
            return const CatalogueDashboard();
          },
        ),
        GoRoute(
          path: '/catalogue-management',
          builder: (BuildContext context, GoRouterState state) {
            return const CatalogueDashboard();
          },
        ),
        GoRoute(
          path: '/pop-catalogue-management',
          builder: (BuildContext context, GoRouterState state) {
            return const PopCatalogueDashboard();
          },
        ),
        GoRoute(
          path: '/retailer-lifting-threshold',
          builder: (BuildContext context, GoRouterState state) {
            return const RetailerLiftingDashboard();
          },
        ),
        GoRoute(
          path: '/epod-window-management',
          builder: (BuildContext context, GoRouterState state) {
            return const EPODDashboard();
          },
        ),
        GoRoute(
          path: '/access-denied',
          builder: (context, state) {
            return const AccessDenied();
          },
        )
      ],
      redirect: (context, state) {
        if (SiteConfig.baseURL.contains('p1') &&
            state.uri.toString() == '/login-with-password') {
          return '/login';
        }
        if (state.uri.toString() == '/notifications/udaanconnect/banners' ||
            state.uri.toString() == '/notifications/udaanpro/banners') {
          if (!permissions.any((item) => item['code'] == 'BANNER_ON_TOP')) {
            return '/access-denied';
          }
        }
        if (state.uri.toString() == '/notifications/udaanconnect/hpai' ||
            state.uri.toString() == '/notifications/udaanpro/hpai') {
          if (!permissions
              .any((item) => item['code'] == 'HIGH_PRIORITY_ACTION_ITEMS')) {
            return '/access-denied';
          }
        }
        if (state.uri.toString() ==
                '/notifications/udaanconnect/push-notification' ||
            state.uri.toString() ==
                '/notifications/udaanpro/push-notification') {
          if (!permissions.any((item) => item['code'] == 'PUSH_NOTIFICATION')) {
            return '/access-denied';
          }
        }
        if (state.uri.toString() == '/notifications/udaanconnect/hpai-code' ||
            state.uri.toString() == '/notifications/udaanpro/hpai-code') {
          if (!permissions.any((item) =>
              item['code'] == 'HIGH_PRIORITY_ACTION_ITEMS_CODE_LEVEL')) {
            return '/access-denied';
          }
        }
        if (state.uri.toString() ==
                '/notifications/udaanconnect/survey-popup' ||
            state.uri.toString() == '/notifications/udaanpro/survey-popup') {
          if (!permissions.any((item) => item['code'] == 'POP_UP_SURVEYS')) {
            return '/access-denied';
          }
        }
        if (state.uri.toString() == '/infodeskmgmt/dashboard/announcements') {
          if (!permissions.any((item) => item['code'] == 'ANNOUNCEMENTS')) {
            return '/access-denied';
          }
        }
        if (state.uri.toString() ==
            '/infodeskmgmt/dashboard/brand-approval-list') {
          if (!permissions
              .any((item) => item['code'] == 'BRAND_APPROVAL_LIST')) {
            return '/access-denied';
          }
        }
        if (state.uri.toString() == '/infodeskmgmt/dashboard/catalogue') {
          if (!permissions.any((item) => item['code'] == 'CATALOGUE')) {
            return '/access-denied';
          }
        }
        if (state.uri.toString() ==
            '/infodeskmgmt/dashboard/how-to-use-the-app') {
          if (!permissions
              .any((item) => item['code'] == 'HOW_TO_USE_THE_APP')) {
            return '/access-denied';
          }
        }
        if (state.uri.toString() == '/infodeskmgmt/dashboard/other-documents') {
          if (!permissions.any((item) => item['code'] == 'OTHER_DOCUMENTS')) {
            return '/access-denied';
          }
        }
        if (state.uri.toString() == '/infodeskmgmt/dashboard/schemes') {
          if (!permissions.any((item) => item['code'] == 'SCHEMES')) {
            return '/access-denied';
          }
        }
        if (state.uri.toString() == '/usermanagement') {
          if (!permissions.any((item) => item['code'] == 'USER_MANAGEMENT')) {
            return '/access-denied';
          }
        }
        return state.uri.toString();
      },
    ),
  ],
);

class MyApp extends StatefulWidget {
  const MyApp({required this.fragment, super.key});

  final String fragment;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  WebStorage webStorage = WebStorage();
  @override
  void initState() {
    super.initState();
    if (widget.fragment != '') {
      decodeIDToken(widget.fragment);
    }
    disableBackNavigation();
    disableBackSwipeGesture();
  }

  void decodeIDToken(String idToken) async {
    try {
      // await webStorage.setUserName(data: '');
      final parts = idToken.split('.');

      if (parts.length != 3) {
        throw Exception('Invalid ID Token');
      }
      final payload = parts[1];
      final normalized = base64Url.normalize(payload);

      final decoded = jsonDecode(utf8.decode(base64Url.decode(normalized)));
      String username = decoded['preferred_username'];
      debugPrint('Username $username');

      html.window.sessionStorage["sso_username"] = username;

      await webStorage.setUserName(data: username.toString());
    } catch (e) {}
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      scrollBehavior: const MaterialScrollBehavior().copyWith(
        dragDevices: {
          PointerDeviceKind.mouse,
          PointerDeviceKind.touch,
          PointerDeviceKind.stylus,
          PointerDeviceKind.unknown
        },
      ),
      color: Colors.white,
      debugShowCheckedModeBanner: false,
      title: 'CRM Build Smart',
      theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.white),
          useMaterial3: true,
          scaffoldBackgroundColor: Colors.white,
          textSelectionTheme:
              const TextSelectionThemeData(cursorColor: Colors.black),
          dialogTheme: const DialogThemeData(
            backgroundColor: Colors.white,
          )),
      routerConfig: _router,
    );
  }
}
