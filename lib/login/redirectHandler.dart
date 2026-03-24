import 'dart:convert';
import 'dart:html' as html;
import 'dart:math';

import 'package:crm_admin_portal/common/services/webStorage.dart';
import 'package:crm_admin_portal/common/validationDialogs.dart';
import 'package:crm_admin_portal/core/injection_container.dart';
import 'package:crm_admin_portal/login/services/loginService.dart';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:flutter/material.dart' hide Key;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart' as go_router;
import 'package:shared_preferences/shared_preferences.dart';

import '../main.dart';
import '../siteConfig/siteConfig.dart';

class RedirectHandler extends StatefulWidget {
  const RedirectHandler({super.key});

  @override
  State<RedirectHandler> createState() => _RedirectHandlerState();
}

class _RedirectHandlerState extends State<RedirectHandler> {
  WebStorage webStorage = WebStorage();
  final LoginServices _loginService = LoginServices(sl<WebStorage>());
  String _encyrptedString = '';
  final key = enc.Key.fromUtf8('K9uGGpwhTwfT3QHR');
  @override
  void initState() {
    super.initState();
    // decodeIDToken(widget.token);
    getUserName();
  }

  encryptingData(plainText, ivLocal) {
    String encryptedText;
    try {
      final encrypter =
          enc.Encrypter(enc.AES(key, mode: enc.AESMode.cbc, padding: 'PKCS7'));
      final encrypted =
          encrypter.encrypt(plainText, iv: enc.IV.fromUtf8(ivLocal));
      encryptedText = encrypted.base64;
    } on Exception catch (e) {
      encryptedText = e.toString();
    }
    setState(() {
      _encyrptedString = encryptedText;
    });
    String encyrptedPassword = _encyrptedString.replaceAll(" ", "+");
    return encyrptedPassword;
  }

  String getRandomString(int length) {
    const ch = 'AaBbCcDdEeFfGgHhIiJjKkLlMmNnOoPpQqRrSsTtUuVvWwXxYyZz';
    Random r = Random();
    return String.fromCharCodes(
        Iterable.generate(length, (_) => ch.codeUnitAt(r.nextInt(ch.length))));
  }

  Future<void> getUserName() async {
    Future.delayed(const Duration(seconds: 2));
    try {
      // var username = await webStorage.getUserName();
      var username = html.window.sessionStorage['sso_username'];
      login(true, username!);
    } catch (e) {
      context.go('/login');
    }
  }

