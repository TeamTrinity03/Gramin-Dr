import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'theme_provider.dart';
import 'core/responsive.dart';
import 'models/diagnosis.dart';
import 'services/diagnosis_service.dart';
import 'asha_home_page.dart'; // To use ReportActionCard if needed, but I'll make a specialized one or use it

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  String _selectedFilter = 'All Time';
  final List<String> _filters = ['All Time', 'Today', 'This Week', 'Last Month'];

  Widget _wrapWithMaxWidth(Widget child) {
    if (!ResponsiveLayout.isDesktop(context)) return child;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1100),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const Color primaryBlue = Color(0xFF005696);
    final themeProvider = Provider.of<ThemeProvider>(context);
    final user = FirebaseAuth.instance.currentUser;
    final isDark = themeProvider.isDarkMode;

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance.collection('users').doc(user?.uid).snapshots(),
      builder: (context, snapshot) {
        final userData = snapshot.data?.data() as Map<String, dynamic>?;
        final profilePic = userData?['profilePic'];

        return Scaffold(
          backgroundColor: isDark ? const Color(0xFF1A202C) : const Color(0xFFF8FAFF),
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: Color(0xFF005696)),
              onPressed: () => Navigator.pop(context),
            ),
            title: Text(
              "Activity History",
              style: TextStyle(
                color: isDark ? Colors.white : const Color(0xFF005696),
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
            ),
            centerTitle: true,
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: CircleAvatar(
                  radius: 18,
                  backgroundColor: Colors.grey.shade200,
                  backgroundImage: profilePic != null ? NetworkImage(profilePic) : null,
                  onBackgroundImageError: profilePic != null ? (e, s) => debugPrint("Profile Image Error") : null,
                  child: profilePic == null ? const Icon(Icons.person, size: 18, color: Colors.grey) : null,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.tune, color: Color(0xFF005696)),
                onPressed: () {},
              ),
            ],
          ),
          body: _wrapWithMaxWidth(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Filter Chips
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _filters.map((filter) {
                        bool isSelected = _selectedFilter == filter;
                        return GestureDetector(
                          onTap: () => setState(() => _selectedFilter = filter),
                          child: Container(
                            margin: const EdgeInsets.only(right: 10),
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                            decoration: BoxDecoration(
                              color: isSelected ? primaryBlue : (isDark ? const Color(0xFF2D3748) : Colors.white),
                              borderRadius: BorderRadius.circular(25),
                              border: Border.all(
                                color: isSelected ? primaryBlue : Colors.grey.shade300,
                              ),
                            ),
                            child: Text(
                              filter,
                              style: TextStyle(
                                color: isSelected ? Colors.white : Colors.grey.shade600,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                // Timeline List
                Expanded(
                  child: StreamBuilder<List<Diagnosis>>(
                    stream: DiagnosisService.getAllDiagnosesStream(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                      final list = snapshot.data ?? [];
                      if (list.isEmpty) return const Center(child: Text("No history records found."));

                      return ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: list.length,
                        itemBuilder: (context, index) {
                          final d = list[index];
                          return ReportActionCard(diagnosis: d);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
