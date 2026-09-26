import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:provider/provider.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:permission_handler/permission_handler.dart';
import 'ai_service.dart';
import 'theme_provider.dart';
import 'language_provider.dart';
import 'models/diagnosis.dart';
import 'services/diagnosis_service.dart';
import 'dart:async';

class AiChatWidget extends StatefulWidget {
  final String initialResponse;
  final bool isEmergency;
  final String? imagePath;
  final String? scanTitle;
  final List<Map<String, String>> initialHistory;
  final bool lockMedication;
  final Diagnosis? diagnosis;

  const AiChatWidget({
    super.key,
    required this.initialResponse,
    required this.isEmergency,
    this.imagePath,
    this.scanTitle,
    this.initialHistory = const [],
    this.lockMedication = false,
    this.diagnosis,
  });

  @override
  State<AiChatWidget> createState() => _AiChatWidgetState();
}

class _AiChatWidgetState extends State<AiChatWidget> {
  final List<Map<String, String>> _messages = [];
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final SpeechToText _speechToText = SpeechToText();
  bool _isLoading = false;
  bool _isSpeechAvailable = false;
  bool _isListening = false;
  bool _isTranslating = false;

  @override
  void initState() {
    super.initState();
    _initSpeech();
    _messages.addAll(widget.initialHistory);
    // Ensure the initial response is in the chat if it's not already the last message
    if (_messages.isEmpty || (_messages.last['text'] != widget.initialResponse && _messages.last['role'] != 'assistant')) {
        _messages.add({'role': 'assistant', 'text': widget.initialResponse});
    } else if (_messages.isNotEmpty && _messages.last['role'] == 'assistant' && _messages.last['text'] != widget.initialResponse) {
        // If history ended with assistant but a different response was provided, add it
        _messages.add({'role': 'assistant', 'text': widget.initialResponse});
    }
  }

  void _initSpeech() async {
    _isSpeechAvailable = await _speechToText.initialize(
      onError: (val) => debugPrint('Speech Error: $val'),
      onStatus: (val) {
        if (mounted) setState(() => _isListening = _speechToText.isListening);
      },
    );
    if (mounted) setState(() {});
  }

  void _startListening() async {
    if (!_isSpeechAvailable) return;

    bool canProceed = kIsWeb;
    if (!kIsWeb) {
      var status = await Permission.microphone.status;
      if (status.isDenied) status = await Permission.microphone.request();
      canProceed = status.isGranted;
    }
    
    if (canProceed) {
      await _speechToText.listen(
        onResult: (val) {
          setState(() {
            _controller.text = val.recognizedWords;
          });
        },
        listenOptions: SpeechListenOptions(
          listenFor: const Duration(minutes: 2),
          pauseFor: const Duration(seconds: 15),
          partialResults: true,
          cancelOnError: true,
          listenMode: ListenMode.dictation,
        ),
      );
      setState(() => _isListening = true);
    }
  }

  void _stopListening() async {
    await _speechToText.stop();
    setState(() => _isListening = false);
  }

  Future<void> _translateAllMessages(String targetLanguage) async {
    setState(() => _isTranslating = true);
    
    try {
      for (int i = 0; i < _messages.length; i++) {
        if (_messages[i]['role'] == 'assistant') {
          final originalText = _messages[i]['text'] ?? "";
          if (originalText.isNotEmpty) {
            final translated = await AIService.translateText(originalText, targetLanguage);
            setState(() {
              _messages[i]['text'] = translated;
            });
          }
        }
      }
    } catch (e) {
      debugPrint("Chat Translation Error: $e");
    } finally {
      setState(() => _isTranslating = false);
    }
  }