  void login(bool redirect, String username) async {
    String passwordText = 'Qaz1@3ws%x';
    if (SiteConfig.baseURL.contains('s1') ||
        SiteConfig.baseURL.contains('d1')) {
      passwordText = '1234';
    }
    String ivLocal = getRandomString(16);
    String encryptedPassword = encryptingData(passwordText, ivLocal);
    String passwordForBackend = '$encryptedPassword:ivString:$ivLocal';
    if (context.mounted) {}
    // closeLoaderDialog(context);
    // showLoaderDialog(context, 'Logging in User...');
    final loginResponse = await _loginService.loginUser(
        username.toLowerCase(), passwordForBackend);
    if (loginResponse['access_token'] != null) {
      if (context.mounted) {}

      // closeLoaderDialog(context);
      // showLoaderDialog(context, 'Loading Profile Data...');
      String? userName, roleStr, roleCode, zones, permissionsString;
      var response = await _loginService.getProfileInfoForLoggedInUser();
      if (response['statusCode'] == 200 ||
          response['statusCode'] == 201 && context.mounted) {
        var profileDetails = response['response'];
        if (profileDetails['uid'] != null) {
          if (profileDetails['name'] != null) {
            userName = profileDetails['name'];
            await webStorage.setUserName(data: userName.toString());
          }
          if (profileDetails['role'] != null) {
            if (profileDetails['role']['name'] != null) {
              roleStr = profileDetails['role']['name'];
              await webStorage.setUserRoleString(data: roleStr.toString());
            }
            if (profileDetails['role']['code'] != null) {
              roleCode = profileDetails['role']['code'];
              await webStorage.setUserRoleCode(data: roleCode.toString());
            }
          }
          if (profileDetails['zones'] != null) {
            zones = profileDetails['zones'].join(', ');
            await webStorage.setUserZones(data: zones.toString());
          }
          if (profileDetails['userModuleAccess'] != null) {
            permissionsString = json.encode(profileDetails['userModuleAccess']);
            await webStorage.setUserPermissions(
                data: permissionsString.toString());
            setState(() {
              permissions = profileDetails['userModuleAccess'];
            });
          }
          if (mounted) {
            closeLoaderDialog(context);
            context.go('/notifications/dashboard');
          }
        }
      } else if (response['statusCode'] == 'Timeout') {
        await clearprefs();
        // closeLoaderDialog(context);
        somethingWentWrongPopup('Connection Failed.');
      } else if (response['response']['errors'] != null) {
        await clearprefs();
        // closeLoaderDialog(context);
        somethingWentWrongPopup(response['response']['errors'][0]['message']);
      }
    } else if (loginResponse['error'] != null &&
        loginResponse['error'] == 'invalid_grant' &&
        context.mounted) {
      await clearprefs();
      // closeLoaderDialog(context);
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext context) {
          return const AlertDialog(
            scrollable: true,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.all(
                Radius.circular(4.0),
              ),
            ),
            content: ValidationDialog(
              type: 'error',
              text: 'Invalid Username/Password',
              desc: 'Please contact support for user details.',
              route: '',
            ),
          );
        },
      );
    } else if (loginResponse['error'] != null &&
        loginResponse['error_description'] ==
            'No valid territory found for user') {
      await clearprefs();
      // closeLoaderDialog(context);
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext context) {
          return const AlertDialog(
            scrollable: true,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.all(
                Radius.circular(4.0),
              ),
            ),
            content: ValidationDialog(
              type: 'error',
              text: 'User Not Found',
              desc: '',
              route: '',
            ),
          );
        },
      );
    } else if (loginResponse['error'] != null) {
      await clearprefs();
      // closeLoaderDialog(context);
      somethingWentWrongPopup(loginResponse['error'].replaceAll('_', ' '));
    } else if (loginResponse['statusCode'] == 'Timeout') {
      await clearprefs();
      closeLoaderDialog(context);
      somethingWentWrongPopup('Connection Failed.');
    }
    if (mounted) {
      // closeLoaderDialog(context);
      // showLoaderDialog(context, 'Logging in User...');
      String? userName, roles, zones;
      var response = await _loginService.getProfileInfoForLoggedInUser();
      if (response['statusCode'] == 200 ||
          response['statusCode'] == 201 && context.mounted) {
        var profileDetails = response['response'];
        if (profileDetails['uid'] != null) {
          if (profileDetails['name'] != null) {
            userName = profileDetails['name'];
            await webStorage.setUserName(data: userName.toString());
          }
          if (profileDetails['zones'] != null) {
            zones = profileDetails['zones'].join(', ');
            await webStorage.setUserZones(data: zones.toString());
          }
          if (mounted) {
            // closeLoaderDialog(context);
            context.go('/notifications/dashboard');
          }
        }
      } else if (response['statusCode'] == 'Timeout') {
        await clearprefs();
        if (mounted) closeLoaderDialog(context);
        somethingWentWrongPopup('Connection Failed.');
      } else if (response['response']['errors'] != null) {
        await clearprefs();
        if (mounted) closeLoaderDialog(context);
        somethingWentWrongPopup(response['response']['errors'][0]['message']);
      }
    }

    // else if (ssoResponse['error'] != null &&
    //     ssoResponse['error'] == 'invalid_grant' &&
    //     context.mounted) {
    //   await clearprefs();
    //   if (mounted) {
    //     closeLoaderDialog(context);
    //     showDialog(
    //       context: context,
    //       barrierDismissible: false,
    //       builder: (BuildContext context) {
    //         return const AlertDialog(
    //           scrollable: true,
    //           shape: RoundedRectangleBorder(
    //             borderRadius: BorderRadius.all(
    //               Radius.circular(4.0),
    //             ),
    //           ),
    //           content: ValidationDialog(
    //             type: 'error',
    //             text: 'Invalid Username/Password',
    //             desc: 'Please contact support for user details.',
    //             route: '',
    //           ),
    //         );
    //       },
    //     );
    //   }
    // } else if (ssoResponse['error'] != null) {
    //   await clearprefs();
    //   if (mounted) closeLoaderDialog(context);
    //   somethingWentWrongPopup(ssoResponse['error'].replaceAll('_', ' '));
    // } else if (ssoResponse['statusCode'] == 'Timeout') {
    //   await clearprefs();
    //   if (mounted) closeLoaderDialog(context);
    //   somethingWentWrongPopup('Connection Failed.');
    // }
  }

  clearprefs() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }

  somethingWentWrongPopup(error) async {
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
          content: ValidationDialog(
            type: 'error',
            text: error,
            desc: '',
            route: '',
          ),
        );
      },
    );
  }

  showLoaderDialog(BuildContext context, displayText) {
    AlertDialog alert = AlertDialog(
      content: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisSize: MainAxisSize.max,
        children: [
          Text(displayText),
        ],
      ),
    );
    return showDialog(
      barrierDismissible: false,
      context: context,
      builder: (BuildContext context) {
        return alert;
      },
    );
  }

  closeLoaderDialog(context) {
    Navigator.of(context, rootNavigator: true).pop();
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Text(''),
    );
  }
}
