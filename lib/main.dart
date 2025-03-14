import 'package:flutter/material.dart';
// import 'package:websonix/pages/becomesuperfan.dart';
// import 'package:websonix/pages/login/signup.dart';
// import 'package:websonix/pages/login/superlistner.dart';
// import 'package:websonix/pages/reward.dart';
// import 'package:websonix/pages/superListenerScreen.dart';
// import 'package:websonix/pages/superartist.dart';
// import 'package:websonix/pages/superfan.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'pages/tabs2.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    name: "Websonix",
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Demo',
      theme: ThemeData(
        textTheme: TextTheme(
            bodyLarge: TextStyle(color: Colors.white),
            bodyMedium: TextStyle(color: Colors.white),
            bodySmall: TextStyle(color: Colors.white)),
        appBarTheme: AppBarTheme(
            color: Color(0xff140a20),
            titleTextStyle: TextStyle(color: Colors.white),
            iconTheme: IconThemeData(color: Colors.white)),
        scaffoldBackgroundColor: Color(0xFF140A20),
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      debugShowCheckedModeBanner: false,
      home: TabsScreen(),
      // home: MusicApp(),
    );
  }
}
