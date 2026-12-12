import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import 'main.dart' show serverUrl;

// ================= مشترک مددگار فنکشنز =================

/// آپ کے سرور کے چیٹ API سے جواب لیں
Future<String> askAssistant(String message) async {
  final response = await http
      .post(
        Uri.parse('$serverUrl/api/chat'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'message': message}),
      )
      .timeout(const Duration(seconds: 90));

  final data = jsonDecode(utf8.decode(response.bodyBytes));

  if (response.statusCode == 200) {
    return (data['reply'] ?? '').toString();
  }
  throw Exception((data['error'] ?? 'Server error').toString());
}

bool hasArabicScript(String s) => RegExp(r'[؀-ۿ]').hasMatch(s);

/// Gemini کبھی کبھی مارک ڈاؤن (** اور *) لکھ دیتا ہے۔
/// ایپ سادہ متن دکھاتی ہے، اس لیے علامتیں ہٹا کر صاف نکات بنائیں۔
String stripMarkdown(String s) {
  return s
      .replaceAll(RegExp(r'\*\*|__'), '')
      .replaceAllMapped(RegExp(r'^[ \t]*\*[ \t]+', multiLine: true), (_) => '• ')
      .replaceAll(RegExp(r'^#+[ \t]+', multiLine: true), '')
      .trim();
}

/// مفت امیج سروس (Pollinations) - کوئی API key نہیں چاہیے
Future<Uint8List?> freeImage(String prompt) async {
  var englishPrompt = prompt;

  // اردو لکھا ہو تو پہلے انگریزی میں بدلیں، نتیجہ بہتر آتا ہے
  if (hasArabicScript(prompt)) {
    try {
      final t = await askAssistant(
        'Translate this image description into English. '
        'Reply with only the English text and nothing else:\n$prompt',
      );
      if (t.trim().isNotEmpty) englishPrompt = t.trim();
    } catch (_) {}
  }

  final seed = DateTime.now().millisecondsSinceEpoch % 100000;
  final url = Uri.parse(
    'https://image.pollinations.ai/prompt/'
    '${Uri.encodeComponent(englishPrompt)}'
    '?width=1024&height=1024&nologo=true&seed=$seed',
  );

  final response = await http.get(url).timeout(const Duration(seconds: 120));
  final type = response.headers['content-type'] ?? '';

  if (response.statusCode == 200 && type.startsWith('image/')) {
    return response.bodyBytes;
  }
  throw Exception('Free image service error (${response.statusCode})');
}

// ================= ٹیکسٹ ٹولز (مترجم، خلاصہ، تحریر) =================

class TextTool {
  final String titleEn;
  final String titleUr;
  final String subEn;
  final String subUr;
  final String hintEn;
  final String hintUr;
  final IconData icon;

  /// اگر true ہو تو متن لکھے بغیر بھی "شروع کریں" چل جاتا ہے
  final bool inputOptional;

  /// ہر آپشن: [value, englishLabel, urduLabel]
  final List<List<String>> options;
  final String Function(String input, String option, bool urdu) prompt;

  TextTool({
    this.inputOptional = false,
    required this.titleEn,
    required this.titleUr,
    required this.subEn,
    required this.subUr,
    required this.hintEn,
    required this.hintUr,
    required this.icon,
    required this.options,
    required this.prompt,
  });
}

