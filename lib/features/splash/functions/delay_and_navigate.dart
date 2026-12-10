import 'package:flutter/material.dart';
import 'package:hayaa_main/core/Utils/local_store.dart';
import 'package:hayaa_main/features/home/views/home_view.dart';
import '../../auth/choice between registration and login/views/choice_between_registration_and_login_view.dart';

void delayAndNavigate(BuildContext context) {
  Future.delayed(const Duration(seconds: 4)).then((_) async {
    final user = await LocalStore.instance.currentUser();
    if (!context.mounted) return;
    Navigator.pushReplacementNamed(
      context,
      user == null ? ChoiceBetweenRegistrationAndLogin.id : HomeView.id,
    );
  });
}
