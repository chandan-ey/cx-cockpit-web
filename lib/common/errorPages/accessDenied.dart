import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/injection_container.dart';
import '../../login/services/loginService.dart';
import '../../theme/theme.dart';
import '../services/webStorage.dart';

class AccessDenied extends StatefulWidget {
  const AccessDenied({super.key});

  @override
  State<AccessDenied> createState() => _AccessDeniedState();
}

class _AccessDeniedState extends State<AccessDenied> {
  final LoginServices _loginService = LoginServices(sl<WebStorage>());
  WebStorage webStorage = WebStorage();

  navigateToLogin() {
    Navigator.of(context, rootNavigator: true);
    context.go('/login');
  }

  checkForActiveToken() async {
    final router = GoRouter.of(context);
    try {
      var userId = await webStorage.getUserId();
      print('userId $userId');
      if (userId != null) {
        var post = await _loginService.checkTokenActive();
        if (post['statusCode'] == '200') {
          context.go('/notifications/dashboard');
        } else {
          var refreshTokenFlag =
              await _loginService.getRefreshTokenFromAccessToken();
          if (refreshTokenFlag) {
            context.go('/notifications/dashboard');
          } else {
            navigateToLogin();
          }
        }
      } else {
        navigateToLogin();
      }
    } catch (e) {
      print('checkForActiveToken $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: MediaQuery.of(context).size.width * 1,
      height: MediaQuery.of(context).size.height * 1,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisSize: MainAxisSize.max,
        children: [
          Container(
            child: Image.asset(
              'images/403-Error-Img.png',
              width: MediaQuery.of(context).size.width * 0.75,
            ),
          ),
          const SizedBox(
            height: 20,
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.fromLTRB(30, 20, 30, 20),
              backgroundColor: SiteTheme.primaryBtnColor,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(5)),
              ),
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              checkForActiveToken();
            },
            child: const Text(
              'Go Back',
              style: TextStyle(
                fontSize: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
