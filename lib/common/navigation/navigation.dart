import 'package:crm_admin_portal/siteConfig/siteConfig.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/injection_container.dart';
import '../../core/sclHttpClient.dart';
import '../../main.dart';
import '../../modules/infodesk/services/infoDeskServices.dart';
import '../services/webStorage.dart';
import 'navigation_item.dart';

class SiteNavigationBar extends StatefulWidget {
  const SiteNavigationBar({super.key});

  @override
  _SiteNavigationBarState createState() => _SiteNavigationBarState();
}

class _SiteNavigationBarState extends State<SiteNavigationBar> {
  WebStorage webStorage = WebStorage();
  final InfoDeskService _infoDeskService =
      InfoDeskService(sl<WebStorage>(), sl<SclHttpClient>());
  List menus = [];
  String? userRoleString, userRoleCode;

  @override
  void initState() {
    super.initState();
    getUserInfo();
    Future.delayed(Duration.zero, () {
      initMenu();
    });
    print('permissions $permissions');
  }

  getUserInfo() async {
    userRoleString = await webStorage.getUserRoleString();
    print('userRoleString $userRoleString');
    setState(() {});
    userRoleCode = await webStorage.getUserRoleCode();
    print('userRoleCode $userRoleCode');
    setState(() {});
  }

