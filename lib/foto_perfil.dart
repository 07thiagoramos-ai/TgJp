import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'placar.dart';

class TelaPerfil extends StatefulWidget {
  const TelaPerfil({super.key});

  @override
  State<TelaPerfil> createState() => _TelaPerfilState();
}

class _TelaPerfilState extends State<TelaPerfil> {
  String? urlFoto;

  Future<void> _escolherFoto() async {
    var imagem = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (imagem == null) {
      return;
    }

    var caminho = 'foto_usuario/${DateTime.now().millisecondsSinceEpoch}.jpg';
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

    setState(() {
      urlFoto = armazenamento.getPublicUrl(caminho);
    });
  }

  @override
  Widget build(BuildContext context) {
    ImageProvider? imagemFundo;
    Widget? filhoAvatar = Icon(Icons.add_a_photo, size: 36);

    if (urlFoto != null) {
      imagemFundo = NetworkImage(urlFoto!);
      filhoAvatar = null;
    }

    return ListenableBuilder(
      listenable: Placar.instancia,
      builder: (context, _) {
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              GestureDetector(
                onTap: _escolherFoto,
                child: CircleAvatar(
                  radius: 84,
                  backgroundImage: imagemFundo,
                  child: filhoAvatar,
                ),
              ),
              SizedBox(height: 32),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 150,
                    padding: EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.green.shade100,
                      border: Border.all(color: Colors.green, width: 2),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      children: [
                        Text('Acertos', style: TextStyle(fontSize: 18)),
                        SizedBox(height: 10),
                        Text(
                          '${Placar.instancia.acertos}',
                          style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 28),
                  Container(
                    width: 150,
                    padding: EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.red.shade100,
                      border: Border.all(color: Colors.red, width: 2),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      children: [
                        Text('Erros', style: TextStyle(fontSize: 18)),
                        SizedBox(height: 10),
                        Text(
                          '${Placar.instancia.erros}',
                          style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}