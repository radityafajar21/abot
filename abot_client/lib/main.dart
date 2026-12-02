import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const ABotApp());
}

class ABotApp extends StatelessWidget {
  const ABotApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ABot Client',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF075E54)),
        useMaterial3: true,
      ),
      home: const ChatScreen(),
    );
  }
}

// Model sederhana untuk pesan chat
class ChatMessage {
  final String text;
  final bool isUser;

  ChatMessage({required this.text, required this.isUser});
}

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<ChatMessage> _messages = [];
  bool _isLoading = false;

  // Sesuaikan URL dan Port dengan server PHP kamu:
  // - Gunakan 'http://localhost:8080/index.php' jika dijalankan di Flutter Web (Chrome)
  // - Gunakan 'http://10.0.2.2:8080/index.php' jika dijalankan di Emulator Android
  static const String _apiUrl = 'http://localhost:8080/index.php';

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isLoading) return;

    setState(() {
      _messages.add(ChatMessage(text: text, isUser: true));
      _isLoading = true;
    });
    _messageController.clear();
    _scrollToBottom();

    try {
      // Melakukan HTTP POST request ke server PHP dengan timeout 10 detik
      final response = await http
          .post(
            Uri.parse(_apiUrl),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'message': text}),
          )
          .timeout(const Duration(seconds: 10));

      // Logging aman (hanya mencatat status code, bukan isi pesan sensitif)
      debugPrint('Response status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        // Menyesuaikan key JSON balasan dari server PHP ('response' atau 'reply')
        final botReply = data['response'] ??
            data['reply'] ??
            'Format balasan server tidak dikenali.';

        setState(() {
          _messages.add(ChatMessage(text: botReply.toString(), isUser: false));
        });
      } else {
        throw Exception('HTTP Error: ${response.statusCode}');
      }
    } on TimeoutException {
      _addErrorMessage('Request timeout. Server terlalu lama merespons.');
    } on SocketException {
      _addErrorMessage('Gagal terhubung ke server. Pastikan PHP server aktif.');
    } catch (e) {
      _addErrorMessage('Terjadi kesalahan: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
      _scrollToBottom();
    }
  }

  void _addErrorMessage(String errorText) {
    setState(() {
      _messages.add(ChatMessage(text: errorText, isUser: false));
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          'ABot Chat Client',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
        ),
        backgroundColor: const Color(0xFF075E54),
      ),
      body: Column(
        children: [
          // Daftar Pesan menggunakan ListView.builder
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];
                return Align(
                  alignment:
                      msg.isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    padding: msg.isUser
                        ? const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10)
                        : const EdgeInsets.symmetric(vertical: 4),
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.78,
                    ),
                    decoration: msg.isUser
                        ? BoxDecoration(
                            color: const Color(0xFFDCF8C6),
                            borderRadius: BorderRadius.circular(10),
                          )
                        : null,
                    child: Text(
                      msg.text,
                      style: const TextStyle(
                        fontSize: 15,
                        color: Color(0xFF111B21),
                        height: 1.4,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // Indikator loading saat menunggu balasan API
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'ABot sedang mengetik...',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ),
            ),

          // Kolom Input Pesan
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFF0F2F5),
              border: Border(top: BorderSide(color: Colors.grey.shade300)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _sendMessage(),
                    decoration: InputDecoration(
                      hintText: 'Tulis pesan...',
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(6),
                        borderSide: BorderSide(color: Colors.grey.shade400),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(6),
                        borderSide: BorderSide(color: Colors.grey.shade400),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: _sendMessage,
                  icon: const Icon(Icons.send, color: Color(0xFF075E54)),
                  tooltip: 'Kirim',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}