import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'login.dart';
import 'history_screen.dart';

class ChatScreen extends StatefulWidget {
  final String? initialMessage;
  final int? chatId;

  const ChatScreen({super.key, this.initialMessage, this.chatId});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  late List<ChatMessage> _messages;
  late int _currentChatId;
  bool _isLoading = false;
  late Box _chatBox;

  @override
  void initState() {
    super.initState();
    _initializeChat();
  }

  void _initializeChat() async {
    _chatBox = Hive.box('chats');

    // استخدام الـ chatId الموجود أو إنشاء جديد
    _currentChatId = widget.chatId ?? DateTime.now().millisecondsSinceEpoch;
    _messages = [];

    print(
      '🔍 Initializing chat - ID: $_currentChatId, Existing: ${widget.chatId != null}',
    );

    // إذا كان هناك رسالة أولية، نبدأ محادثة جديدة
    if (widget.initialMessage != null) {
      _addMessage(widget.initialMessage!, true);
      _saveChat(); // حفظ المحادثة فوراً
      _generateAIResponse(widget.initialMessage!);
    } else if (widget.chatId != null) {
      // تحميل محادثة موجودة
      _loadExistingChat();
    } else {
      // محادثة جديدة فارغة
      print('🆕 New empty chat created with ID: $_currentChatId');
    }
  }

  void _loadExistingChat() {
    final savedChat = _chatBox.get(_currentChatId);

    if (savedChat != null) {
      print('📖 Loading existing chat: ${savedChat['title']}');
      setState(() {
        _messages = List<ChatMessage>.from(
          (savedChat['messages'] as List)
              .map(
                (msg) => ChatMessage(
                  text: msg['text'],
                  isUser: msg['isUser'],
                  timestamp: DateTime.parse(msg['timestamp']),
                ),
              )
              .toList(),
        );
      });
      print('✅ Loaded ${_messages.length} messages');
    } else {
      print('❌ No chat found with ID: $_currentChatId');
    }
  }

  void _saveChat() {
    try {
      // لا نحفظ المحادثات الفارغة أو التي تحتوي على رسالة ترحيب فقط
      if (_messages.isEmpty || _messages.length <= 1) {
        print('⚠️ No meaningful messages to save');
        return;
      }

      String title = _generateChatTitle();

      // إذا كان العنوان لا يزال "New Chat" والمحادثة تحتوي على رسائل، نستخدم أول رسالة فعلية
      if (title == 'New Chat' && _messages.length > 1) {
        for (var msg in _messages) {
          if (msg.isUser && msg.text.trim().isNotEmpty) {
            final cleanText = msg.text.trim();
            title = cleanText.length > 25
                ? '${cleanText.substring(0, 25)}...'
                : cleanText;
            break;
          }
        }
      }

      final chatData = {
        'id': _currentChatId,
        'title': title,
        'lastMessage': _messages.isNotEmpty ? _messages.last.text : '',
        'timestamp': DateTime.now().toIso8601String(),
        'messages': _messages
            .map(
              (msg) => {
                'text': msg.text,
                'isUser': msg.isUser,
                'timestamp': msg.timestamp.toIso8601String(),
              },
            )
            .toList(),
      };

      _chatBox.put(_currentChatId, chatData);
      print('✅ Chat saved: "$title" (${_messages.length} messages)');
    } catch (e) {
      print('❌ Error saving chat: $e');
    }
  }

  String _generateChatTitle() {
    // البحث عن أول رسالة مستخدم ذات محتوى حقيقي
    for (var msg in _messages) {
      if (msg.isUser) {
        final text = msg.text.trim();

        // تخطي الرسائل القصيرة جداً أو الترحيبية
        if (text.length < 3) continue;
        if (text.toLowerCase().contains('hello') ||
            text.toLowerCase().contains('hi') ||
            text.toLowerCase().contains('مرحبا'))
          continue;

        // استخدام أول 25 حرف من أول رسالة مستخدم ذات معنى
        return text.length > 25 ? '${text.substring(0, 25)}...' : text;
      }
    }

    // إذا لم نجد رسالة مناسبة، نستخدم أول رسالة
    for (var msg in _messages) {
      if (msg.isUser && msg.text.trim().isNotEmpty) {
        final text = msg.text.trim();
        return text.length > 25 ? '${text.substring(0, 25)}...' : text;
      }
    }

    return 'New Chat';
  }

