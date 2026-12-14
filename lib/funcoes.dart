import 'package:http/http.dart' as http;
import 'dart:convert';

const categorias = {
  9: 'Gerais',
  23: 'História',
  22: 'Geografia',
  17: 'Quí / Bio / Física',
  19: 'Matemática',
  25: 'Arte',
  20: 'Mitologia',
};

Future<String> tradutor(String text) async {
  final clean = text.trim();
  if (clean.isEmpty) return text;
  final res = await http.get(
    Uri.https('api.mymemory.translated.net', '/get', {
      'q': clean,
      'langpair': 'en|pt-BR',
    }),
  );
  if (res.statusCode != 200) return text;
  final body = jsonDecode(res.body);
  if (int.tryParse('${body['responseStatus']}') != 200) return text;
  final out = body['responseData']?['translatedText'];
  return out is String && out.isNotEmpty ? out : text;
}