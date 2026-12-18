import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app/app.dart';
import 'providers/auth_provider.dart';
import 'providers/finance_provider.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => FinanceProvider()),
        ChangeNotifierProvider(
          create: (context) =>
              AuthProvider(onLoggedOut: context.read<FinanceProvider>().clear)
                ..initialize(),
        ),
      ],
      child: const TimiPftApp(),
    ),
  );
}
