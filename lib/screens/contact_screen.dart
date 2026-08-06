import 'package:flutter/material.dart';
import 'dart:math' show sin;
import 'package:destiny/widgets/typewriter_text.dart';

class ContactScreen extends StatefulWidget {
  const ContactScreen({super.key});

  @override
  State<ContactScreen> createState() => _ContactScreenState();
}

class _ContactScreenState extends State<ContactScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<Message> _messages = [];
  bool _isTyping = false;
  String? _userEmail;
  bool _isChatCompleted = false;

  @override
  void initState() {
    super.initState();
    _startConversation();
  }

  Future<void> _startConversation() async {
    await _addBotMessage(
      "We’re constantly evolving Destiny to serve you better, and your voice matters most! 🌟\n\nTo start, could you please share your email address so we can stay in touch?",
    );
  }

  Future<void> _addBotMessage(String text) async {
    setState(() => _isTyping = true);
    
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

    if (_userEmail == null) {
      _userEmail = text;
      await Future.delayed(const Duration(milliseconds: 1000));
      await _addBotMessage("Got it! Thanks. Now, feel free to share your thoughts, suggestions, or any issues you've faced. We're all ears! ✍️");
    } else {
      await Future.delayed(const Duration(milliseconds: 1000));
      final message = "Thank you for helping us build a better Destiny! 🙏\n\nWhile we can't reply directly in this chat, our team reviews every message. For urgent matters, you can always reach us at: destinyapp@gmail.com";
      
      setState(() {
        _messages.add(Message(text: message, isUser: false));
        _isChatCompleted = true;
      });
      _scrollToBottom();
    }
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
        iconTheme: const IconThemeData(color: Color(0xFFFFD700)),
        title: const Text(
          'Contact Us',
          style: TextStyle(
            color: Color(0xFFFFD700),
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: Column(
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
                  userName: message.isUser ? 'You' : 'Destiny',
                );
              },
            ),
          ),
          if (!_isChatCompleted)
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
                        hintText: _userEmail == null 
                            ? 'Enter your email...'
                            : 'Type your feedback...',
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
    );
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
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
