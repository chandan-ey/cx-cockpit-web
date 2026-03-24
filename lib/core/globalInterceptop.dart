import 'dart:async';
import 'dart:io';

import 'package:crm_admin_portal/common/common_helpers.dart';
import 'package:crm_admin_portal/common/services/webStorage.dart';
import 'package:http_interceptor/http_interceptor.dart';

class GlobalInterceptor extends InterceptorContract {
  final WebStorage webStorage = WebStorage();
  final CommonHelpers commonHelpers = CommonHelpers();
  @override
  Future<BaseRequest> interceptRequest({required BaseRequest request}) async {
    try {
      String token = await webStorage.getAccessToken();
      request.headers[HttpHeaders.contentTypeHeader] = "application/json";
      request.headers[HttpHeaders.acceptHeader] = 'application/json';
      request.headers[HttpHeaders.authorizationHeader] = 'Bearer $token';
    } catch (e) {
      print(e);
    }
    return request;
  }

  @override
  Future<BaseResponse> interceptResponse(
      {required BaseResponse response}) async {
    if (response.statusCode == 200 || response.statusCode == 201) {
    } else if (response.statusCode == 503 ||
        response.headers['content-type'] == 'text/html') {
      commonHelpers.showMaintenanceDialog();
    } else {
      print("----- Response Code - ${response.statusCode} -----");
    }
    return response;
  }
}
