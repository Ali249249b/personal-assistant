
import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
void main() => runApp(const PersonalAssistantApp());

class PersonalAssistantApp extends StatefulWidget {
  const PersonalAssistantApp({super.key});

  @override
  State<PersonalAssistantApp> createState() =>
      _PersonalAssistantAppState();
}

class _PersonalAssistantAppState extends State<PersonalAssistantApp> {
  bool urdu = true;
  int tab = 0;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Personal Assistant',
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0B1220),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF35BDF2),
          brightness: Brightness.dark,
        ),
      ),
      home: Directionality(
        textDirection: urdu ? TextDirection.rtl : TextDirection.ltr,
        child: MainShell(
          urdu: urdu,
          tab: tab,
          onLanguage: () => setState(() => urdu = !urdu),
          onTab: (v) => setState(() => tab = v),
        ),
      ),
    );
  }
}

class MainShell extends StatelessWidget {
  final bool urdu;
  final int tab;
  final VoidCallback onLanguage;
  final ValueChanged<int> onTab;

  const MainShell({
    super.key,
    required this.urdu,
    required this.tab,
    required this.onLanguage,
    required this.onTab,
  });

  String t(String en, String ur) => urdu ? ur : en;

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomePage(
        urdu: urdu,
        onOpen: (i) {
          if (i == 0) {
            onTab(1);
          } else {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => FeaturePage(
                  urdu: urdu,
                  index: i,
                ),
              ),
            );
          }
        },
      ),
      ChatPage(urdu: urdu),
      ToolsPage(urdu: urdu),
      SettingsPage(
        urdu: urdu,
        onLanguage: onLanguage,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.auto_awesome, color: Color(0xFF54C9F5)),
            SizedBox(width: 9),
            Text(
              'Personal Assistant',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: onLanguage,
            icon: const Icon(Icons.language),
          ),
        ],
      ),
      body: SafeArea(child: pages[tab]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: onTab,
        backgroundColor: const Color(0xFF121E30),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home),
            label: t('Home', 'ہوم'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.chat_bubble_outline),
            selectedIcon: const Icon(Icons.chat),
            label: t('Chat', 'چیٹ'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.grid_view),
            label: t('Tools', 'ٹولز'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.settings_outlined),
            label: t('Settings', 'سیٹنگز'),
          ),
        ],
      ),
    );
  }
}

class HomePage extends StatelessWidget {
  final bool urdu;
  final ValueChanged<int> onOpen;

  const HomePage({
    super.key,
    required this.urdu,
    required this.onOpen,
  });

  String t(String en, String ur) => urdu ? ur : en;

