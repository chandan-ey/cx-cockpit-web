import 'dart:convert';
import 'dart:html' as html;
import 'dart:js' as js;
import 'dart:math';

import 'package:aad_oauth/aad_oauth.dart';
import 'package:aad_oauth/model/config.dart';
import 'package:crm_admin_portal/common/extension.dart';
import 'package:crm_admin_portal/common/validationDialogs.dart';
import 'package:crm_admin_portal/siteConfig/siteConfig.dart';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:flutter/material.dart' hide Key;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:jwt_decoder/jwt_decoder.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../common/common_helpers.dart';
import '../common/services/webStorage.dart';
import '../core/injection_container.dart';
import '../main.dart';
import 'services/loginService.dart';

class LoginSSO extends StatefulWidget {
  const LoginSSO({super.key});

  @override
  State<LoginSSO> createState() => _LoginSSOState();
}

class _LoginSSOState extends State<LoginSSO> {
  final LoginServices _loginService = LoginServices(sl<WebStorage>());
  static final Config config = Config(
    tenant: '4e337c10-c06f-4f31-bb24-933689c1056b',
    clientId: '927e12b0-4ca2-4b83-9080-fd2281a14846',
    scope: 'openid profile',
    navigatorKey: SiteConfig.navigatorKey,
    responseType: "id_token",
    redirectUri: 'https://dev.communications-cockpit.udaanconnect.com/redirect',
    loader: const Center(child: CircularProgressIndicator()),
    appBar: AppBar(
      title: const Text('AAD OAuth Demo'),
    ),
    onPageFinished: (String url) {},
  );
  final AadOAuth oauth = AadOAuth(config);
  final _formKey = GlobalKey<FormState>();
  final scaffoldKey = GlobalKey<ScaffoldState>();
  bool _isEdgeBrowser = false;
  bool? isPrivacyAccepted;
  ImageProvider connectHandshake = const AssetImage(
      'images/cockpit_landing_min.png'); //images/bangur_poster.png
  FocusNode passwordFocusNode = FocusNode();
  final WebStorage webStorage = WebStorage();

  static const _chars =
      'AaBbCcDdEeFfGgHhIiJjKkLlMmNnOoPpQqRrSsTtUuVvWwXxYyZz1234567890';
  final Random _rnd = Random();
  String _encyrptedString = '';
  final key = enc.Key.fromUtf8('K9uGGpwhTwfT3QHR');
  String version = '';
  String code = '';
  String environment = '';

  @override
  void initState() {
    super.initState();
    _detectBrowser();
    checkForActiveToken();
    // checkForTokenInURL();
    getPackageInfo();
    setState(() {
      isPrivacyAccepted = true;
    });
  }

  void getPackageInfo() async {
    PackageInfo packageInfo = await PackageInfo.fromPlatform();
    version = packageInfo.version;
    code = packageInfo.buildNumber;
    environment = SiteConfig.baseURL.contains('d1')
        ? ' (Dev)'
        : SiteConfig.baseURL.contains('s1')
            ? ' (Stage)'
            : '';
    setState(() {});
  }

  checkForTokenInURL() {
    String fragment = html.window.location.hash; // Get the fragment part

    Uri uri =
        Uri.parse(fragment.replaceFirst("#", "?")); // Treat as query string
    String? idToken = uri.queryParameters["id_token"];
    String? state = uri.queryParameters["state"];
    String? sessionState = uri.queryParameters["session_state"];
  }

  checkForActiveToken() async {
    try {
      var userId = await webStorage.getUserId();
      if (userId != null) {
        var post = await _loginService.checkTokenActive();
        if (post['statusCode'] != '200') {
          context.go('/login');
        } else {
          var refreshTokenFlag =
              await _loginService.getRefreshTokenFromAccessToken();
          if (!refreshTokenFlag) {
            context.go('/login');
          }
        }
      }
    } catch (e) {}
  }

  void _detectBrowser() {
    final isEdge = html.window.localStorage['isEdgeBrowser'] == 'true';
    setState(() {
      _isEdgeBrowser = isEdge;
    });
  }

  @override
  void dispose() {
    super.dispose();
  }

