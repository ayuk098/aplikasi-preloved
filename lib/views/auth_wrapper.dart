import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:project_akhir_preloved/views/login.dart';
import 'package:project_akhir_preloved/views/main_screen.dart';

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    final sessionBox = Hive.box('session_box');

    return ValueListenableBuilder(
      valueListenable: sessionBox.listenable(),
      builder: (context, box, widget) {
        final user = box.get('current_user');

        if (user != null) {
          return const MainScreen();
        } else {
          return const LoginScreen();
        }
      },
    );
  }
}