  initMenu() async {
    final response =
        await _infoDeskService.getListOfMenusForNavigation(userRoleCode);
    print('response $response');
    if (response['dropdown'] != null) {
      List responseObj = response['dropdown'];
      menus.clear();
      if (responseObj.isNotEmpty) {
        setState(() {
          for (int i = 0; i < responseObj.length; i++) {
            if (responseObj[i]['code'] != 'POP_UP_SURVEYS' &&
                responseObj[i]['code'] != 'User_Communication') {
              menus.add({
                "name": responseObj[i]['name'],
                "value": responseObj[i]['code']
              });
            }
          }
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Padding(
            padding: const EdgeInsets.all(2.0),
            child: PopupMenuButton(
              tooltip: '',
              menuPadding: const EdgeInsets.all(0),
              splashRadius: 0,
              color: Colors.white,
              offset: const Offset(0, 25),
              child: Container(
                child: Text(
                  'Schedule Notifications',
                  style: const TextStyle(fontSize: 14.0).copyWith(
                    color: Colors.white,
                  ),
                ),
              ),
              itemBuilder: (BuildContext context) => <PopupMenuEntry>[
                if (permissions
                    .any((item) => item['code'] == 'DASHBOARD_DERIVED')) ...[
                  PopupMenuItem(
                    onTap: () {
                      context.go('/notifications/dashboard');
                    },
                    height: 35,
                    child: const Text(
                      'Dashboard',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
                if (userRoleCode != 'DASHBOARD') ...[
                  if (permissions
                          .any((item) => item['code'] == 'BANNER_ON_TOP') ||
                      permissions.any((item) =>
                          item['code'] == 'HIGH_PRIORITY_ACTION_ITEMS') ||
                      permissions.any((item) =>
                          item['code'] ==
                          'HIGH_PRIORITY_ACTION_ITEMS_CODE_LEVEL') ||
                      permissions
                          .any((item) => item['code'] == 'POP_UP_SURVEYS')) ...[
                    PopupMenuItem(
                      onTap: () {
                        if (permissions
                            .any((item) => item['code'] == 'BANNER_ON_TOP')) {
                          context.go('/notifications/udaanpro/banners');
                        } else if (permissions.any((item) =>
                            item['code'] == 'HIGH_PRIORITY_ACTION_ITEMS')) {
                          context.go('/notifications/udaanpro/hpai');
                        } else if (permissions.any((item) =>
                            item['code'] ==
                            'HIGH_PRIORITY_ACTION_ITEMS_CODE_LEVEL')) {
                          context.go('/notifications/udaanpro/hpai-code');
                        } else if (permissions
                            .any((item) => item['code'] == 'POP_UP_SURVEYS')) {
                          context.go('/notifications/udaanpro/survey-popup');
                        }
                      },
                      height: 35,
                      child: const Text(
                        'UDAAN PRO',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    PopupMenuItem(
                      onTap: () {
                        if (permissions
                            .any((item) => item['code'] == 'BANNER_ON_TOP')) {
                          context.go('/notifications/udaanconnect/banners');
                        } else if (permissions.any((item) =>
                            item['code'] == 'HIGH_PRIORITY_ACTION_ITEMS')) {
                          context.go('/notifications/udaanconnect/hpai');
                        } else if (permissions.any((item) =>
                            item['code'] ==
                            'HIGH_PRIORITY_ACTION_ITEMS_CODE_LEVEL')) {
                          context.go('/notifications/udaanconnect/hpai-code');
                        } else if (permissions
                            .any((item) => item['code'] == 'POP_UP_SURVEYS')) {
                          context
                              .go('/notifications/udaanconnect/survey-popup');
                        }
                      },
                      height: 35,
                      child: const Text(
                        'UDAAN Connect',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
          const SizedBox(
            width: 18,
          ),
          Padding(
            padding: const EdgeInsets.all(2.0),
            child: PopupMenuButton(
              tooltip: '',
              padding: EdgeInsets.zero,
              menuPadding: const EdgeInsets.all(0),
              splashRadius: 0,
              color: Colors.white,
              offset: const Offset(0, 25),
              child: Container(
                child: Text(
                  'Info. Desk Mgmt',
                  style: const TextStyle(fontSize: 14.0).copyWith(
                    color: Colors.white,
                  ),
                ),
              ),
              itemBuilder: (BuildContext context) => <PopupMenuEntry>[
                PopupMenuItem(
                  height: 35,
                  padding: EdgeInsets.zero,
                  child: PopupMenuButton(
                    tooltip: '',
                    splashRadius: 0,
                    menuPadding: EdgeInsets.zero,
                    color: Colors.white,
                    offset: userRoleCode != 'DASHBOARD'
                        ? const Offset(170, 0)
                        : const Offset(115, 0),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(8, 8, 0, 8),
                      height: 35,
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        mainAxisSize: MainAxisSize.max,
                        children: [
                          Text(
                            'Dashboard',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Icon(Icons.arrow_right_outlined)
                        ],
                      ),
                    ),
                    itemBuilder: (context) => menus
                        .map(
                          (item) => PopupMenuItem(
                            onTap: () {
                              Navigator.pop(context);
                              context.go(
                                  "/infodeskmgmt/dashboard/${capitalize(item['value'].replaceAll('_', '-'))}");
                            },
                            height: 35,
                            child: Text(
                              item['name'],
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
                if (userRoleCode != 'DASHBOARD') ...[
                  if (permissions
                          .any((item) => item['code'] == 'ANNOUNCEMENTS') ||
                      permissions.any(
                          (item) => item['code'] == 'BRAND_APPROVAL_LIST') ||
                      permissions.any((item) => item['code'] == 'CATALOGUE') ||
                      permissions.any(
                          (item) => item['code'] == 'HOW_TO_USE_THE_APP') ||
                      permissions
                          .any((item) => item['code'] == 'OTHER_DOCUMENTS') ||
                      permissions.any((item) => item['code'] == 'SCHEMES')) ...[
                    PopupMenuItem(
                      padding: EdgeInsets.zero,
                      onTap: () {
                        context.go('/infodeskmgmt/udaanpro/addInformation');
                      },
                      height: 35,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
                        height: 35,
                        child: const Text(
                          'UDAAN PRO',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    PopupMenuItem(
                      padding: EdgeInsets.zero,
                      onTap: () {
                        context.go('/infodeskmgmt/udaanconnect/addInformation');
                      },
                      height: 35,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
                        height: 35,
                        child: const Text(
                          'UDAAN Connect',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
          if (permissions.any((item) => item['code'] == 'USER_MANAGEMENT'))
            NavigationItem(
              selected: SiteConfig.globalNavIndex == 3,
              title: 'User Management',
              routeName: '/usermanagement',
              onHighlight: onHighlight,
            ),
          const SizedBox(
            width: 18,
          ),
          if (permissions.any((item) => item['code'] == 'USER_MANAGEMENT') ||
              permissions.any((item) => item['code'] == 'RETAILER_LIFTING'))
            Padding(
              padding: const EdgeInsets.all(2.0),
              child: PopupMenuButton(
                tooltip: '',
                menuPadding: const EdgeInsets.all(0),
                splashRadius: 0,
                color: Colors.white,
                offset: const Offset(0, 25),
                child: Text(
                  'MDM',
                  style: const TextStyle(fontSize: 14.0).copyWith(
                    color: Colors.white,
                  ),
                ),
                itemBuilder: (BuildContext context) => <PopupMenuEntry>[
                  if (permissions
                      .any((item) => item['code'] == 'USER_MANAGEMENT'))
                    PopupMenuItem(
                      onTap: () {
                        context.go('/catalogue-management');
                      },
                      height: 35,
                      child: const Text(
                        'Product Catalogue Management',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  if (permissions
                      .any((item) => item['code'] == 'USER_MANAGEMENT'))
                    PopupMenuItem(
                      onTap: () {
                        context.go('/pop-catalogue-management');
                      },
                      height: 35,
                      child: const Text(
                        'POP Catalogue Management',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  if (permissions
                      .any((item) => item['code'] == 'RETAILER_LIFTING'))
                    PopupMenuItem(
                      onTap: () {
                        context.go('/retailer-lifting-threshold');
                      },
                      height: 35,
                      child: const Text(
                        'Retailer Lifting Threshold',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  if (permissions
                      .any((item) => item['code'] == 'EPOD_WINDOW_MANAGEMENT'))
                    PopupMenuItem(
                      onTap: () {
                        context.go('/epod-window-management');
                      },
                      height: 35,
                      child: const Text(
                        'ePOD Window Management',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          // NavigationItem(
          //   selected: SiteConfig.globalNavIndex == 4,
          //   title: 'Catalogue Management',
          //   routeName: '/catalogue-management',
          //   onHighlight: onHighlight,
          // ),
        ],
      ),
    );
  }

  String capitalize(String s) {
    if (s.isNotEmpty) {
      return s[0].toLowerCase() + s.substring(1).toLowerCase();
    } else {
      return s;
    }
  }

  void onHighlight(String route) async {
    switch (route) {
      case '/usermanagement':
        changeHighlight(3);
        break;
      case '/catalogue-management':
        changeHighlight(4);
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
  }
}
