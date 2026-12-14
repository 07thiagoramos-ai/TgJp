import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_application_1/foto_perfil.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'placar.dart';

var categorias = {
  9: 'Gerais',
  23: 'História',
  22: 'Geografia',
  17: 'Quí / Bio / Física',
  19: 'Matemática',
  25: 'Arte',
  20: 'Mitologia',
};

Future<String> tradutor(String text) async {
  var clean = text.trim();
  if (clean.isEmpty) {
    return text;
  }
  var res = await http.get(
    Uri.https('api.mymemory.translated.net', '/get', {
      'q': clean,
      'langpair': 'en|pt-BR',
    }),
  );
  if (res.statusCode != 200) {
    return text;
  }
  var body = jsonDecode(res.body);
  if (int.tryParse('${body['responseStatus']}') != 200) {
    return text;
  }
  var out = body['responseData']?['translatedText'];
  if (out is String && out.isNotEmpty) {
    return out;
  }
  return text;
}

class TelaInicial extends StatefulWidget {
  const TelaInicial({super.key});

  @override
  State<TelaInicial> createState() => _TelaInicialState();
}

class _TelaInicialState extends State<TelaInicial> {
  String? assunto;
  String? dificuldadeApi;
  String? pergunta;
  String? respostaCerta;
  List<String> opcoes = [];
  String? escolhida;
  bool enviandoCartao = false;
  int aba = 0;

  @override
  void initState() {
    super.initState();
    carregar();
  }

  Future<void> carregar() async {
    setState(() {
      pergunta = null;
      escolhida = null;
      enviandoCartao = false;
    });

    var id = (categorias.keys.toList()..shuffle()).first;
    var resposta = await http.get(
      Uri.https('opentdb.com', '/api.php', {
        'amount': '1',
        'category': '$id',
        'difficulty': 'easy',
        'encode': 'url3986',
      }),
    );
    var item = jsonDecode(resposta.body)['results'][0];
    var dificuldadeBruta = Uri.decodeComponent('${item['difficulty']}');

    var textos = await Future.wait([
      tradutor(Uri.decodeComponent(item['question'])),
      tradutor(Uri.decodeComponent(item['correct_answer'])),
      for (var incorreta in item['incorrect_answers'])
        tradutor(Uri.decodeComponent(incorreta)),
    ]);

    setState(() {
      assunto = categorias[id];
      dificuldadeApi = dificuldadeBruta;
      pergunta = textos[0];
      respostaCerta = textos[1];
      opcoes = textos.sublist(1)..shuffle();
    });
  }

