import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../models/course.dart';
import 'course_student_detail_page.dart';

class CourseStudentsPage extends StatefulWidget {
  const CourseStudentsPage({super.key, required this.course});
  final Course course;

  @override
  State<CourseStudentsPage> createState() => _CourseStudentsPageState();
}

class _CourseStudentsPageState extends State<CourseStudentsPage> {
  List<Map<String, dynamic>> _students = [];
  bool _loading = true;
  String _query = '';

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final client = Supabase.instance.client;
    final enrollments = await client.from('enrollments').select('student_id').eq('course_id', widget.course.id);
    final ids = enrollments.map((item) => item['student_id']).toList();
    if (ids.isEmpty) {
      _students = [];
    } else {
      final profiles = await client.from('profiles').select('id, full_name, email').inFilter('id', ids);
      _students = List<Map<String, dynamic>>.from(profiles);
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final students = _students.where((student) {
      final text = '${student['full_name'] ?? ''} ${student['email'] ?? ''}'.toLowerCase();
      return text.contains(_query.toLowerCase());
    }).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Enrolled students')),
      body: _loading ? const Center(child: CircularProgressIndicator()) : Column(children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(onChanged: (value) => setState(() => _query = value), decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search students')),
        ),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Align(alignment: Alignment.centerLeft, child: Text('${students.length} enrolled student${students.length == 1 ? '' : 's'}'))),
        const SizedBox(height: 8),
        Expanded(child: students.isEmpty ? const Center(child: Text('No students are enrolled yet.')) : ListView.separated(
          itemCount: students.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (_, index) {
            final student = students[index];
            final name = student['full_name']?.toString().trim();
            return ListTile(
              leading: CircleAvatar(child: Text((name?.isNotEmpty == true ? name![0] : 'S').toUpperCase())),
              title: Text(name?.isNotEmpty == true ? name! : 'Student'),
              subtitle: Text(student['email']?.toString() ?? ''),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CourseStudentDetailPage(course: widget.course, student: student))),
            );
          },
        )),
      ]),
    );
  }
}
