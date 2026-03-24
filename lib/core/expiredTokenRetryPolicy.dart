import 'dart:async';

import 'package:crm_admin_portal/common/services/webStorage.dart';
import 'package:http_interceptor/http_interceptor.dart';

import '../login/services/loginService.dart';
import 'injection_container.dart';

class ExpiredTokenRetryPolicy extends RetryPolicy {
  ExpiredTokenRetryPolicy();

  final LoginServices _loginService = LoginServices(sl<WebStorage>());
  final WebStorage webStorage = WebStorage();

  @override
  int get maxRetryAttempts => 1;

  @override
  FutureOr<bool> shouldAttemptRetryOnException(
          Exception reason, BaseRequest request) =>
      true;

  @override
  Future<bool> shouldAttemptRetryOnResponse(BaseResponse response) async {
    if (response.statusCode == 401 || response.statusCode == 502) {
      print('---------- Retry -----------');
      print('${response.statusCode}');
      final bool isRefreshedToken =
          await _loginService.getRefreshTokenFromAccessToken();
      if (isRefreshedToken) {
        return true;
      } else {
        final bool softLogin = await _loginService.userLoginBackground();
        if (softLogin) {
          return true;
        } else {
          return false;
        }
      }
    } else {
      return false;
    }
  }
}