  Future<void> criarCartaoVisual() async {
    if (pergunta == null || respostaCerta == null || enviandoCartao) {
      return;
    }

    var imagem = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (imagem == null) {
      return;
    }

    setState(() {
      enviandoCartao = true;
    });

    var caminho = 'cartoes_quiz/${DateTime.now().millisecondsSinceEpoch}.jpg';
    var armazenamento = Supabase.instance.client.storage.from('imagem');

    var tipoMime = 'image/jpeg';
    if (imagem.mimeType != null) {
      tipoMime = imagem.mimeType!;
    }

    await armazenamento.uploadBinary(
      caminho,
      await imagem.readAsBytes(),
      fileOptions: FileOptions(contentType: tipoMime),
    );

    var urlPublica = armazenamento.getPublicUrl(caminho);

    var categoriaTexto = 'Geral';
    if (assunto != null) {
      categoriaTexto = assunto!;
    }

    var dificuldadeTexto = 'easy';
    if (dificuldadeApi != null) {
      dificuldadeTexto = dificuldadeApi!;
    }

    Placar.instancia.adicionarCartao(
      CartaoVisual(
        categoria: categoriaTexto,
        dificuldade: dificuldadeTexto,
        pergunta: pergunta!,
        respostaCerta: respostaCerta!,
        urlImagem: urlPublica,
        acertosNoMomento: Placar.instancia.acertos,
        errosNoMomento: Placar.instancia.erros,
      ),
    );

    setState(() {
      enviandoCartao = false;
      aba = 1;
    });

    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Cartão visual criado com imagem')),
    );
  }

  @override
  Widget build(BuildContext context) {
    var tituloAppBar = 'Perfil';
    if (aba == 0) {
      tituloAppBar = 'Trivia';
    } else if (aba == 1) {
      tituloAppBar = 'Cartões';
    }

    return Scaffold(
      appBar: AppBar(title: Text(tituloAppBar)),
      body: IndexedStack(
        index: aba,
        children: [
          construirTrivia(),
          construirCartoesVisuais(),
          TelaPerfil(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: aba,
        onDestinationSelected: (indice) {
          setState(() {
            aba = indice;
          });
        },
        destinations: [
          NavigationDestination(icon: Icon(Icons.quiz), label: 'Trivia'),
          NavigationDestination(icon: Icon(Icons.style), label: 'Cartões'),
          NavigationDestination(icon: Icon(Icons.person), label: 'Perfil'),
        ],
      ),
    );
  }

  Widget construirTrivia() {
    if (pergunta == null) {
      return Center(child: CircularProgressIndicator());
    }

    var textoBotaoCartao = 'Criar cartão visual';
    if (enviandoCartao) {
      textoBotaoCartao = 'Enviando imagem...';
    }

    VoidCallback? aoCriarCartao;
    if (!enviandoCartao) {
      aoCriarCartao = criarCartaoVisual;
    }

    return SingleChildScrollView(
      padding: EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('$assunto • Dificuldade: $dificuldadeApi'),

          SizedBox(height: 8),

          Text(pergunta!, style: TextStyle(fontSize: 22)),

          SizedBox(height: 20),

          for (var opcao in opcoes) construirOpcao(opcao),

          SizedBox(height: 16),

          OutlinedButton.icon(
            onPressed: aoCriarCartao,
            icon: Icon(Icons.add_photo_alternate),
            label: Text(textoBotaoCartao),
          ),

          SizedBox(height: 10),
          
          FilledButton(
            onPressed: carregar,
            child: Text('Outra pergunta'),
          ),
        ],
      ),
    );
  }

  Widget construirCartoesVisuais() {
    return ListenableBuilder(
      listenable: Placar.instancia,
      builder: (context, _) {
        var lista = Placar.instancia.cartoes;
        if (lista.isEmpty) {
          return Center(
            child: Text('Nenhum cartão visual criado ainda.'),
          );
        }

        return ListView(
          padding: EdgeInsets.all(16),
          children: [
            for (var cartao in lista)
              Card(
                margin: EdgeInsets.only(bottom: 16),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Image.network(
                      cartao.urlImagem,
                      height: 190,
                      fit: BoxFit.cover,
                    ),
                    Padding(
                      padding: EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${cartao.categoria} • ${cartao.dificuldade}',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          SizedBox(height: 6),
                          Text(
                            cartao.pergunta,
                            style: TextStyle(fontSize: 16),
                          ),
                          SizedBox(height: 6),
                          Text('Resposta certa: ${cartao.respostaCerta}'),
                          SizedBox(height: 8),
                          Text(
                            'Placar no cartão: ${cartao.acertosNoMomento} acertos / ${cartao.errosNoMomento} erros',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  Widget construirOpcao(String opcao) {
    var certa = false;
    if (escolhida != null && opcao == respostaCerta) {
      certa = true;
    }

    var errada = false;
    if (escolhida == opcao && opcao != respostaCerta) {
      errada = true;
    }

    var corFundo = Colors.grey.shade200;
    if (certa) {
      corFundo = Colors.green.shade100;
    } else if (errada) {
      corFundo = Colors.red.shade100;
    }

    Widget? iconeFinal;
    if (certa) {
      iconeFinal = Icon(Icons.check_circle, color: Colors.green);
    } else if (errada) {
      iconeFinal = Icon(Icons.cancel, color: Colors.red);
    }

    VoidCallback? aoClicar;
    if (escolhida == null) {
      aoClicar = () {
        setState(() {
          escolhida = opcao;
        });
        Placar.instancia.registrar(opcao == respostaCerta);
      };
    }

    return Padding(
      padding: EdgeInsets.only(bottom: 8),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        tileColor: corFundo,
        title: Text(opcao),
        trailing: iconeFinal,
        onTap: aoClicar,
      ),
    );
  }
}