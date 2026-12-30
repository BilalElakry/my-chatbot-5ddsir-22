import 'dart:async';
import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'geminiApi.dart';
import 'app_drawer.dart';
import 'app_bottom_nav.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AssistantVocal extends StatefulWidget {
  const AssistantVocal({super.key});

  @override
  State<AssistantVocal> createState() => _AssistantVocalState();
}

class _AssistantVocalState extends State<AssistantVocal> {
  final SpeechToText _speechToText = SpeechToText();
  final GeminiApiService _geminiService = GeminiApiService();
  final TextEditingController _textController = TextEditingController();

  // StreamController emits the updated message list to StreamBuilder
  final StreamController<List<({String text, bool isUser})>> _messagesController =
  StreamController<List<({String text, bool isUser})>>.broadcast();

  final List<({String text, bool isUser})> _messages = [];
  bool _speechEnabled = false;
  bool _isLoading = false;
  String _lastWords = '';

  @override
  void initState() {
    super.initState();
    _initSpeech();
  }

  Future<void> _initSpeech() async {
    try {
      _speechEnabled = await _speechToText.initialize();
    } catch (e) {
      _speechEnabled = false;
    }
    if (mounted) setState(() {});
  }

  void _startListening() async {
    if (!_speechEnabled) await _initSpeech();
    if (!_speechEnabled) return;

    setState(() => _lastWords = '');
    await _speechToText.listen(onResult: _onSpeechResult);
    setState(() {});
  }

  void _stopListening() async {
    await _speechToText.stop();
    setState(() {});
  }

  void _onSpeechResult(SpeechRecognitionResult result) {
    setState(() {
      _lastWords = result.recognizedWords;
    });

    if (result.finalResult && _lastWords.trim().isNotEmpty) {
      final spokenText = _lastWords;
      setState(() => _lastWords = '');
      _askGemini(spokenText);
    }
  }

  Future<void> _askGemini(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || _isLoading) return;

    _messages.add((text: trimmed, isUser: true));
    _messages.add((text: '', isUser: false)); // Placeholder for streamed reply
    _messagesController.add(List.unmodifiable(_messages));

    setState(() => _isLoading = true);
    _textController.clear();

    final replyIndex = _messages.length - 1;
    final buffer = StringBuffer();

    try {
      await for (final chunk in _geminiService.sendMessage(trimmed)) {
        buffer.write(chunk);
        _messages[replyIndex] = (text: buffer.toString(), isUser: false);
        _messagesController.add(List.unmodifiable(_messages));
      }
    } catch (e) {
      _messages[replyIndex] = (text: e.toString(), isUser: false);
      _messagesController.add(List.unmodifiable(_messages));
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    _messagesController.close();
    super.dispose();
  }

  Future<void> _handleLogout() async {
    _geminiService.clearHistory();
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.pushReplacementNamed(context, '/login');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Assistant Vocal'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: _handleLogout,
          ),
        ],
      ),
      drawer: AppDrawer(
        onClearConversation: () {
          _messages.clear();
          _geminiService.clearHistory();
          _messagesController.add(List.unmodifiable(_messages));
        },
        onLogout: _handleLogout,
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<({String text, bool isUser})>>(
              stream: _messagesController.stream,
              initialData: _messages,
              builder: (context, snapshot) {
                final messages = snapshot.data ?? [];

                if (messages.isEmpty) {
                  return Center(
                    child: Text(
                      _speechEnabled
                          ? 'Tap the microphone or type a message...'
                          : 'Speech unavailable on this browser. Type below to chat.',
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final msg = messages[index];
                    return Align(
                      alignment: msg.isUser
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        padding: const EdgeInsets.all(12),
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * 0.75,
                        ),
                        decoration: BoxDecoration(
                          color: msg.isUser
                              ? Colors.deepPurple
                              : Colors.grey.shade200,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          msg.text.isEmpty ? '...' : msg.text,
                          style: TextStyle(
                            color: msg.isUser ? Colors.white : Colors.black87,
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          if (_speechToText.isListening)
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Text(
                _lastWords.isEmpty ? 'Listening...' : _lastWords,
                style: const TextStyle(fontStyle: FontStyle.italic),
              ),
            ),
          if (_isLoading) const LinearProgressIndicator(),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _textController,
                    decoration: const InputDecoration(
                      hintText: 'Ask Gemini...',
                      border: OutlineInputBorder(),
                    ),
                    onSubmitted: _askGemini,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.send),
                  onPressed: () => _askGemini(_textController.text),
                ),
                FloatingActionButton.small(
                  onPressed: _speechToText.isNotListening
                      ? _startListening
                      : _stopListening,
                  tooltip: 'Listen',
                  child: Icon(
                    _speechToText.isNotListening ? Icons.mic_off : Icons.mic,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: const AppBottomNav(currentIndex: 0),
    );
  }
}