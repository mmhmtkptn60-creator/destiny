import 'package:flutter/material.dart';
import 'package:destiny/screens/ask_screen.dart';
import 'package:destiny/screens/onboarding_screen.dart';
import 'dart:math' show sin;
import 'package:destiny/widgets/typewriter_text.dart';
import 'package:destiny/widgets/custom_date_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<Message> _messages = [];
  bool _isTyping = false;
  String? _userName;
  DateTime? _birthday;

  @override
  void initState() {
    super.initState();
    _startConversation();
  }

  Future<void> _startConversation() async {
    await _addBotMessage("Welcome to Destiny! 🚀 Ready to shape your future? Let’s start by getting to know you. What should we call you?");
  }

  Future<void> _addBotMessage(String text) async {
    setState(() => _isTyping = true);
    
    // Simulate typing
    await Future.delayed(const Duration(milliseconds: 500));
    
    setState(() {
      _messages.add(Message(text: text, isUser: false));
      _isTyping = false;
    });
    
    _scrollToBottom();
  }

  void _handleUserMessage(String text) async {
    if (text.trim().isEmpty) return;

    setState(() {
      _messages.add(Message(text: text, isUser: true));
      _messageController.clear();
    });
    _scrollToBottom();

    if (_userName == null) {
      _userName = text;
      // İsmi SharedPreferences'a kaydet
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user_name', text);
      await Future.delayed(const Duration(milliseconds: 1000));
      await _addBotMessage("Nice to meet you, $_userName! ✨ To personalize your journey, what is your birthday?");
      // Yazı okunabilsin diye 2 saniye bekle, sonra date picker'ı göster
      Future.delayed(const Duration(milliseconds: 2000), () {
        if (mounted) {
          _showDatePicker();
        }
      });
    }
  }

  Future<void> _handleDateSelected(DateTime date) async {
    setState(() {
      _birthday = date;
      _messages.add(Message(
        text: date.toString().split(' ')[0], // Format date as needed
        isUser: true,
      ));
    });
    _scrollToBottom();

    // Doğum tarihini kaydet
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_birthday', date.toIso8601String());

    await Future.delayed(const Duration(milliseconds: 1000));
    await _addBotMessage("Great! That's all for now. Your journey starts today. Let's create your destiny! 🎯");
    
    // TypewriterText animasyonu (~3 saniye) + okuma süresi (2 saniye) = 5 saniye
    await Future.delayed(const Duration(milliseconds: 5000));

    // Setup tamamlandı olarak işaretle
    await prefs.setBool('has_completed_setup', true);
    
    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => const AskScreen()),
      );
    }
  }

  void _showDatePicker() {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: CustomDatePicker(
          onDateSelected: (day, month, year) {
            final date = DateTime(year, month, day);
            _handleDateSelected(date);
          },
        ),
      ),
    );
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
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: _userName != null 
          ? IconButton(
          icon: const Icon(
            Icons.arrow_back,
            color: Color(0xFFFFD700),
          ),
          onPressed: () {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(builder: (context) => const OnboardingScreen()),
            );
          },
            )
          : const SizedBox(), // Boş alan - layout sabit kalır
        title: const Text(
              'Get Set Up',
              style: TextStyle(
                color: Color(0xFFFFD700),
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.all(16),
                itemCount: _messages.length + (_isTyping ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index == _messages.length) {
                    return const TypingIndicator();
                  }
                  
                  final message = _messages[index];
                  return MessageBubble(
                    message: message,
                    userName: message.isUser ? _userName ?? 'You' : 'Destiny',
                  );
                },
              ),
            ),
            if (_userName == null) // Only show input when asking for name
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  border: Border(
                    top: BorderSide(
                      color: Colors.white.withOpacity(0.2),
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _messageController,
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          hintText: 'Type your name...',
                          hintStyle: TextStyle(
                            color: Colors.white.withOpacity(0.5),
                          ),
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.send,
                        color: Color(0xFFFFD700),
                      ),
                      onPressed: () => _handleUserMessage(_messageController.text),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class Message {
  final String text;
  final bool isUser;

  Message({required this.text, required this.isUser});
}

class MessageBubble extends StatelessWidget {
  final Message message;
  final String userName;

  const MessageBubble({
    super.key,
    required this.message,
    required this.userName,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            userName,
            style: TextStyle(
              color: message.isUser ? Colors.white : const Color(0xFFFFD700),
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: message.isUser
                  ? Colors.white.withOpacity(0.1)
                  : const Color(0xFF1A1B3A),
              borderRadius: BorderRadius.circular(12),
            ),
            child: message.isUser
                ? Text(
                    message.text,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                    ),
                  )
                : TypewriterText(
                    text: message.text,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class TypingIndicator extends StatefulWidget {
  const TypingIndicator({super.key});

  @override
  State<TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<TypingIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Destiny',
            style: TextStyle(
              color: Color(0xFFFFD700),
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF1A1B3A),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(3, (index) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: AnimatedBuilder(
                    animation: _controller,
                    builder: (context, child) {
                      final animation = sin(
                        (_controller.value * 2 * 3.14159) +
                            (index * 3.14159 / 2),
                      );
                      return Transform.translate(
                        offset: Offset(0, -3 * animation),
                        child: child,
                      );
                    },
                    child: const CircleAvatar(
                      backgroundColor: Color(0xFFFFD700),
                      radius: 3,
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}