final List<TextTool> textTools = [
  TextTool(
    titleEn: 'Translator',
    titleUr: 'مترجم',
    subEn: 'Translate to Urdu, English or Arabic',
    subUr: 'اردو، انگریزی یا عربی میں ترجمہ',
    hintEn: 'Type or paste text...',
    hintUr: 'یہاں متن لکھیں یا پیسٹ کریں...',
    icon: Icons.translate,
    options: [
      ['Urdu', 'Urdu', 'اردو'],
      ['English', 'English', 'انگریزی'],
      ['Arabic', 'Arabic', 'عربی'],
    ],
    prompt: (input, option, urdu) =>
        'Translate the following text into $option. '
        'Reply with only the translation and nothing else:\n\n$input',
  ),
  TextTool(
    titleEn: 'Summarizer',
    titleUr: 'خلاصہ',
    subEn: 'Summarize long text',
    subUr: 'لمبی تحریر کا خلاصہ',
    hintEn: 'Paste the long text here...',
    hintUr: 'لمبی تحریر یہاں پیسٹ کریں...',
    icon: Icons.short_text,
    options: [
      ['short', 'Short', 'مختصر'],
      ['bullets', 'Bullet points', 'نکات'],
      ['detailed', 'Detailed', 'تفصیلی'],
    ],
    prompt: (input, option, urdu) {
      final style = option == 'bullets'
          ? 'as clear bullet points'
          : option == 'detailed'
              ? 'in a detailed paragraph'
              : 'in 2-3 short sentences';
      final lang = urdu ? 'Urdu' : 'the same language as the text';
      return 'Summarize the following text $style. '
          'Write the answer in $lang. '
          'Reply with only the summary:\n\n$input';
    },
  ),
  TextTool(
    titleEn: 'Writing Helper',
    titleUr: 'تحریر میں مدد',
    subEn: 'Fix grammar, write emails and messages',
    subUr: 'غلطیاں درست کریں، ای میل اور پیغام لکھیں',
    hintEn: 'Write your rough text here...',
    hintUr: 'اپنی کچی پکی تحریر یہاں لکھیں...',
    icon: Icons.edit_note,
    options: [
      ['fix', 'Fix grammar', 'غلطیاں درست'],
      ['email', 'Formal email', 'رسمی ای میل'],
      ['whatsapp', 'WhatsApp message', 'واٹس ایپ پیغام'],
      ['pro', 'More professional', 'پیشہ ورانہ انداز'],
    ],
    prompt: (input, option, urdu) {
      final tasks = <String, String>{
        'fix': 'Fix the grammar and spelling of the following text',
        'email': 'Rewrite the following text as a polite formal email',
        'whatsapp':
            'Rewrite the following text as a short friendly WhatsApp message',
        'pro': 'Rewrite the following text in a more professional tone',
      };
      final task = tasks[option] ?? tasks['fix']!;
      return '$task. Keep the same language as the text. '
          'Reply with only the result:\n\n$input';
    },
  ),
  TextTool(
    titleEn: 'Daily Plan',
    titleUr: 'روزمرہ منصوبہ',
    subEn: 'Turn your tasks into a realistic day plan',
    subUr: 'اپنے کاموں سے آج کا عملی منصوبہ بنائیں',
    hintEn: 'List today\'s tasks, e.g. gym, call client, study 2 hours...',
    hintUr: 'آج کے کام لکھیں، مثلاً: دفتر کا کام، ورزش، دو گھنٹے پڑھائی...',
    icon: Icons.event_note,
    options: [
      ['balanced', 'Balanced day', 'متوازن دن'],
      ['work', 'Work focus', 'کام پر توجہ'],
      ['study', 'Study focus', 'پڑھائی پر توجہ'],
      ['light', 'Light day', 'ہلکا پھلکا دن'],
    ],
    prompt: (input, option, urdu) {
      final styles = <String, String>{
        'balanced': 'a balanced day with work, rest, meals and some free time',
        'work': 'a work-focused day with deep-work blocks and short breaks',
        'study': 'a study-focused day with focused sessions and revision breaks',
        'light': 'a light, low-pressure day with only the essentials',
      };
      final style = styles[option] ?? styles['balanced']!;
      final lang = urdu ? 'Urdu' : 'the same language as the tasks';
      return 'Make a realistic daily plan for $style, using these tasks. '
          'Use time blocks (morning, afternoon, evening) and include prayer, '
          'meal and rest breaks where sensible. Keep it short and practical '
          'and do not invent tasks that are not listed except breaks. '
          'Write the answer in $lang. '
          'Use plain text only: no markdown, no asterisks, no bold. '
          'Put each time block on its own line like "صبح: ..." or '
          '"Morning: ..." followed by short lines starting with "- ". '
          'Reply with only the plan:\n\n$input';
    },
  ),
  TextTool(
    titleEn: 'Daily Motivation',
    titleUr: 'حوصلہ افزا بات',
    subEn: 'A fresh short motivating thought',
    subUr: 'ہر بار نئی مختصر حوصلہ افزا بات',
    hintEn: 'Optional: how are you feeling or what is on your mind?',
    hintUr: 'اختیاری: آپ کیسا محسوس کر رہے ہیں یا کس بارے میں سوچ رہے ہیں؟',
    icon: Icons.auto_awesome,
    inputOptional: true,
    options: [
      ['motivation', 'Motivation', 'حوصلہ'],
      ['calm', 'Calm', 'سکون'],
      ['gratitude', 'Gratitude', 'شکر'],
      ['focus', 'Focus', 'توجہ'],
    ],
    prompt: (input, option, urdu) {
      final lang = urdu ? 'Urdu' : 'English';
      final context = input.trim().isEmpty
          ? ''
          : '\n\nThe person shared this about their day: $input';
      final address = urdu
          ? 'Address the reader respectfully with "آپ" '
              '(never "تم" or "تو"). '
          : '';
      return 'Write one short original $option thought of 2-3 sentences, '
          'in $lang, in a warm and sincere tone. $address'
          'Do not attribute it to any real person and do not use '
          'a famous quote. Plain text only, no markdown. '
          'Reply with only the thought.$context';
    },
  ),
];

