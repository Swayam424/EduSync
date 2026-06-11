import '../main.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'add_department.dart';
import 'add_teacher.dart';
import 'add_student.dart';
import 'add_subject.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  Map<String, dynamic>? _collegeData;
  Map<String, dynamic>? _userData;
  bool _isLoading = true;
  int _departmentCount = 0;
  int _teacherCount = 0;
  int _studentCount = 0;
  int _subjectCount = 0;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final userId = Supabase.instance.client.auth.currentUser!.id;

      final userData = await Supabase.instance.client
          .from('users')
          .select()
          .eq('id', userId)
          .single();

      final collegeData = await Supabase.instance.client
          .from('colleges')
          .select()
          .eq('id', userData['college_id'])
          .single();

      final departmentCount = await Supabase.instance.client
          .from('departments')
          .select()
          .eq('college_id', userData['college_id']);

      final teacherCount = await Supabase.instance.client
          .from('users')
          .select()
          .eq('college_id', userData['college_id'])
          .eq('role', 'teacher');

      final studentCount = await Supabase.instance.client
          .from('users')
          .select()
          .eq('college_id', userData['college_id'])
          .eq('role', 'student');

      final deptIdList = (departmentCount as List).map((d) => d['id']).toList();

      int subjectCount = 0;
      if (deptIdList.isNotEmpty) {
        final subjectRes = await Supabase.instance.client
            .from('subjects')
            .select()
            .inFilter('department_id', deptIdList);
        subjectCount = subjectRes.length;
      }

      setState(() {
        _userData = userData;
        _collegeData = collegeData;
        _departmentCount = departmentCount.length;
        _teacherCount = teacherCount.length;
        _studentCount = studentCount.length;
        _subjectCount = subjectCount;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _signOut() async {
    await Supabase.instance.client.auth.signOut();
    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D0D),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A1A1A),
        elevation: 0,
        title: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: const Color(0xFF6C63FF),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.school_rounded,
                color: Colors.white,
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'EduSync',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        actions: [
          if (_userData != null)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Center(
                child: Text(
                  _userData!['name'],
                  style: const TextStyle(
                    color: Color(0xFF888888),
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          IconButton(
            icon: const Icon(
              Icons.logout_rounded,
              color: Color(0xFF888888),
              size: 20,
            ),
            onPressed: _signOut,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF6C63FF)),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF6C63FF), Color(0xFF9C27B0)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Welcome, ${_userData?['name'] ?? 'Admin'}',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _collegeData?['name'] ?? '',
                          style: const TextStyle(
                            fontSize: 14,
                            color: Colors.white70,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _collegeData?['domain'] ?? '',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.white54,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                  const Text(
                    'Overview',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _statCard(
                        'Departments',
                        _departmentCount.toString(),
                        Icons.category_rounded,
                      ),
                      const SizedBox(width: 16),
                      _statCard(
                        'Teachers',
                        _teacherCount.toString(),
                        Icons.person_rounded,
                      ),
                      const SizedBox(width: 16),
                      _statCard(
                        'Students',
                        _studentCount.toString(),
                        Icons.groups_rounded,
                      ),
                      const SizedBox(width: 16),
                      _statCard(
                        'Subjects',
                        _subjectCount.toString(),
                        Icons.book_rounded,
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  const Text(
                    'Quick Actions',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 16),
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio: 1.6,
                    children: [
                      _actionCard(
                        'Add Department',
                        Icons.add_circle_outline_rounded,
                        const Color(0xFF6C63FF),
                        () async {
                          final result = await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => AddDepartmentScreen(
                                collegeId: _collegeData!['id'],
                              ),
                            ),
                          );
                          if (result == true) _loadData();
                        },
                      ),
                      _actionCard(
                        'Add Teacher',
                        Icons.person_add_rounded,
                        const Color(0xFF00BCD4),
                        () async {
                          final result = await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => AddTeacherScreen(
                                collegeId: _collegeData!['id'],
                              ),
                            ),
                          );
                          if (result == true) _loadData();
                        },
                      ),
                      _actionCard(
                        'Add Student',
                        Icons.group_add_rounded,
                        const Color(0xFF4CAF50),
                        () async {
                          final result = await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => AddStudentScreen(
                                collegeId: _collegeData!['id'],
                              ),
                            ),
                          );
                          if (result == true) _loadData();
                        },
                      ),
                      _actionCard(
                        'Add Subject',
                        Icons.book_outlined,
                        const Color(0xFFFF9800),
                        () async {
                          final result = await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => AddSubjectScreen(
                                collegeId: _collegeData!['id'],
                              ),
                            ),
                          );
                          if (result == true) _loadData();
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
    );
  }

  Widget _statCard(String label, String value, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF1A1A1A),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF2A2A2A)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: const Color(0xFF6C63FF), size: 22),
            const SizedBox(height: 12),
            Text(
              value,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(fontSize: 12, color: Color(0xFF888888)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _actionCard(
    String label,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF1A1A1A),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF2A2A2A)),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
