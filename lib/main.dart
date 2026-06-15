import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/app_provider.dart';
import 'screens/home_screen.dart';

void main() {
  runApp(const CashMemoApp());
}

const Color primaryColor = Color(0xFF2A4250);

const LinearGradient metalGradient = LinearGradient(
  colors: [
    Color(0xFF2E3D48), // Dark steel
    Color(0xFF4A5F70), // Light steel/silver highlight
    Color(0xFF1E2A32), // Deep carbon
    Color(0xFF3C4E5C), // Slate grey
  ],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  stops: [0.0, 0.3, 0.7, 1.0],
);

final MaterialColor primaryColorMap = MaterialColor(
  0xFF2A4250,
  <int, Color>{
    50: const Color(0xFFECEFF1),
    100: const Color(0xFFCFD8DC),
    200: const Color(0xFFB0BEC5),
    300: const Color(0xFF90A4AE),
    400: const Color(0xFF78909C),
    500: const Color(0xFF2A4250),
    600: const Color(0xFF243A47),
    700: const Color(0xFF1F323E),
    800: const Color(0xFF1A2A35),
    900: const Color(0xFF111D25),
  },
);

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
          primarySwatch: primaryColorMap,
          primaryColor: primaryColor,
          scaffoldBackgroundColor: const Color(0xFFF0F2F4), // Premium light silver-grey background
          useMaterial3: false, // For standard looking dropdowns and inputs matching traditional apps
          appBarTheme: const AppBarTheme(
            backgroundColor: primaryColor,
            foregroundColor: Colors.white,
          ),
          inputDecorationTheme: const InputDecorationTheme(
            labelStyle: TextStyle(color: primaryColor),
            floatingLabelStyle: TextStyle(color: primaryColor),
            enabledBorder: OutlineInputBorder(
              borderSide: BorderSide(color: primaryColor, width: 1.0),
            ),
            focusedBorder: OutlineInputBorder(
              borderSide: BorderSide(color: primaryColor, width: 2.0),
            ),
            border: OutlineInputBorder(
              borderSide: BorderSide(color: primaryColor, width: 1.0),
            ),
          ),
        ),
        home: HomeScreen(),
      ),
    );
  }
}
