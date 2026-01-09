import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

// Utilise une fonction pour obtenir les config API au lieu d'une variable globale fixe
// Cela garantit que dotenv.env est lu au moment de l'appel
Map<String, Api> get apis => {
  'groq': Api(
    apiKey: dotenv.env['GROQ_API_KEY'] ?? '', 
    url: "https://api.groq.com/openai/v1/chat/completions"
  ),
  'mistral': Api(
    apiKey: dotenv.env["MISTRAL_API_KEY"] ?? "", 
    url: "https://api.mistral.ai/v1/chat/completions"
  ),
};

class Api {
  final String apiKey;
  final String url;
  const Api({required this.apiKey, required this.url});
}

Future<String> sendMessageToAi(
  String aiProvider,
  String model,
  String message,
) async {
  // On récupère la config spécifique au fournisseur choisi
  final config = apis[aiProvider];

  if (config == null || config.apiKey.isEmpty) {
    throw Exception('Configuration manquante pour $aiProvider. Vérifie ton fichier .env');
  }

  final response = await http.post(
    Uri.parse(config.url),
    headers: {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer ${config.apiKey}'
    },
    body: jsonEncode({
      'model': model,
      'messages': [ // Attention : pour Mistral/Groq c'est souvent "messages" avec un 's'
        {"role": "user", "content": message}
      ],
    }),
  );

  if (response.statusCode == 200) {
    final data = jsonDecode(response.body);
    // Note : Le chemin du JSON dépend de l'API (souvent data['choices'][0]['message']['content'])
    return data['choices'][0]['message']['content']; 
  } else {
    throw Exception('Erreur de communication avec l\'IA');
  }
}