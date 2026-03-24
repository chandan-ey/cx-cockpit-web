import 'dart:convert';
import 'dart:html' as html;
import 'dart:js' as js;
import 'dart:math';

import 'package:crm_admin_portal/common/extension.dart';
import 'package:crm_admin_portal/common/services/webStorage.dart';
import 'package:crm_admin_portal/core/injection_container.dart';
import 'package:crm_admin_portal/login/services/loginService.dart';
import 'package:crm_admin_portal/main.dart';
import 'package:crm_admin_portal/siteConfig/siteConfig.dart';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:flutter/material.dart' hide Key;
import 'package:form_field_validator/form_field_validator.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../common/common_helpers.dart';
import '../common/validationDialogs.dart';

class LoginEmail extends StatefulWidget {
  const LoginEmail({super.key});

  @override
  State<LoginEmail> createState() => _LoginEmailState();
}

class _LoginEmailState extends State<LoginEmail> {
  WebStorage webStorage = WebStorage();
  final LoginServices _loginService = LoginServices(sl<WebStorage>());
  final _formKey = GlobalKey<FormState>();
  final scaffoldKey = GlobalKey<ScaffoldState>();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  String? emailError = '';
  String? passwordError = '';
  bool? _isObscure;
  bool _isEdgeBrowser = false;
  ImageProvider connectHandshake =
      const AssetImage('images/cockpit_landing_min.png');
  String userType = 'dealer';
  FocusNode passwordFocusNode = FocusNode();
  static const _chars =
      'AaBbCcDdEeFfGgHhIiJjKkLlMmNnOoPpQqRrSsTtUuVvWwXxYyZz1234567890';
  final Random _rnd = Random();
  String _encyrptedString = '';
  final key = enc.Key.fromUtf8('K9uGGpwhTwfT3QHR'); // 4f1aaae66406e358
  String version = '';
  String code = '';
  String environment = '';

  @override
  void initState() {
    super.initState();
    _detectBrowser();
    getPackageInfo();
    setState(() {
      _isObscure = true;
      emailError = '';
      passwordError = '';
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

  String getRandomString(int length) {
    const ch = 'AaBbCcDdEeFfGgHhIiJjKkLlMmNnOoPpQqRrSsTtUuVvWwXxYyZz';
    Random r = Random();
    return String.fromCharCodes(
        Iterable.generate(length, (_) => ch.codeUnitAt(r.nextInt(ch.length))));
  }

  submitLoginWithPassword() async {
    Future.delayed(Duration.zero, () {
      showLoaderDialog(context, 'Checking Server...');
    });
    String emailAddress = _email.text;
    String passwordText = _password.text;
    String ivLocal = getRandomString(16);
    String encryptedPassword = encryptingData(passwordText, ivLocal);
    String passwordForBackend = '$encryptedPassword:ivString:$ivLocal';

    final serverDown = await _loginService.checkServerDown();
    if (serverDown) {
      if (context.mounted) {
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
                type: 'maintenance',
                text: 'Server is Offline',
                desc: 'Server is under maintenance. Try again after sometime.',
                route: '',
              ),
            );
          },
        );
      }
    } else {
      if (context.mounted) {}
      closeLoaderDialog(context);
      showLoaderDialog(context, 'Logging in User...');
      final loginResponse =
          await _loginService.loginUser(emailAddress, passwordForBackend);
      if (loginResponse['access_token'] != null) {
        if (context.mounted) {}
        closeLoaderDialog(context);
        showLoaderDialog(context, 'Loading Profile Data...');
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
              permissionsString =
                  json.encode(profileDetails['userModuleAccess']);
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
    }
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
            child: Stack(
              children: [
                Positioned(
                  bottom: MediaQuery.of(context).size.height * 0.13,
                  left: MediaQuery.of(context).size.width * 0.08,
                  child: getBackgroundImage(),
                ),
                Positioned(
                  bottom: MediaQuery.of(context).size.height * 0.06,
                  right: MediaQuery.of(context).size.width * 0.06,
                  child: SizedBox(
                    width: MediaQuery.of(context).size.width * 0.20,
                    child: Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          TextFormField(
                            textInputAction: TextInputAction.next,
                            keyboardType: TextInputType.text,
                            controller: _email,
                            validator: MultiValidator(
                              [
                                RequiredValidator(
                                    errorText: 'Please enter email Id'),
                                EmailValidator(
                                    errorText: 'Please enter valid email Id')
                              ],
                            ).call,
                            decoration: CommonHelpers.loginFieldDecoration(
                              hint: "Enter email Id",
                              prefixIcon: Icons.mail_outline,
                            ),
                          ),
                          const SizedBox(
                            height: 15.0,
                          ),
                          TextFormField(
                            focusNode: passwordFocusNode,
                            onChanged: _isEdgeBrowser
                                ? (_) async {
                                    fixEdgePasswordRevealButton(
                                        passwordFocusNode);
                                  }
                                : null,
                            onFieldSubmitted: (_) async {
                              if (_formKey.currentState!.validate()) {
                              } else {
                                CommonHelpers.showToast(
                                    "Please accept our privacy policy to proceed");
                              }
                            },
                            controller: _password,
                            obscureText: _isObscure!,
                            validator: RequiredValidator(
                              errorText: 'Please enter password.',
                            ).call,
                            decoration: CommonHelpers.loginFieldDecoration(
                              hint: "Enter Password",
                              onSuffixPressed: () {
                                _isObscure = !_isObscure!;
                                setState(() {});
                              },
                              suffixIcon: _isObscure!
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              prefixIcon: Icons.lock_open,
                            ),
                          ),
                          const SizedBox(
                            height: 15.0,
                          ),
                          ElevatedButton(
                            style: CommonHelpers.elevatedButtonLoginStyle,
                            onPressed: () async {
                              if (_formKey.currentState!.validate()) {
                                await submitLoginWithPassword();
                                //context.go('/dashboard');
                              }
                            },
                            child: const Text("Log In"),
                          ),
                          const SizedBox(
                            height: 15.0,
                          ),
                          Wrap(
                            children: [
                              SizedBox(
                                width: MediaQuery.of(context).size.width * 1,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    MouseRegion(
                                      cursor: SystemMouseCursors.click,
                                      child: GestureDetector(
                                        onTap: () {
                                          context.go('/login');
                                        },
                                        child: const Text(
                                          "Login with SSO",
                                          style: TextStyle(
                                            color: Colors.blue,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ).alignRight(),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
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
