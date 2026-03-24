import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../siteConfig/siteConfig.dart';
import '../theme/theme.dart';

class BottomBar extends StatefulWidget {
  const BottomBar({super.key});

  @override
  State<BottomBar> createState() => _BottomBarState();
}

class _BottomBarState extends State<BottomBar> {
  String version = '';
  String code = '';
  String environment = '';

  @override
  void initState() {
    super.initState();
    getPackageInfo();
  }

  void getPackageInfo() async {
    PackageInfo packageInfo = await PackageInfo.fromPlatform();
    setState(() {
      version = packageInfo.version;
      code = packageInfo.buildNumber;
      environment = SiteConfig.baseURL.contains('d1')
          ? ' (Dev)'
          : SiteConfig.baseURL.contains('s1')
              ? ' (Stage)'
              : '';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      padding: const EdgeInsets.all(10),
      color: SiteTheme.primaryBtnColor,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Align(
            alignment: Alignment.bottomLeft,
            child: Text(
              "Version: $version ($code)${environment != '' ? environment : ''}",
              style: const TextStyle(
                fontSize: 12,
                color: Colors.white,
                overflow: TextOverflow.ellipsis,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const Align(
            alignment: Alignment.bottomCenter,
            child: Text(
              'Shree Cements Ltd.',
              style: TextStyle(
                fontSize: 14,
                color: Colors.white,
                overflow: TextOverflow.ellipsis,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