  String getRandomString(int length) {
    const ch = 'AaBbCcDdEeFfGgHhIiJjKkLlMmNnOoPpQqRrSsTtUuVvWwXxYyZz';
    Random r = Random();
    return String.fromCharCodes(
        Iterable.generate(length, (_) => ch.codeUnitAt(r.nextInt(ch.length))));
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
    // return _encyrptedString;
  }

  Future<void> ssoLogin() async {
    var url = SiteConfig.baseURL.contains('s1')
        ? SiteConfig.devURLSSO
        : SiteConfig.prodURLSSO;
    // "https://login.microsoftonline.com/4e337c10-c06f-4f31-bb24-933689c1056b/oauth2/v2.0/authorize?client_id=927e12b0-4ca2-4b83-9080-fd2281a14846&response_type=id_token&redirect_uri=https://dev.communications-cockpit.udaanconnect.com/redirect&scope=openid profile&response_mode=fragment&state=12345&nonce=678910";

    final Uri uri = Uri.parse(url);
    if (!await launchUrl(
      uri,
      webOnlyWindowName: '_self',
      mode: LaunchMode.externalApplication,
    )) {
      throw Exception('Could not launch $url');
    }
  }

  void login(bool redirect) async {
    config.webUseRedirect = redirect;
    final result = await oauth.login();
    result.fold(
      (l) => print(l.toString()),
      (r) => print('Logged in successfully, your access token: $r'),
    );

    var accessToken = await oauth.getAccessToken();
    debugPrint('');
    Map<String, dynamic> decodedToken = JwtDecoder.decode(accessToken!);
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
        decodedToken['unique_name'].toString().toLowerCase(),
        passwordForBackend);
    if (loginResponse['access_token'] != null) {
      if (context.mounted) {}
      // closeLoaderDialog(context);
      // showLoaderDialog(context, 'Loading Profile Data...');
      String? userName, roleStr, roleCode, zones, permissionsString;
      var response = await _loginService.getProfileInfoForLoggedInUser();
      if (response['statusCode'] == 200 ||
          response['statusCode'] == 201 && context.mounted) {
        var profileDetails = response['response'];
        print('profileDetails $profileDetails');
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
        closeLoaderDialog(context);
        somethingWentWrongPopup('Connection Failed.');
      } else if (response['response']['errors'] != null) {
        await clearprefs();
        closeLoaderDialog(context);
        somethingWentWrongPopup(response['response']['errors'][0]['message']);
      }
    } else if (loginResponse['error'] != null &&
        loginResponse['error'] == 'invalid_grant' &&
        context.mounted) {
      await clearprefs();
      closeLoaderDialog(context);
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
    } else if (loginResponse['error'] != null) {
      await clearprefs();
      closeLoaderDialog(context);
      somethingWentWrongPopup(loginResponse['error'].replaceAll('_', ' '));
    } else if (loginResponse['statusCode'] == 'Timeout') {
      await clearprefs();
      closeLoaderDialog(context);
      somethingWentWrongPopup('Connection Failed.');
    }
    // if (mounted) {
    //   closeLoaderDialog(context);
    //   showLoaderDialog(context, 'Logging in User...');
    //   String? userName, roles, zones;
    //   var response = await _loginService.getProfileInfoForLoggedInUser();
    //   if (response['statusCode'] == 200 ||
    //       response['statusCode'] == 201 && context.mounted) {
    //     var profileDetails = response['response'];
    //     if (profileDetails['uid'] != null) {
    //       if (profileDetails['name'] != null) {
    //         userName = profileDetails['name'];
    //         await webStorage.setUserName(data: userName.toString());
    //       }
    //       if (profileDetails['zones'] != null) {
    //         zones = profileDetails['zones'].join(', ');
    //         await webStorage.setUserZones(data: zones.toString());
    //       }
    //       if (mounted) {
    //         closeLoaderDialog(context);
    //         context.go('/notifications/dashboard');
    //       }
    //     }
    //   } else if (response['statusCode'] == 'Timeout') {
    //     await clearprefs();
    //     if (mounted) closeLoaderDialog(context);
    //     somethingWentWrongPopup('Connection Failed.');
    //   } else if (response['response']['errors'] != null) {
    //     await clearprefs();
    //     if (mounted) closeLoaderDialog(context);
    //     somethingWentWrongPopup(response['response']['errors'][0]['message']);
    //   }
    // }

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