  @override
  Widget build(BuildContext context) {
    final items = [
      [Icons.chat_bubble_outline, t('AI Chat', 'AI چیٹ'),
        t('Ask anything', 'کچھ بھی پوچھیں')],
      [Icons.mic_none, t('Voice Assistant', 'وائس اسسٹنٹ'),
        t('Talk to your assistant', 'آواز سے بات کریں')],
      [Icons.image_outlined, t('Image Studio', 'امیج اسٹوڈیو'),
        t('Create and edit images', 'تصاویر بنائیں اور ایڈٹ کریں')],
      [Icons.video_library_outlined, t('Video Studio', 'ویڈیو اسٹوڈیو'),
        t('Plan AI videos', 'AI ویڈیوز تیار کریں')],
      [Icons.search, t('Web Search', 'ویب سرچ'),
        t('Find information online', 'معلومات تلاش کریں')],
      [Icons.alarm, t('Reminders', 'یاد دہانیاں'),
        t('Remember important tasks', 'اہم کام یاد رکھیں')],
    ];

    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(
              colors: [
                Color(0xFF173C59),
                Color(0xFF14243A),
              ],
            ),
            border: Border.all(color: const Color(0xFF28516A)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.auto_awesome,
                size: 34,
                color: Color(0xFF69D5FF),
              ),
              const SizedBox(height: 16),
              Text(
                t(
                  'Hello! How can I help you?',
                  'السلام علیکم! میں آپ کی کیا مدد کر سکتا ہوں؟',
                ),
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                t(
                  'Your personal AI workspace',
                  'آپ کا ذاتی AI اسسٹنٹ',
                ),
                style: const TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 16),
              const _StatusChip(),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Text(
          t('Your assistant tools', 'آپ کے اسسٹنٹ کے ٹولز'),
          style: const TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          gridDelegate:
              const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.18,
          ),
          itemBuilder: (context, i) {
            return InkWell(
              onTap: () => onOpen(i),
              borderRadius: BorderRadius.circular(18),
              child: Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: const Color(0xFF121E30),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: const Color(0xFF24364D),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      items[i][0] as IconData,
                      color: const Color(0xFF62CFF8),
                      size: 28,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      items[i][1] as String,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      items[i][2] as String,
                      style: const TextStyle(
                        color: Colors.white60,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 16),
        const Text(
          'Starter version • AI connection will be added in the next setup step.',
          style: TextStyle(
            color: Colors.white54,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF204B47),
        borderRadius: BorderRadius.circular(30),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.check_circle,
            color: Color(0xFF71E0B0),
            size: 15,
          ),
          SizedBox(width: 6),
          Text(
            'Your assistant is ready to set up',
            style: TextStyle(fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _ChatPageState extends State<ChatPage> {
  final controller = TextEditingController();
  final messages = <Map<String, dynamic>>[];

  bool loading = false;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> send() async {
    final value = controller.text.trim();
    if (value.isEmpty || loading) return;

    setState(() {
      loading = true;
      messages.add({'user': true, 'text': value});
      messages.add({
        'user': false,
        'text': widget.urdu ? 'جواب آ رہا ہے...' : 'Thinking...',
      });
      controller.clear();
    });

    try {
      final response = await http.post(
        Uri.parse(
          'https://personal-assistant-server-3u4k.onrender.com/api/chat',
        ),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'message': value}),
      );

      final data = jsonDecode(response.body);

      final reply = response.statusCode == 200
          ? data['reply'] ?? 'No response'
          : data['error'] ?? 'Server error';

      if (!mounted) return;

      setState(() {
        messages.removeLast();
        messages.add({
          'user': false,
          'text': reply.toString(),
        });
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        messages.removeLast();
        messages.add({
          'user': false,
          'text': widget.urdu
              ? 'سرور سے رابطہ نہیں ہو سکا۔ دوبارہ کوشش کریں۔'
              : 'Could not connect to server. Please try again.',
        });
      });
    } finally {
      if (mounted) {
        setState(() {
          loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: messages.isEmpty
              ? Center(
                  child: Text(
                    widget.urdu
                        ? 'یہاں اپنی گفتگو شروع کریں۔'
                        : 'Start a conversation here.',
                    style: const TextStyle(color: Colors.white60),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(14),
                  itemCount: messages.length,
                  itemBuilder: (context, i) {
                    final isUser = messages[i]['user'] as bool;

                    return Align(
                      alignment: isUser
                          ? AlignmentDirectional.centerEnd
                          : AlignmentDirectional.centerStart,
                      child: Container(
                        margin: const EdgeInsets.symmetric(vertical: 5),
                        padding: const EdgeInsets.all(12),
                        constraints: const BoxConstraints(maxWidth: 300),
                        decoration: BoxDecoration(
                          color: isUser
                              ? const Color(0xFF174A68)
                              : const Color(0xFF1B293D),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(messages[i]['text'] as String),
                      ),
                    );
                  },
                ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    decoration: InputDecoration(
                      hintText: widget.urdu
                          ? 'اپنا سوال لکھیں...'
                          : 'Ask your question...',
                      filled: true,
                      fillColor: const Color(0xFF172438),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(28),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    onSubmitted: (_) => send(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: loading ? null : send,
                  icon: const Icon(Icons.send),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
