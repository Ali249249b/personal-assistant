
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import 'package:speech_to_text/speech_to_text.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
      builder: (context, child) => Directionality(
        textDirection: urdu ? TextDirection.rtl : TextDirection.ltr,
        child: child!,
      ),
      home: MainShell(
        urdu: urdu,
        tab: tab,
        onLanguage: () => setState(() => urdu = !urdu),
        onTab: (v) => setState(() => tab = v),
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
          if (i == 0 || i == 1) {
            onTab(1);
          } else {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => FeaturePage(urdu: urdu, index: i),
              ),
            );
          }
        },
      ),
      ChatPage(urdu: urdu),
      ToolsPage(urdu: urdu),
      SettingsPage(urdu: urdu, onLanguage: onLanguage),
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
              colors: [Color(0xFF173C59), Color(0xFF14243A)],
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
                t('Your personal AI workspace', 'آپ کا ذاتی AI اسسٹنٹ'),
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
          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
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
                  border: Border.all(color: const Color(0xFF24364D)),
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
                      style: const TextStyle(fontWeight: FontWeight.bold),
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
          style: TextStyle(color: Colors.white54, fontSize: 12),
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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFF204B47),
        borderRadius: BorderRadius.circular(30),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.check_circle, color: Color(0xFF71E0B0), size: 15),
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

// ================= CHAT PAGE WITH MEMORY =================

class ChatPage extends StatefulWidget {
  final bool urdu;

  const ChatPage({super.key, required this.urdu});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final TextEditingController controller = TextEditingController();
  final ScrollController scroll = ScrollController();
  final List<Map<String, dynamic>> messages = [];

  final SpeechToText speech = SpeechToText();
  final FlutterTts tts = FlutterTts();

  static const String storageKey = 'personal_assistant_chat';

  bool loading = false;
  bool listening = false;
  bool ignoreResults = false;
  bool speechReady = false;
  bool restoring = true;
  int? speakingIndex;

  @override
  void initState() {
    super.initState();
    loadMessages();

    tts.setCompletionHandler(() {
      if (mounted) setState(() => speakingIndex = null);
    });
    tts.setCancelHandler(() {
      if (mounted) setState(() => speakingIndex = null);
    });
    tts.setErrorHandler((_) {
      if (mounted) setState(() => speakingIndex = null);
    });
  }

  // پرانی گفتگو واپس لائیں
  Future<void> loadMessages() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(storageKey);

