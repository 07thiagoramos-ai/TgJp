import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CartaoVisual {
  String categoria;
  String dificuldade;
  String pergunta;
  String respostaCerta;
  String urlImagem;
  int acertosNoMomento;
  int errosNoMomento;

  CartaoVisual({
    required this.categoria,
    required this.dificuldade,
    required this.pergunta,
    required this.respostaCerta,
    required this.urlImagem,
    required this.acertosNoMomento,
    required this.errosNoMomento,
  });
}

class Placar extends ChangeNotifier {
  static var instancia = Placar();

  int acertos = 0;
  int erros = 0;
  List<CartaoVisual> cartoes = [];

  Future<void> carregar() async {
    var preferencias = await SharedPreferences.getInstance();
    var salvoAcertos = preferencias.getInt('acertos');
    var salvoErros = preferencias.getInt('erros');

    if (salvoAcertos != null) {
      acertos = salvoAcertos;
    } else {
      acertos = 0;
    }

    if (salvoErros != null) {
      erros = salvoErros;
    } else {
      erros = 0;
    }

    notifyListeners();
  }

  Future<void> registrar(bool acertou) async {
    if (acertou) {
      acertos++;
    } else {
      erros++;
    }
    notifyListeners();
    var preferencias = await SharedPreferences.getInstance();
    await preferencias.setInt('acertos', acertos);
    await preferencias.setInt('erros', erros);
  }

  void adicionarCartao(CartaoVisual cartao) {
    cartoes.insert(0, cartao);
    notifyListeners();
  }
}