  void _sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _messages.add({'role': 'user', 'text': text});
      _controller.clear();
      _isLoading = true;
    });

    _scrollToBottom();

    final currentLang = Provider.of<LanguageProvider>(context, listen: false).selectedLanguage;

    try {
      // Logic: For follow-up questions, we must ensure the model understands it's a continuation.
      // We wrap the follow-up text with a context-aware instruction that doesn't change the UI.
      final bool isFollowUp = _messages.length > 1;
      final String optimizedText = isFollowUp 
          ? "This is a follow-up question based on our conversation. Please provide a direct, logical, and conversational answer to this specific query: $text"
          : text;

      final result = await AIService.askAI(
        text: optimizedText,
        history: _messages.sublist(0, _messages.length - 1),
        language: currentLang,
        imagePath: widget.imagePath,
      );

      if (mounted) {
        setState(() {
          _isLoading = false;
          _messages.add({'role': 'assistant', 'text': result['response']});
        });
        _scrollToBottom();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _messages.add({'role': 'assistant', 'text': "Sorry, I encountered an error: $e"});
        });
        _scrollToBottom();
      }
    }
  }

  String _processMessageText(String text, bool isAssistant, int index, Diagnosis? liveDiag) {
    if (!isAssistant) return text;

    // If this is the first assistant message (index 0 or after user's initial history)
    // and we have a verified diagnosis, show the verified text instead.
    if (index == 0 && liveDiag != null && liveDiag.isApproved) {
      String verifiedText = "### ASHA VERIFIED DIAGNOSIS\n${liveDiag.aiDiagnosis}\n\n";
      if (liveDiag.medicationRecommendation != null) {
        verifiedText += "### RECOMMENDED MEDICATION\n${liveDiag.medicationRecommendation}\n\n";
      }
      if (liveDiag.ashaReviewNotes != null && liveDiag.ashaReviewNotes!.isNotEmpty) {
        verifiedText += "> **ASHA Notes:** ${liveDiag.ashaReviewNotes}";
      }
      return verifiedText;
    }

    if (!widget.lockMedication || (liveDiag != null && liveDiag.isApproved)) return text;

    final medicationPattern = RegExp(r'(5\.\s*MEDICINE CATEGORY:|Medication:|Treatment:|Recommended Medicine:).*', caseSensitive: false, dotAll: true);
    if (text.contains(medicationPattern)) {
      return text.replaceFirst(medicationPattern, 
        "\n\n> 🔒 **MEDICATION LOCKED**\n> Verification by ASHA worker is pending. Please wait for a call to unlock medication details.");
    }
    return text;
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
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
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDarkMode = themeProvider.isDarkMode;
    const Color primaryBlue = Color(0xFF005696);

    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1A202C) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag Handle
          Container(
            margin: const EdgeInsets.only(top: 12, bottom: 8),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.withAlpha(80),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          
          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              children: [
                Icon(
                  widget.isEmergency ? Icons.warning_amber_rounded : Icons.health_and_safety_outlined,
                  color: widget.isEmergency ? Colors.red : primaryBlue,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    widget.scanTitle ?? "AI Assistant",
                    style: TextStyle(
                      fontWeight: FontWeight.bold, 
                      fontSize: 18,
                      color: isDarkMode ? Colors.white : primaryBlue,
                    ),
                  ),
                ),
                if (_isTranslating)
                   const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                else
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.translate, size: 20),
                    onSelected: _translateAllMessages,
                    itemBuilder: (context) {
                      final lp = Provider.of<LanguageProvider>(context, listen: false);
                      return lp.languages.map((l) => PopupMenuItem(value: l, child: Text(l))).toList();
                    },
                  ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          const Divider(),

          // ASHA Verification Status Banner & Content Swapping
          if (widget.diagnosis != null)
            StreamBuilder<Diagnosis?>(
              stream: DiagnosisService.getDiagnosisStream(widget.diagnosis!.id),
              builder: (context, snapshot) {
                final d = snapshot.data ?? widget.diagnosis!;
                if (d.isPendingCall) {
                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    color: Colors.orange.withValues(alpha: 0.1),
                    child: const Row(
                      children: [
                        Icon(Icons.timer_outlined, size: 16, color: Colors.orange),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            "Preliminary AI Report. ASHA verification pending (Est: 5-10 mins).",
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.orange),
                          ),
                        ),
                      ],
                    ),
                  );
                } else if (d.isApproved) {
                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    color: Colors.green.withValues(alpha: 0.1),
                    child: const Row(
                      children: [
                        Icon(Icons.verified, size: 16, color: Colors.green),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            "Verified by ASHA Worker. The report below now includes human expertise.",
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.green),
                          ),
                        ),
                      ],
                    ),
                  );
                }
                return const SizedBox.shrink();
              },
            ),

          // Scan Image Display
          if (widget.diagnosis != null && widget.diagnosis!.imageUrl.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.withValues(alpha: 0.1)),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4))
                    ],
                  ),
                  child: Image.network(
                    widget.diagnosis!.imageUrl,
                    height: 180,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      height: 180,
                      color: Colors.grey.shade100,
                      child: const Center(child: Icon(Icons.broken_image_outlined, color: Colors.grey)),
                    ),
                  ),
                ),
              ),
            ),

          // Message List
          Flexible(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.6,
              ),
              child: ListView.builder(
                controller: _scrollController,
                shrinkWrap: true,
                padding: const EdgeInsets.all(16),
                itemCount: _messages.length + (_isLoading ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index == _messages.length) {
                    return Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        margin: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: isDarkMode ? const Color(0xFF2D3748) : Colors.grey.shade100,
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(16),
                            topRight: Radius.circular(16),
                            bottomRight: Radius.circular(16),
                          ),
                        ),
                        child: const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    );
                  }

                  final message = _messages[index];
                  final isUser = message['role'] == 'user';

                  return StreamBuilder<Diagnosis?>(
                    stream: widget.diagnosis != null ? DiagnosisService.getDiagnosisStream(widget.diagnosis!.id) : const Stream.empty(),
                    builder: (context, diagSnapshot) {
                      final liveDiag = diagSnapshot.data ?? widget.diagnosis;
                      
                      return Align(
                        alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.symmetric(vertical: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isUser 
                              ? primaryBlue 
                              : (isDarkMode ? const Color(0xFF2D3748) : Colors.grey.shade100),
                            borderRadius: BorderRadius.only(
                              topLeft: const Radius.circular(16),
                              topRight: const Radius.circular(16),
                              bottomLeft: Radius.circular(isUser ? 16 : 0),
                              bottomRight: Radius.circular(isUser ? 0 : 16),
                            ),
                          ),
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.of(context).size.width * 0.8,
                          ),
                          child: MarkdownBody(
                            data: _processMessageText(message['text'] ?? "", !isUser, index, liveDiag),
                            styleSheet: MarkdownStyleSheet(
                              p: TextStyle(
                                color: isUser ? Colors.white : (isDarkMode ? Colors.white : Colors.black87),
                              ),
                              listBullet: TextStyle(
                                color: isUser ? Colors.white : (isDarkMode ? Colors.white : Colors.black87),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),

          // Input Area
          Container(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            decoration: BoxDecoration(
              color: isDarkMode ? const Color(0xFF1A202C) : Colors.white,
              border: Border(top: BorderSide(color: Colors.grey.withAlpha(50))),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    style: TextStyle(color: isDarkMode ? Colors.white : Colors.black),
                    decoration: InputDecoration(
                      hintText: "Ask a follow-up...",
                      hintStyle: const TextStyle(color: Colors.grey),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: isDarkMode ? const Color(0xFF2D3748) : Colors.grey.shade100,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    ),
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: _isListening ? _stopListening : _startListening,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF4FD1C5),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      _isListening ? Icons.stop : Icons.mic,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                CircleAvatar(
                  backgroundColor: primaryBlue,
                  child: IconButton(
                    onPressed: _isLoading ? null : _sendMessage,
                    icon: const Icon(Icons.send, color: Colors.white, size: 20),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
