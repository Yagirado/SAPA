import 'package:flutter/material.dart';
import 'package:sapa/bottom/bottom.dart';
import 'package:sapa/login/identity.dart';
import 'package:sapa/login/login.dart';
import 'package:sapa/services/session_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final sessionRestored = await sessionService.restoreSession();
  runApp(MyApp(sessionRestored: sessionRestored));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, required this.sessionRestored});

  final bool sessionRestored;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SAPA',
      theme: ThemeData(fontFamily: 'PlusJakartaSans'),
      home: !sessionRestored
          ? const Login()
          : sessionService.needsIdentityCompletion
          ? const Identity()
          : const Bottom(),
    );
  }
}
