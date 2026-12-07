import 'package:flutter_test/flutter_test.dart';

import 'package:bitSave/core/config/app_config.dart';
import 'package:bitSave/core/network/api_service.dart';

void main() {
  test('ApiService returns local stubs while backend is disabled', () async {
    // This test documents the temporary UI-phase disconnect. Once the
    // backend is reconnected (AppConfig.backendEnabled = true) it no-ops.
    if (AppConfig.backendEnabled) return;

    final api = ApiService();

    final login = await api.call(
      method: HttpMethod.post,
      endpoint: AppConfig.loginEndpoint,
      protected: false,
    );
    expect(login.isSuccess, isTrue);
    expect(login.data['token'], isNotNull);

    final profile = await api.call(
      method: HttpMethod.get,
      endpoint: AppConfig.userMeEndpoint,
    );
    expect(profile.isSuccess, isTrue);
    expect(profile.data['email'], isNotNull);

    final goals = await api.call(
      method: HttpMethod.get,
      endpoint: AppConfig.goalsEndpoint,
    );
    expect(goals.isSuccess, isTrue);
    expect(goals.data, isA<List>());
  });
}
