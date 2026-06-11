import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/app_provider.dart';
import 'screens/home_screen.dart';

void main() {
  runApp(const CashMemoApp());
}

class CashMemoApp extends StatelessWidget {
  const CashMemoApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppProvider()),
      ],
      child: MaterialApp(
        title: 'MyCashCounter',
        theme: ThemeData(
          primarySwatch: Colors.blue,
          useMaterial3: false, // For standard looking dropdowns and inputs matching traditional apps
          appBarTheme: const AppBarTheme(
            backgroundColor: Colors.blue,
            foregroundColor: Colors.white,
          )
        ),
        home: HomeScreen(),
      ),
    );
  }
}
