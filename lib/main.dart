import 'package:flutter/material.dart';
import 'package:flutter_application_1/placar.dart';
import 'package:flutter_application_1/telaInicial.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: 'https://ttvezmfbodylhhvurers.supabase.co',
    anonKey: 'sb_publishable_yPRbbDGqPXGx6f0KvKpZew_nf6mvitM',
  );
  await Placar.instancia.carregar();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Thiaguismo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(primaryColor: Colors.green),
      home: TelaInicial(),
    );
  }
}