import 'package:flutter_test/flutter_test.dart';
import 'package:hayaa_main/core/Utils/app_routes.dart';
import 'package:hayaa_main/features/splash/views/splash_view.dart';

void main() {
  test('app routes register the splash screen', () {
    expect(appRoutes.containsKey(SplashView.id), isTrue);
  });
}
