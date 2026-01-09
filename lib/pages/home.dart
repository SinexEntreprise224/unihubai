import 'package:firebase_auth/firebase_auth.dart';
import 'package:unihubai/database/database.dart';
import 'package:flutter/material.dart';
import 'package:unihubai/api/api.dart';

// --- MODELS ---
class Ai {
  final String name, creator, model;
  final IconData icon;
  final Color color;
  const Ai({required this.name, required this.creator, required this.model, required this.icon, required this.color});
}

class Message {
  final String content, role;
  final String? aiProvider;
  const Message({required this.content, required this.role, this.aiProvider});
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  int? _currentConversationId;
  Ai? _selectedAi;
  bool _isLoading = false;

  final List<Ai> _aiList = const [
    Ai(name: 'Gemini', creator: 'google', model: 'gemini-1.5-flash', icon: Icons.android, color: Colors.blue),
    Ai(name: 'Llama', creator: 'groq', model: 'llama-3.3-70b-versatile', icon: Icons.psychology, color: Colors.orange),
    Ai(name: 'Mistral', creator: 'mistral', model: 'mistral-large-latest', icon: Icons.cloud, color: Colors.green),
  ];

  @override
  void initState() {
    super.initState();
    _selectedAi = _aiList.first;
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // AUTO-SCROLL SIMPLE
  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
      });
    }
  }

  Future<void> _processMessage() async {
    if (_isLoading || _messageController.text.trim().isEmpty) return;

    final String prompt = _messageController.text.trim();
    _messageController.clear();
    setState(() => _isLoading = true);

    try {
      final db = await DatabaseHelper.database;
      _currentConversationId ??= await db.insert('conversations', {
        'title': prompt.length > 20 ? '${prompt.substring(0, 17)}...' : prompt,
        'created_at': DateTime.now().toIso8601String(),
      });

      await db.insert('message', {
        'conversation_id': _currentConversationId,
        'content': prompt,
        'role': 'user',
        'created_at': DateTime.now().toIso8601String(),
      });

      setState(() {}); // Refresh pour afficher le message user

      final String response = await sendMessageToAi(_selectedAi!.creator, _selectedAi!.model, prompt);

      await db.insert('message', {
        'conversation_id': _currentConversationId,
        'content': response,
        'role': 'assistant',
        'ai_provider': _selectedAi!.name,
        'created_at': DateTime.now().toIso8601String(),
      });

      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("UniHub AI"),
        actions: [
          IconButton(onPressed: () => FirebaseAuth.instance.signOut(), icon: const Icon(Icons.exit_to_app)),
        ],
      ),
      body: Column(
        children: [
          // LISTE DES MESSAGES
          Expanded(
            child: _currentConversationId == null 
              ? const Center(child: Text("Nouvelle discussion"))
              : FutureBuilder<List<Message>>(
                  future: _loadMessages(),
                  builder: (context, snapshot) {
                    final messages = snapshot.data ?? [];
                    if (messages.isNotEmpty) _scrollToBottom();
                    return ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.all(10),
                      itemCount: messages.length,
                      itemBuilder: (context, index) => _BasicBubble(message: messages[index]),
                    );
                  },
                ),
          ),

          // ZONE D'INTERACTION MINIMALISTE
          if (_isLoading) const LinearProgressIndicator(),
          Container(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              children: [
                // Sélecteur simple
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: _aiList.map((ai) => ChoiceChip(
                    label: Text(ai.name),
                    selected: _selectedAi == ai,
                    onSelected: (val) => setState(() => _selectedAi = ai),
                  )).toList(),
                ),
                // Champ de saisie
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _messageController,
                        decoration: const InputDecoration(hintText: "Saisir message..."),
                        onSubmitted: (_) => _processMessage(),
                      ),
                    ),
                    IconButton(onPressed: _processMessage, icon: const Icon(Icons.send)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<List<Message>> _loadMessages() async {
    final db = await DatabaseHelper.database;
    final results = await db.query('message', where: 'conversation_id = ?', whereArgs: [_currentConversationId], orderBy: 'created_at ASC');
    return results.map((e) => Message(content: e['content'] as String, role: e['role'] as String)).toList();
  }
}

// BULLE DE CHAT BASIQUE
class _BasicBubble extends StatelessWidget {
  final Message message;
  const _BasicBubble({required this.message});

  @override
  Widget build(BuildContext context) {
    final bool isUser = message.role == 'user';
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 5),
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: isUser ? Colors.blueGrey[800] : Colors.grey[900],
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(message.content, style: const TextStyle(color: Colors.white)),
      ),
    );
  }
}