  void _addMessage(String text, bool isUser) {
    setState(() {
      _messages.add(
        ChatMessage(text: text, isUser: isUser, timestamp: DateTime.now()),
      );
    });
  }

  void _sendMessage() async {
    if (_messageController.text.isEmpty) return;

    final userMessage = _messageController.text;
    _messageController.clear();

    // إضافة رسالة المستخدم
    _addMessage(userMessage, true);

    // حفظ المحادثة بعد رسالة المستخدم مباشرة
    _saveChat();

    // توليد رد الذكاء الاصطناعي
    await _generateAIResponse(userMessage);
  }

  Future<void> _generateAIResponse(String userMessage) async {
    setState(() {
      _isLoading = true;
    });

    // محاكاة تأخير الشبكة
    await Future.delayed(const Duration(seconds: 1));

    final aiResponse = _getAIResponse(userMessage);

    setState(() {
      _addMessage(aiResponse, false);
      _isLoading = false;
    });

    // حفظ المحادثة بعد الرد مباشرة
    _saveChat();
  }

  String _getAIResponse(String userMessage) {
    final message = userMessage.toLowerCase();

    if (message.contains('hello') ||
        message.contains('hi') ||
        message.contains('مرحبا')) {
      return "Hello! I'm GradGPT, your AI assistant. How can I help you today?";
    } else if (message.contains('how are you') ||
        message.contains('كيف حالك')) {
      return "I'm functioning perfectly! As an AI, I don't have feelings, but I'm ready to assist you with anything you need.";
    } else if (message.contains('thank') || message.contains('شكر')) {
      return "You're welcome! I'm happy to help. Is there anything else you'd like to know?";
    } else if (message.contains('bye') ||
        message.contains('goodbye') ||
        message.contains('مع السلامة')) {
      return "Goodbye! Feel free to come back anytime if you have more questions.";
    } else if (message.contains('name') || message.contains('اسم')) {
      return "I'm GradGPT, a conversational AI assistant. You can call me GradGPT!";
    } else if (message.contains('weather') || message.contains('طقس')) {
      return "I don't have real-time weather data, but I recommend checking a weather app for accurate information.";
    } else if (message.contains('joke') || message.contains('نكتة')) {
      return "Why don't scientists trust atoms? Because they make up everything! 😄";
    } else if (message.contains('help') || message.contains('مساعدة')) {
      return "I can help you with various topics like answering questions, having conversations, explaining concepts, or just chatting! What would you like to know?";
    } else if (message.contains('programming') || message.contains('برمجة')) {
      return "Programming is the process of creating computer software using programming languages. Popular languages include Python, JavaScript, Java, and Dart (which Flutter uses).";
    } else if (message.contains('flutter') || message.contains('فلاتر')) {
      return "Flutter is Google's UI toolkit for building natively compiled applications for mobile, web, and desktop from a single codebase. It uses the Dart programming language.";
    } else if (message.contains('love') || message.contains('حب')) {
      return "Love is a complex set of emotions, behaviors, and beliefs associated with strong feelings of affection, protectiveness, warmth, and respect for another person.";
    } else if (message.contains('time') || message.contains('وقت')) {
      final now = DateTime.now();
      return "The current time is ${now.hour}:${now.minute.toString().padLeft(2, '0')}";
    } else if (message.contains('who are you') || message.contains('من انت')) {
      return "I am GradGPT, a conversational AI language model. I'm designed to process natural language and respond to various queries in a human-like way.";
    } else if (message.contains('what can you do') ||
        message.contains('ماذا تستطيع')) {
      return "I can answer questions, help with programming, explain concepts, tell jokes, provide information, and have general conversations. Feel free to ask me anything!";
    } else if (message.contains('python') || message.contains('بايثون')) {
      return "Python is a high-level programming language known for its simplicity and readability. It's great for web development, data science, AI, and automation.";
    } else if (message.contains('javascript') ||
        message.contains('جافاسكريبت')) {
      return "JavaScript is a programming language used for web development. It runs in browsers and enables interactive web pages.";
    } else {
      final randomResponses = [
        "That's an interesting question! Could you tell me more about what you're looking for?",
        "I understand you're asking about \"$userMessage\". This is a topic I can help with. What specific aspect would you like to know?",
        "Thanks for your question! I'd be happy to discuss \"$userMessage\" with you. What would you like to explore?",
        "I've processed your query about \"$userMessage\". Is there a particular angle or detail you're most interested in?",
        "That's a great topic! I can provide information about \"$userMessage\". What specific information are you seeking?",
        "I'm here to help with \"$userMessage\". Could you provide more context so I can give you a better answer?",
        "Interesting! Regarding \"$userMessage\", I'd be glad to share what I know. What specifically would you like to learn?",
      ];
      return randomResponses[DateTime.now().millisecondsSinceEpoch %
          randomResponses.length];
    }
  }