      if (saved != null) {
        final decoded = jsonDecode(saved);

        if (decoded is List) {
          messages.addAll(
            decoded
                .whereType<Map>()
                .map((m) => Map<String, dynamic>.from(m))
                .where((m) => m['pending'] != true),
          );
        }
      }
    } catch (_) {}

    if (!mounted) return;

    setState(() => restoring = false);
    scrollToBottom();
  }

  // گفتگو موبائل میں محفوظ کریں
  Future<void> saveMessages() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final savedMessages = messages
          .where((m) => m['pending'] != true)
          .toList();

      await prefs.setString(
        storageKey,
        jsonEncode(savedMessages),
      );
    } catch (_) {
      showMsg(
        widget.urdu
            ? 'گفتگو محفوظ نہیں ہو سکی۔'
            : 'Could not save conversation.',
      );
    }
  }

  // نئی گفتگو
  Future<void> newChat() async {
    if (loading) {
      showMsg(
        widget.urdu
            ? 'پہلے موجودہ جواب مکمل ہونے دیں۔'
            : 'Please wait for the current reply.',
      );
      return;
    }

    if (messages.isEmpty) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(widget.urdu ? 'نئی گفتگو' : 'New Chat'),
        content: Text(
          widget.urdu
              ? 'کیا آپ پرانی گفتگو ختم کرکے نئی گفتگو شروع کرنا چاہتے ہیں؟'
              : 'Do you want to clear the current conversation and start a new one?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(widget.urdu ? 'نہیں' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(widget.urdu ? 'جی ہاں' : 'Yes'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    await tts.stop();
    await speech.cancel();

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(storageKey);

    if (!mounted) return;

    setState(() {
      messages.clear();
      listening = false;
      speakingIndex = null;
    });

    showMsg(
      widget.urdu
          ? 'نئی گفتگو شروع ہوگئی۔'
          : 'New conversation started.',
    );
  }

  @override
  void dispose() {
    speech.cancel();
    tts.stop();
    controller.dispose();
    scroll.dispose();
    super.dispose();
  }

  void showMsg(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  void scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!scroll.hasClients) return;

      scroll.animateTo(
        scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  Future<String?> findLocale() async {
    final prefix = widget.urdu ? 'ur' : 'en';

    try {
      final locales = await speech.locales();

      for (final l in locales) {
        if (l.localeId.toLowerCase().startsWith(prefix)) {
          return l.localeId;
        }
      }
    } catch (_) {}

    return null;
  }

  // مائیکروفون
  Future<void> toggleListening() async {
    if (listening) {
      await speech.stop();
      if (mounted) setState(() => listening = false);
      return;
    }

    await tts.stop();
    if (mounted) setState(() => speakingIndex = null);

    if (!speechReady) {
      speechReady = await speech.initialize(
        onStatus: (status) {
          if ((status == 'done' || status == 'notListening') &&
              mounted) {
            setState(() => listening = false);
          }
        },
        onError: (_) {
          if (mounted) setState(() => listening = false);
        },
      );
    }

    if (!speechReady) {
      showMsg(
        widget.urdu
            ? 'مائیکروفون کی اجازت نہیں ملی یا آواز کی سروس دستیاب نہیں۔'
            : 'Microphone permission denied or speech service unavailable.',
      );
      return;
    }

    final localeId = await findLocale();

    if (localeId == null && widget.urdu) {
      showMsg(
        'فون میں اردو کی آواز پہچاننا نہیں ملی۔ Google Voice سیٹنگ میں اردو (پاکستان) شامل کریں۔',
      );
    }

    ignoreResults = false;
    if (mounted) setState(() => listening = true);

    await speech.listen(
      onResult: (result) {
        if (!mounted || ignoreResults) return;

        setState(() {
          controller.text = result.recognizedWords;
          controller.selection = TextSelection.fromPosition(
            TextPosition(offset: controller.text.length),
          );
        });
      },
      localeId: localeId,
      listenFor: const Duration(seconds: 30),
      pauseFor: const Duration(seconds: 4),
    );
  }

  // جواب آواز میں سنیں
  Future<void> toggleSpeak(int index) async {
    if (speakingIndex == index) {
      await tts.stop();
      if (mounted) setState(() => speakingIndex = null);
      return;
    }

    await tts.stop();
    await tts.setLanguage(widget.urdu ? 'ur-PK' : 'en-US');
    await tts.setSpeechRate(0.45);

    if (mounted) setState(() => speakingIndex = index);

    await tts.speak(messages[index]['text'] as String);
  }

  // پیغام بھیجیں
  Future<void> send() async {
    final value = controller.text.trim();

    if (value.isEmpty || loading || restoring) return;

    ignoreResults = true;

    if (listening) {
      await speech.cancel();
      listening = false;
    }

    final pastMessages =
        messages.where((m) => m['pending'] != true).toList();

    final recent = pastMessages.length > 20
        ? pastMessages.sublist(pastMessages.length - 20)
        : pastMessages;

    final historyPayload = recent
        .map((m) => {
              'role': m['user'] == true ? 'user' : 'model',
              'text': m['text'],
            })
        .toList();

    setState(() {
      loading = true;

      messages.add({
        'user': true,
        'text': value,
      });

      messages.add({
        'user': false,
        'pending': true,
        'text': widget.urdu ? 'جواب آ رہا ہے...' : 'Thinking...',
      });

      controller.clear();
    });

    scrollToBottom();

    // صارف کا پیغام محفوظ کریں
    await saveMessages();

    String reply;

    try {
      final response = await http
          .post(
            Uri.parse(
              'https://personal-assistant-server-3u4k.onrender.com/api/chat',
            ),
            headers: {
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'message': value,
              'history': historyPayload,
            }),
          )
          .timeout(const Duration(seconds: 60));

      final data = jsonDecode(
        utf8.decode(response.bodyBytes),
      );

      reply = response.statusCode == 200
          ? (data['reply'] ?? 'No response').toString()
          : (data['error'] ?? 'Server error').toString();
    } catch (e) {
      reply = widget.urdu
          ? 'کنکشن کی خرابی: $e'
          : 'Connection error: $e';
    }

    if (!mounted) return;

    setState(() {
      messages.removeWhere((m) => m['pending'] == true);

      messages.add({
        'user': false,
        'text': reply,
      });

      loading = false;
    });

    await saveMessages();
    scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // اوپر Chat اور New Chat بٹن
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 5,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  widget.urdu ? 'آپ کی گفتگو' : 'Your Conversation',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              IconButton(
                tooltip: widget.urdu ? 'نئی گفتگو' : 'New Chat',
                onPressed: loading || restoring ? null : newChat,
                icon: const Icon(
                  Icons.add_comment_outlined,
                  color: Color(0xFF62CFF8),
                ),
              ),
            ],
          ),
        ),

        Expanded(
          child: restoring
              ? const Center(
                  child: CircularProgressIndicator(),
                )
              : messages.isEmpty
                  ? Center(
                      child: Text(
                        widget.urdu
                            ? 'یہاں اپنی گفتگو شروع کریں۔'
                            : 'Start a conversation here.',
                        style: const TextStyle(color: Colors.white60),
                      ),
                    )
                  : ListView.builder(
                      controller: scroll,
                      padding: const EdgeInsets.all(14),
                      itemCount: messages.length,
                      itemBuilder: (context, i) {
                        final isUser = messages[i]['user'] as bool;
                        final pending =
                            messages[i]['pending'] == true;

                        return Align(
                          alignment: isUser
                              ? AlignmentDirectional.centerEnd
                              : AlignmentDirectional.centerStart,
                          child: Container(
                            margin: const EdgeInsets.symmetric(vertical: 5),
                            padding: const EdgeInsets.all(12),
                            constraints: const BoxConstraints(
                              maxWidth: 300,
                            ),
                            decoration: BoxDecoration(
                              color: isUser
                                  ? const Color(0xFF174A68)
                                  : const Color(0xFF1B293D),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(messages[i]['text'] as String),
                                if (!isUser && !pending)
                                  Align(
                                    alignment:
                                        AlignmentDirectional.centerEnd,
                                    child: IconButton(
                                      visualDensity:
                                          VisualDensity.compact,
                                      tooltip:
                                          widget.urdu ? 'سنیں' : 'Listen',
                                      onPressed: () => toggleSpeak(i),
                                      icon: Icon(
                                        speakingIndex == i
                                            ? Icons.stop_circle_outlined
                                            : Icons.volume_up_outlined,
                                        color: const Color(0xFF62CFF8),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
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
                      hintText: listening
                          ? (widget.urdu
                              ? 'سن رہا ہوں...'
                              : 'Listening...')
                          : (widget.urdu
                              ? 'اپنا سوال لکھیں...'
                              : 'Ask your question...'),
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
                IconButton.filledTonal(
                  onPressed: loading || restoring
                      ? null
                      : toggleListening,
                  style: listening
                      ? IconButton.styleFrom(
                          backgroundColor: const Color(0xFFB3261E),
                        )
                      : null,
                  icon: Icon(listening ? Icons.stop : Icons.mic),
                ),
                const SizedBox(width: 6),
                IconButton.filled(
                  onPressed: loading || restoring ? null : send,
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

// ================= TOOLS PAGE =================

class ToolsPage extends StatelessWidget {
  final bool urdu;

  const ToolsPage({super.key, required this.urdu});

  @override
  Widget build(BuildContext context) {
    final labels = urdu
        ? [
            'تصویر بنانا',
            'ویڈیو بنانا',
            'ترجمہ',
            'ای میل اور تحریر',
            'یاد دہانیاں',
            'انٹرنیٹ سرچ',
          ]
        : [
            'Image creation',
            'Video creation',
            'Translation',
            'Email & writing',
            'Reminders',
            'Web search',
          ];

    final icons = [
      Icons.image,
      Icons.movie,
      Icons.translate,
      Icons.edit_document,
      Icons.notifications,
      Icons.travel_explore,
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          urdu ? 'تمام ٹولز' : 'All tools',
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ...List.generate(
          labels.length,
          (i) => Card(
            color: const Color(0xFF142238),
            child: ListTile(
              leading: Icon(icons[i], color: const Color(0xFF62CFF8)),
              title: Text(labels[i]),
              trailing: const Icon(Icons.lock_outline, size: 18),
              subtitle: Text(
                urdu
                    ? 'اگلے مرحلے میں فعال ہوگا'
                    : 'Will be enabled in a future step',
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ================= SETTINGS PAGE =================

class SettingsPage extends StatelessWidget {
  final bool urdu;
  final VoidCallback onLanguage;

  const SettingsPage({
    super.key,
    required this.urdu,
    required this.onLanguage,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          urdu ? 'سیٹنگز' : 'Settings',
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 14),
        Card(
          color: const Color(0xFF142238),
          child: ListTile(
            leading: const Icon(Icons.language, color: Color(0xFF62CFF8)),
            title: Text(urdu ? 'زبان تبدیل کریں' : 'Change language'),
            subtitle: const Text('Urdu / English'),
            trailing: const Icon(Icons.swap_horiz),
            onTap: onLanguage,
          ),
        ),
        Card(
          color: const Color(0xFF142238),
          child: ListTile(
            leading: const Icon(
              Icons.account_circle_outlined,
              color: Color(0xFF62CFF8),
            ),
            title: Text(urdu ? 'اکاؤنٹ' : 'Account'),
            subtitle: Text(
              urdu
                  ? 'لاگ اِن فیچر بعد میں شامل ہوگا'
                  : 'Sign-in will be added later',
            ),
          ),
        ),
        Card(
          color: const Color(0xFF142238),
          child: ListTile(
            leading: const Icon(Icons.info_outline, color: Color(0xFF62CFF8)),
            title: Text(urdu ? 'ایپ کے بارے میں' : 'About'),
            subtitle: const Text('Personal Assistant • Version 1.1.1'),
          ),
        ),
      ],
    );
  }
}

// ================= FEATURE PAGE =================

class FeaturePage extends StatelessWidget {
  final bool urdu;
  final int index;

  const FeaturePage({
    super.key,
    required this.urdu,
    required this.index,
  });

  @override
  Widget build(BuildContext context) {
    const titlesUr = [
      'AI چیٹ',
      'وائس اسسٹنٹ',
      'امیج اسٹوڈیو',
      'ویڈیو اسٹوڈیو',
      'ویب سرچ',
      'یاد دہانیاں',
    ];

    const titlesEn = [
      'AI Chat',
      'Voice Assistant',
      'Image Studio',
      'Video Studio',
      'Web Search',
      'Reminders',
    ];

    const icons = [
      Icons.chat,
      Icons.mic,
      Icons.image,
      Icons.video_library,
      Icons.search,
      Icons.alarm,
    ];

    final title = urdu ? titlesUr[index] : titlesEn[index];

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icons[index], size: 70, color: const Color(0xFF62CFF8)),
              const SizedBox(height: 20),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                urdu
                    ? 'یہ فیچر اگلے مرحلے میں فعال کیا جائے گا۔'
                    : 'This feature will be activated in the next step.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 25),
              FilledButton.icon(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back),
                label: Text(urdu ? 'واپس جائیں' : 'Go Back'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
