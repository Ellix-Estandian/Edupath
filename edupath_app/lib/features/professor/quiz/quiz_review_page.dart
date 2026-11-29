import 'package:flutter/material.dart';

class QuizReviewPage extends StatefulWidget {
  const QuizReviewPage({super.key, required this.questions});

  final List<dynamic> questions;

  @override
  State<QuizReviewPage> createState() => _QuizReviewPageState();
}

class _QuizReviewPageState extends State<QuizReviewPage> {
  late final List<Map<String, dynamic>> _questions;

  @override
  void initState() {
    super.initState();
    _questions = widget.questions
        .whereType<Map>()
        .map((question) => Map<String, dynamic>.from(question))
        .toList();
  }

  Future<void> _editQuestion(int index) async {
    final question = _questions[index];
    final text = TextEditingController(text: question['question']?.toString() ?? '');
    final choices = Map<String, TextEditingController>.fromEntries(
      ['A', 'B', 'C', 'D'].map((key) => MapEntry(
            key,
            TextEditingController(text: (question['choices'] as Map?)?[key]?.toString() ?? ''),
          )),
    );
    String answer = question['answer']?.toString() ?? 'A';
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Edit question ${index + 1}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: text, maxLines: 3, decoration: const InputDecoration(labelText: 'Question')),
              ...['A', 'B', 'C', 'D'].map((key) => TextField(controller: choices[key], decoration: InputDecoration(labelText: 'Choice $key'))),
              DropdownButtonFormField<String>(
                value: answer,
                decoration: const InputDecoration(labelText: 'Correct answer'),
                items: ['A', 'B', 'C', 'D'].map((key) => DropdownMenuItem(value: key, child: Text(key))).toList(),
                onChanged: (value) => answer = value!,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save')),
        ],
      ),
    );
    if (saved == true) {
      setState(() {
        question['question'] = text.text.trim();
        question['choices'] = {for (final key in choices.keys) key: choices[key]!.text.trim()};
        question['answer'] = answer;
      });
    }
    text.dispose();
    for (final controller in choices.values) {
      controller.dispose();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Review quiz')),
        body: Column(
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Review or edit each question, choice, and correct answer before setting up the quiz.'),
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _questions.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final question = _questions[index];
                  final choices = question['choices'] as Map? ?? {};
                  return Card(
                    child: ListTile(
                      title: Text(question['question']?.toString() ?? ''),
                      subtitle: Text('Answer: ${question['answer'] ?? ''}\n${choices.entries.map((entry) => '${entry.key}. ${entry.value}').join('   ')}'),
                      isThreeLine: true,
                      trailing: IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => _editQuestion(index)),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.pop(context, _questions),
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: const Text('Continue to setup'),
                ),
              ),
            ),
          ],
        ),
      );
}