  void _logout(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        title: const Text('Logout', style: TextStyle(color: Colors.white)),
        content: const Text(
          'Are you sure you want to logout?',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Cancel',
              style: TextStyle(color: Colors.white70),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const LoginScreen()),
              );
            },
            child: Text('Logout', style: TextStyle(color: Colors.red.shade400)),
          ),
        ],
      ),
    );
  }

  void _showMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E1E1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(
                Icons.add_comment_rounded,
                color: Colors.red.shade400,
              ),
              title: const Text(
                'New Chat',
                style: TextStyle(color: Colors.white),
              ),
              onTap: () {
                Navigator.pop(context);
                _createNewChat();
              },
            ),
            ListTile(
              leading: Icon(Icons.history_rounded, color: Colors.red.shade400),
              title: const Text(
                'Chat History',
                style: TextStyle(color: Colors.white),
              ),
              onTap: () {
                Navigator.pop(context);
                _goToHistory();
              },
            ),
            ListTile(
              leading: Icon(
                Icons.delete_rounded,
                color: Colors.orange.shade300,
              ),
              title: const Text(
                'Clear Chat',
                style: TextStyle(color: Colors.white),
              ),
              onTap: () {
                Navigator.pop(context);
                _clearChat();
              },
            ),
            const Divider(color: Colors.white54),
            ListTile(
              leading: Icon(Icons.logout_rounded, color: Colors.red.shade300),
              title: const Text(
                'Logout',
                style: TextStyle(color: Colors.white),
              ),
              onTap: () {
                Navigator.pop(context);
                _logout(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _createNewChat() async {
    print('🔄 Creating new chat...');

    // حفظ المحادثة الحالية إذا كانت تحتوي على رسائل
    if (_messages.isNotEmpty) {
      print('💾 Saving current chat before creating new one...');
      _saveChat();

      // انتظار أطول لضمان حفظ البيانات
      await Future.delayed(const Duration(milliseconds: 300));
    } else {
      print('⚠️ No messages to save in current chat');
    }

    // تأكيد الحفظ قبل الانتقال
    final savedChat = _chatBox.get(_currentChatId);
    if (savedChat != null) {
      print('✅ Current chat confirmed saved: ${savedChat['title']}');
    }

    // إنشاء محادثة جديدة
    print('🚀 Navigating to new chat...');
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const ChatScreen()),
    );
  }

  void _goToHistory() {
    print('📖 Going to history screen...');
    // حفظ المحادثة الحالية قبل الذهاب للتاريخ
    if (_messages.isNotEmpty) {
      _saveChat();
    }
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const HistoryScreen()),
    );
  }

  void _clearChat() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        title: const Text('Clear Chat', style: TextStyle(color: Colors.white)),
        content: const Text(
          'Are you sure you want to clear this chat?',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Cancel',
              style: TextStyle(color: Colors.white70),
            ),
          ),
          TextButton(
            onPressed: () {
              setState(() {
                _messages.clear();
              });
              _saveChat(); // حفظ الحالة الفارغة
              Navigator.pop(context);
            },
            child: Text('Clear', style: TextStyle(color: Colors.red.shade400)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E1E1E),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white),
          onPressed: () {
            // إذا كان هناك شاشات في الـ stack، ارجع
            if (Navigator.of(context).canPop()) {
              Navigator.pop(context);
            } else {
              // إذا كانت هذه الشاشة الأولى، اذهب إلى الـ History
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const HistoryScreen()),
              );
            }
          },
        ),
        title: const Text(
          'GradGPT',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.history_rounded, color: Colors.white),
            onPressed: _goToHistory,
            tooltip: 'Chat History',
          ),
          IconButton(
            icon: const Icon(Icons.more_vert_rounded, color: Colors.white),
            onPressed: () => _showMenu(context),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _messages.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.chat_bubble_outline,
                          size: 64,
                          color: Colors.white54,
                        ),
                        SizedBox(height: 16),
                        Text(
                          'Start a conversation with GradGPT',
                          style: TextStyle(color: Colors.white54, fontSize: 16),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Ask me anything!',
                          style: TextStyle(color: Colors.white38, fontSize: 14),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16.0),
                    itemCount: _messages.length + (_isLoading ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == _messages.length && _isLoading) {
                        return _buildLoadingIndicator();
                      }
                      final message = _messages[index];
                      return _buildMessageBubble(message);
                    },
                  ),
          ),
          _buildMessageInput(),
        ],
      ),
    );
  }

  Widget _buildMessageInput() {
    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        border: Border(
          top: BorderSide(color: Colors.grey.shade800, width: 1.0),
        ),
      ),
      child: Row(
        children: [
          // زر المرفقات
          IconButton(
            icon: Icon(Icons.attach_file_rounded, color: Colors.grey.shade400),
            onPressed: () {
              // TODO: إضافة وظيفة المرفقات
            },
          ),

          // زر الصوت
          IconButton(
            icon: Icon(Icons.mic_rounded, color: Colors.grey.shade400),
            onPressed: () {
              // TODO: إضافة وظيفة التسجيل الصوتي
            },
          ),

          const SizedBox(width: 8.0),

          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF2D2D2D),
                borderRadius: BorderRadius.circular(24.0),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: TextField(
                  controller: _messageController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: 'Write your question to AI chatbot here',
                    hintStyle: TextStyle(color: Colors.white54),
                    border: InputBorder.none,
                  ),
                  onSubmitted: (_) => _sendMessage(),
                ),
              ),
            ),
          ),

          const SizedBox(width: 8.0),

          // زر الإرسال
          Container(
            decoration: BoxDecoration(
              color: Colors.red.shade700,
              borderRadius: BorderRadius.circular(20),
            ),
            child: IconButton(
              icon: const Icon(Icons.send_rounded, color: Colors.white),
              onPressed: _sendMessage,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage message) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: message.isUser
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!message.isUser)
            Container(
              margin: const EdgeInsets.only(right: 8),
              child: CircleAvatar(
                radius: 16,
                backgroundColor: Colors.red.shade600,
                child: const Icon(
                  Icons.smart_toy_outlined,
                  color: Colors.white,
                  size: 16,
                ),
              ),
            ),
          Expanded(
            child: Column(
              crossAxisAlignment: message.isUser
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12.0),
                  decoration: BoxDecoration(
                    color: message.isUser
                        ? Colors.red.shade700
                        : const Color(0xFF2D2D2D),
                    borderRadius: BorderRadius.circular(16.0),
                  ),
                  child: Text(
                    message.text,
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${message.timestamp.hour}:${message.timestamp.minute.toString().padLeft(2, '0')}',
                  style: const TextStyle(color: Colors.white54, fontSize: 10),
                ),
              ],
            ),
          ),
          if (message.isUser) const SizedBox(width: 8.0),
          if (message.isUser)
            Container(
              margin: const EdgeInsets.only(left: 8),
              child: CircleAvatar(
                radius: 16,
                backgroundColor: Colors.blue.shade600,
                child: const Icon(
                  Icons.person_rounded,
                  color: Colors.white,
                  size: 16,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildLoadingIndicator() {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(right: 8),
            child: CircleAvatar(
              radius: 16,
              backgroundColor: Colors.red.shade600,
              child: const Icon(
                Icons.smart_toy_outlined,
                color: Colors.white,
                size: 16,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(12.0),
            decoration: BoxDecoration(
              color: const Color(0xFF2D2D2D),
              borderRadius: BorderRadius.circular(16.0),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.red.shade400,
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  'Thinking...',
                  style: TextStyle(color: Colors.white54, fontSize: 14),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;

  const ChatMessage({
    required this.text,
    required this.isUser,
    required this.timestamp,
  });
}
