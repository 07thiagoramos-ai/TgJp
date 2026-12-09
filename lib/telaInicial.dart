import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

const _categories = {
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

class TriviaApp extends StatefulWidget {
  const TriviaApp({super.key});

  @override
  State<TriviaApp> createState() => _TriviaAppState();
}

class _TriviaAppState extends State<TriviaApp> {
  final _random = Random();
  String? _topic;
  String? _text;
  String? _correct;
  List<String> _options = const [];
  String? _selected;

  @override
  void initState() {
    super.initState();
    carregar();
  }

  Future<void> carregar() async {
    setState(() {
      _text = null;
      _selected = null;
    });

    final ids = _categories.keys.toList();
    final id = ids[_random.nextInt(ids.length)];
    final res = await http.get(
      Uri.https('opentdb.com', '/api.php', {
        'amount': '1',
        'category': '$id',
        'encode': 'url3986',
      }),
    );
    final item = jsonDecode(res.body)['results'][0];
    final texts = await Future.wait([
      tradutor(Uri.decodeComponent(item['question'])),
      tradutor(Uri.decodeComponent(item['correct_answer'])),
      for (final w in item['incorrect_answers'])
        tradutor(Uri.decodeComponent(w)),
    ]);

    if (!mounted) return;
    setState(() {
      _topic = _categories[id];
      _text = texts[0];
      _correct = texts[1];
      _options = texts.sublist(1)..shuffle(_random);
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: cs.surfaceContainerLowest,
      appBar: AppBar(title: const Text('Trivia')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: _text == null
              ? const Center(child: CircularProgressIndicator())
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Chip(label: Text(_topic!)),
                    ),
                    const SizedBox(height: 8),
                    Card(
                      elevation: 0,
                      color: cs.primaryContainer,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(
                          _text!,
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(color: cs.onPrimaryContainer),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    for (var i = 0; i < _options.length; i++) ...[
                      Builder(
                        builder: (_) {
                          final opt = _options[i];
                          final right = _selected != null && opt == _correct;
                          final wrong = _selected == opt && opt != _correct;
                          return InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: _selected != null
                                ? null
                                : () => setState(() => _selected = opt),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: right
                                    ? Colors.green.shade100
                                    : wrong
                                        ? Colors.red.shade100
                                        : cs.surface,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: right
                                      ? Colors.green
                                      : wrong
                                          ? Colors.red
                                          : cs.outlineVariant,
                                  width: 1.5,
                                ),
                              ),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 14,
                                    backgroundColor: cs.secondaryContainer,
                                    child: Text(String.fromCharCode(65 + i)),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(child: Text(opt)),
                                  if (right)
                                    const Icon(
                                      Icons.check_circle,
                                      color: Colors.green,
                                    ),
                                  if (wrong)
                                    const Icon(Icons.cancel, color: Colors.red),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 10),
                    ],
                    const Spacer(),
                    FilledButton.icon(
                      onPressed: carregar,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Outra pergunta'),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
