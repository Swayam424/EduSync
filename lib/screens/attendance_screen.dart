import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'create_exam_screen.dart';

class AttendanceScreen extends StatefulWidget {
  final String subjectId;
  final String subjectName;

  const AttendanceScreen({
    super.key,
    required this.subjectId,
    required this.subjectName,
  });

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  bool _isLoading = true;
  bool _isSaving = false;
  DateTime _selectedDate = DateTime.now();
  List<Map<String, dynamic>> _students = [];
  Map<String, String> _statusMap = {};

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final subject = await Supabase.instance.client
          .from('subjects')
          .select('department_id, departments(college_id)')
          .eq('id', widget.subjectId)
          .single();

      final collegeId = subject['departments']['college_id'];

      final students = await Supabase.instance.client
          .from('users')
          .select()
          .eq('college_id', collegeId)
          .eq('role', 'student');

      final dateStr = _formatDate(_selectedDate);
      final existing = await Supabase.instance.client
          .from('attendance')
          .select()
          .eq('subject_id', widget.subjectId)
          .eq('date', dateStr);

      final Map<String, String> statusMap = {};
      for (final row in existing) {
        statusMap[row['student_id']] = row['status'];
      }

      setState(() {
        _students = List<Map<String, dynamic>>.from(students);
        _statusMap = statusMap;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2024),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: Color(0xFF00BCD4),
              surface: Color(0xFF1A1A1A),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
      _loadData();
    }
  }

  Future<void> _saveAttendance() async {
    setState(() => _isSaving = true);
    try {
      final dateStr = _formatDate(_selectedDate);

      await Supabase.instance.client
          .from('attendance')
          .delete()
          .eq('subject_id', widget.subjectId)
          .eq('date', dateStr);

      final rows = _students.map((student) {
        return {
          'subject_id': widget.subjectId,
          'student_id': student['id'],
          'date': dateStr,
          'status': _statusMap[student['id']] ?? 'absent',
        };
      }).toList();

      if (rows.isNotEmpty) {
        await Supabase.instance.client.from('attendance').insert(rows);
      }

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Attendance saved')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D0D),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A1A1A),
        elevation: 0,
        title: Text(
          widget.subjectName,
          style: const TextStyle(color: Colors.white, fontSize: 18),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.quiz_rounded, color: Color(0xFF00BCD4)),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => CreateExamScreen(
                    subjectId: widget.subjectId,
                    subjectName: widget.subjectName,
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF00BCD4)),
            )
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: GestureDetector(
                    onTap: _pickDate,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1A1A1A),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFF2A2A2A)),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.calendar_today_rounded,
                            color: Color(0xFF00BCD4),
                            size: 18,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            _formatDate(_selectedDate),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: _students.isEmpty
                      ? const Center(
                          child: Text(
                            'No students found.',
                            style: TextStyle(color: Color(0xFF888888)),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: _students.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final student = _students[index];
                            final status =
                                _statusMap[student['id']] ?? 'absent';
                            final isPresent = status == 'present';

                            return Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: const Color(0xFF1A1A1A),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(0xFF2A2A2A),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      student['name'],
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                  ChoiceChip(
                                    label: const Text('Present'),
                                    selected: isPresent,
                                    selectedColor: const Color(
                                      0xFF4CAF50,
                                    ).withOpacity(0.25),
                                    backgroundColor: const Color(0xFF111111),
                                    labelStyle: TextStyle(
                                      color: isPresent
                                          ? const Color(0xFF4CAF50)
                                          : const Color(0xFF888888),
                                      fontSize: 12,
                                    ),
                                    onSelected: (_) {
                                      setState(() {
                                        _statusMap[student['id']] = 'present';
                                      });
                                    },
                                  ),
                                  const SizedBox(width: 8),
                                  ChoiceChip(
                                    label: const Text('Absent'),
                                    selected: !isPresent,
                                    selectedColor: Colors.red.withOpacity(0.25),
                                    backgroundColor: const Color(0xFF111111),
                                    labelStyle: TextStyle(
                                      color: !isPresent
                                          ? Colors.red
                                          : const Color(0xFF888888),
                                      fontSize: 12,
                                    ),
                                    onSelected: (_) {
                                      setState(() {
                                        _statusMap[student['id']] = 'absent';
                                      });
                                    },
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _isSaving ? null : _saveAttendance,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF00BCD4),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: _isSaving
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text(
                              'Save Attendance',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