class TextToolPage extends StatefulWidget {
  final bool urdu;
  final TextTool tool;

  const TextToolPage({super.key, required this.urdu, required this.tool});

  @override
  State<TextToolPage> createState() => _TextToolPageState();
}

class _TextToolPageState extends State<TextToolPage> {
  final TextEditingController controller = TextEditingController();
  late String option = widget.tool.options.first[0];
  bool loading = false;
  String result = '';

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> run() async {
    final input = controller.text.trim();
    if ((input.isEmpty && !widget.tool.inputOptional) || loading) return;

    setState(() {
      loading = true;
      result = '';
    });

    String out;
    try {
      out = await askAssistant(
        widget.tool.prompt(input, option, widget.urdu),
      );
    } catch (e) {
      out = widget.urdu ? 'خرابی: $e' : 'Error: $e';
    }

    if (!mounted) return;
    setState(() {
      loading = false;
      result = stripMarkdown(out);
    });
  }

  @override
  Widget build(BuildContext context) {
    final tool = widget.tool;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.urdu ? tool.titleUr : tool.titleEn),
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final o in tool.options)
                ChoiceChip(
                  label: Text(widget.urdu ? o[2] : o[1]),
                  selected: option == o[0],
                  onSelected: (_) => setState(() => option = o[0]),
                ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: controller,
            minLines: 5,
            maxLines: 10,
            decoration: InputDecoration(
              hintText: widget.urdu ? tool.hintUr : tool.hintEn,
              filled: true,
              fillColor: const Color(0xFF172438),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
              ),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: loading ? null : run,
            icon: loading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(tool.icon),
            label: Text(
              loading
                  ? (widget.urdu ? 'کام ہو رہا ہے...' : 'Working...')
                  : (widget.urdu ? 'شروع کریں' : 'Start'),
            ),
          ),
          if (result.isNotEmpty) ...[
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF1B293D),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SelectableText(result),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: IconButton(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: result));
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              widget.urdu ? 'کاپی ہو گیا' : 'Copied',
                            ),
                          ),
                        );
                      },
                      icon: const Icon(
                        Icons.copy,
                        color: Color(0xFF62CFF8),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 25),
        ],
      ),
    );
  }
}

// ================= ویکیپیڈیا سرچ (مفت) =================

class WikiSearchPage extends StatefulWidget {
  final bool urdu;

  const WikiSearchPage({super.key, required this.urdu});

  @override
  State<WikiSearchPage> createState() => _WikiSearchPageState();
}

class _WikiSearchPageState extends State<WikiSearchPage> {
  final TextEditingController controller = TextEditingController();
  late String lang = widget.urdu ? 'ur' : 'en';

