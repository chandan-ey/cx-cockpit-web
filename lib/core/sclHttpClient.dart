import 'package:crm_admin_portal/core/expiredTokenRetryPolicy.dart';
import 'package:http/browser_client.dart';
import 'package:http_interceptor/http/intercepted_http.dart';

import 'globalInterceptop.dart';

class SclHttpClient {
  static getHttpClient() {
    return InterceptedHttp.build(
      interceptors: [
        GlobalInterceptor(),
      ],
      retryPolicy: ExpiredTokenRetryPolicy(),
      client: BrowserClient(),
    );
  }
}