  void hasCachedAccountInformation() async {
    var hasCachedAccountInformation = await oauth.hasCachedAccountInformation;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content:
            Text('HasCachedAccountInformation: $hasCachedAccountInformation'),
      ),
    );
  }

  void logout() async {
    await oauth.logout();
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

  isTablet() {
    return (MediaQuery.of(context).size.height * 1 > 720.0);
  }

  void fixEdgePasswordRevealButton(FocusNode passwordFocusNode) {
    passwordFocusNode.unfocus();
    Future.microtask(() {
      passwordFocusNode.requestFocus();
      js.context.callMethod("fixPasswordCss", []);
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (bool didPop, Object? result) async {
        Navigator.pushNamed(
          context,
          '/',
        );
      },
      child: Scaffold(
        body: SingleChildScrollView(
          scrollDirection: Axis.vertical,
          child: Container(
            width: MediaQuery.of(context).size.width,
            height: MediaQuery.of(context).size.height,
            decoration: BoxDecoration(
              color: Colors.white,
              image: DecorationImage(
                image: connectHandshake,
                fit: BoxFit.cover,
              ),
            ),
            child: Form(
              key: _formKey,
              child: Stack(
                children: [
                  Positioned(
                    bottom: MediaQuery.of(context).size.height * 0.13,
                    left: MediaQuery.of(context).size.width * 0.08,
                    child: getBackgroundImage(),
                  ),
                  Positioned(
                    bottom: MediaQuery.of(context).size.height * 0.13,
                    right: MediaQuery.of(context).size.width * 0.1,
                    width: 220,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // SizedBox(
                        //   width:
                        //       MediaQuery.of(context).size.width * 0.15,
                        //   child: Center(
                        //     child: Container(
                        //       child: Image.asset(
                        //         "images/bangur_logo.png",
                        //         width:
                        //             MediaQuery.of(context).size.width *
                        //                 0.5,
                        //       ),
                        //     ),
                        //   ),
                        // ),
                        // SizedBox(
                        //   width: MediaQuery.of(context).size.width *
                        //       0.15,
                        //   child: Center(
                        //     child: Container(
                        //       child: Image.asset(
                        //         "images/UDAN_PRO_APP_ICON.jpg",
                        //         width: MediaQuery.of(context)
                        //                 .size
                        //                 .width *
                        //             0.1,
                        //       ),
                        //     ),
                        //   ),
                        // ),
                        // SizedBox(
                        //   height:
                        //       MediaQuery.of(context).size.height * 0.05,
                        // ),
                        ElevatedButton(
                          style: CommonHelpers.elevatedButtonLoginStyle,
                          onPressed: () {
                            if (_formKey.currentState!.validate()) {
                              // login(true);
                              ssoLogin();
                            } else {
                              CommonHelpers.showToast(
                                  "Please accept our privacy policy to proceed");
                            }
                          },
                          child: const Text(
                            "Login with SSO",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1,
                              fontSize: 20,
                            ),
                          ),
                        ),
                        const SizedBox(
                          height: 30.0,
                        ),
                        (SiteConfig.baseURL.contains('s1') ||
                                SiteConfig.baseURL.contains('d1'))
                            ? Wrap(
                                children: [
                                  SizedBox(
                                    width:
                                        MediaQuery.of(context).size.width * 1,
                                    child: MouseRegion(
                                      cursor: SystemMouseCursors.click,
                                      child: GestureDetector(
                                        onTap: () =>
                                            context.go('/login-with-password'),
                                        child: const Text(
                                          "Login with Password",
                                          style: TextStyle(
                                            color: Colors.blue,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ).alignCenter(),
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            : const SizedBox()
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  removeBrand() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    prefs.remove("brandId");
  }

  getBackgroundImage() {
    return SizedBox(
      width: MediaQuery.of(context).size.width * 0.15,
      child: Center(
        child: Column(
          children: [
            Container(
              child: Image.asset(
                "images/bangur_logo.png",
                width: MediaQuery.of(context).size.width * 0.5,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: Text(
                "Version: $version ($code)${environment != '' ? environment : ''}",
                style: const TextStyle(
                    color: Colors.grey,
                    fontWeight: FontWeight.bold,
                    fontSize: 13),
              ),
            ).alignCenter()
          ],
        ),
      ),
    );
  }
}