  bool loading = false;
  bool searched = false;
  String? error;
  List<Map<String, String>> results = [];

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> search() async {
    final q = controller.text.trim();
    if (q.isEmpty || loading) return;

    FocusScope.of(context).unfocus();

    setState(() {
      loading = true;
      searched = true;
      error = null;
      results = [];
    });

    try {
      final uri = Uri.https('$lang.wikipedia.org', '/w/api.php', {
        'action': 'query',
        'format': 'json',
        'generator': 'search',
        'gsrsearch': q,
        'gsrlimit': '6',
        'prop': 'extracts',
        'exintro': '1',
        'explaintext': '1',
        'exlimit': 'max',
        'redirects': '1',
      });

      final response = await http.get(
        uri,
        headers: {'User-Agent': 'PersonalAssistantApp/1.0 (Flutter)'},
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode != 200) {
        throw Exception('HTTP ${response.statusCode}');
      }

      final data = jsonDecode(utf8.decode(response.bodyBytes));
      final pages = (data['query']?['pages'] as Map?) ?? {};

      final list = pages.values
          .map((p) => Map<String, dynamic>.from(p as Map))
          .toList();

      list.sort(
        (a, b) => ((a['index'] ?? 0) as int).compareTo((b['index'] ?? 0) as int),
      );

      final found = list
          .map((p) => <String, String>{
                'title': (p['title'] ?? '').toString(),
                'extract': (p['extract'] ?? '').toString().trim(),
              })
          .where((p) => p['extract']!.isNotEmpty)
          .toList();

      if (!mounted) return;
      setState(() => results = found);
    } catch (e) {
      if (!mounted) return;
      setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.urdu ? 'ویکیپیڈیا سرچ' : 'Wikipedia Search'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: Text(widget.urdu ? 'اردو وکی' : 'Urdu wiki'),
                selected: lang == 'ur',
                onSelected: (_) => setState(() => lang = 'ur'),
              ),
              ChoiceChip(
                label: Text(widget.urdu ? 'انگریزی وکی' : 'English wiki'),
                selected: lang == 'en',
                onSelected: (_) => setState(() => lang = 'en'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: controller,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => search(),
            decoration: InputDecoration(
              hintText: widget.urdu ? 'کچھ تلاش کریں...' : 'Search for...',
              filled: true,
              fillColor: const Color(0xFF172438),
              suffixIcon: IconButton(
                onPressed: loading ? null : search,
                icon: const Icon(Icons.search),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(28),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (loading) const Center(child: CircularProgressIndicator()),
          if (error != null)
            Text(
              widget.urdu ? 'تلاش میں خرابی: $error' : 'Search error: $error',
            ),
          if (!loading && error == null && searched && results.isEmpty)
            Text(widget.urdu ? 'کوئی نتیجہ نہیں ملا۔' : 'No results found.'),
          for (var i = 0; i < results.length; i++)
            Card(
              color: const Color(0xFF142238),
              child: ExpansionTile(
                initiallyExpanded: i == 0,
                title: Text(
                  results[i]['title']!,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                children: [
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: SelectableText(results[i]['extract']!),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ================= ٹولز پیج میں شامل ہونے والے کارڈز =================

List<Widget> extraToolCards(BuildContext context, bool urdu) {
  Widget card(
    IconData icon,
    String title,
    String sub,
    Widget Function() page,
  ) {
    return Card(
      color: const Color(0xFF142238),
      child: ListTile(
        leading: Icon(icon, color: const Color(0xFF62CFF8)),
        title: Text(title),
        subtitle: Text(sub),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => page()),
        ),
      ),
    );
  }

  return [
    for (final tool in textTools)
      card(
        tool.icon,
        urdu ? tool.titleUr : tool.titleEn,
        urdu ? tool.subUr : tool.subEn,
        () => TextToolPage(urdu: urdu, tool: tool),
      ),
    card(
      Icons.travel_explore,
      urdu ? 'ویکیپیڈیا سرچ' : 'Wikipedia Search',
      urdu ? 'مفت معلومات تلاش کریں' : 'Free encyclopedia lookup',
      () => WikiSearchPage(urdu: urdu),
    ),
  ];
}
