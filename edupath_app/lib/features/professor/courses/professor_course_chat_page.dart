import 'package:flutter/material.dart';

import '../../../core/services/ai_service.dart';
import '../../../models/course.dart';

class ProfessorCourseChatPage extends StatefulWidget {
  const ProfessorCourseChatPage({super.key, required this.course});
  final Course course;

  @override
  State<ProfessorCourseChatPage> createState() => _ProfessorCourseChatPageState();
}

class _ProfessorCourseChatPageState extends State<ProfessorCourseChatPage> {
  final _service = AIService();
  final _controller = TextEditingController();
  final List<Map<String, String>> _messages = [];
  bool _loading = false;

  Future<void> _send([String? prompt]) async {
    final question = (prompt ?? _controller.text).trim();
    if (question.isEmpty || _loading) return;
    setState(() { _messages.add({'role': 'You', 'text': question}); _loading = true; });
    _controller.clear();
    try {
      final answer = await _service.askProfessor(question: question, courseId: widget.course.id);
      if (mounted) setState(() => _messages.add({'role': 'Modsty', 'text': answer}));
    } catch (error) {
      if (mounted) setState(() => _messages.add({'role': 'Modsty', 'text': error.toString()}));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('${widget.course.title} assistant')),
    body: Column(children: [
      Padding(
        padding: const EdgeInsets.all(12),
        child: Wrap(spacing: 8, children: [
          ActionChip(label: const Text('What are the focus areas?'), onPressed: () => _send('Which assessment part is most difficult for students and what should I focus on next?')),
          ActionChip(label: const Text('Summarize analytics'), onPressed: () => _send('Summarize this course assessment analytics.')),
        ]),
      ),
      Expanded(child: ListView.builder(itemCount: _messages.length, itemBuilder: (_, index) {
        final message = _messages[index];
        return ListTile(title: Text(message['role']!), subtitle: Text(message['text']!));
      })),
      if (_loading) const LinearProgressIndicator(),
      SafeArea(child: Padding(padding: const EdgeInsets.all(12), child: Row(children: [
        Expanded(child: TextField(controller: _controller, onSubmitted: (_) => _send(), decoration: const InputDecoration(hintText: 'Ask about lessons or assessment analytics...'))),
        IconButton(onPressed: _loading ? null : _send, icon: const Icon(Icons.send)),
      ]))),
    ]),
  );
}
