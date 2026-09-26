import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'theme_provider.dart';
import 'core/responsive.dart';
import 'models/diagnosis.dart';
import 'services/diagnosis_service.dart';
import 'asha_home_page.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SavedItemsPage extends StatefulWidget {
  const SavedItemsPage({super.key});

  @override
  State<SavedItemsPage> createState() => _SavedItemsPageState();
}

class _SavedItemsPageState extends State<SavedItemsPage> {
  String _selectedCategory = 'ALL';
  final List<String> _categories = ['ALL', 'MEDICAL REPORTS', 'AI DIAGNOSIS'];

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
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDarkMode = themeProvider.isDarkMode;
    const Color primaryBlue = Color(0xFF005696);

    return Scaffold(
      backgroundColor: isDarkMode ? const Color(0xFF1A202C) : const Color(0xFFF7FAFC),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: primaryBlue, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Saved Items',
          style: TextStyle(color: primaryBlue, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: CircleAvatar(
              radius: 18,
              backgroundColor: primaryBlue.withValues(alpha: 0.1),
              child: const Icon(Icons.person, size: 20, color: primaryBlue),
            ),
          ),
        ],
      ),
      body: _wrapWithMaxWidth(
        Column(
          children: [
            // 1. Search Bar
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: isDarkMode ? const Color(0xFF2D3748) : Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    )
                  ],
                ),
                child: const TextField(
                  decoration: InputDecoration(
                    hintText: 'Search reports, AI analysis...',
                    hintStyle: TextStyle(color: Colors.grey, fontSize: 14),
                    border: InputBorder.none,
                    icon: Icon(Icons.search, color: Colors.grey),
                    suffixIcon: Icon(Icons.tune, color: Colors.grey),
                  ),
                ),
              ),
            ),

            // 2. Category Tabs
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: _categories.map((cat) {
                  final isSelected = _selectedCategory == cat;
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: ChoiceChip(
                      label: Text(
                        cat,
                        style: TextStyle(
                          color: isSelected ? Colors.white : Colors.grey,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                      selected: isSelected,
                      selectedColor: primaryBlue,
                      backgroundColor: Colors.transparent,
                      shape: StadiumBorder(
                        side: BorderSide(
                          color: isSelected ? primaryBlue : Colors.grey.withValues(alpha: 0.3),
                        ),
                      ),
                      showCheckmark: false,
                      onSelected: (selected) {
                        if (selected) setState(() => _selectedCategory = cat);
                      },
                    ),
                  );
                }).toList(),
              ),
            ),

            const SizedBox(height: 16),

            // 3. Saved Items List
            Expanded(
              child: StreamBuilder<List<Diagnosis>>(
                stream: DiagnosisService.getBookmarkedDiagnosesStream(FirebaseAuth.instance.currentUser?.uid ?? ''),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                  final list = snapshot.data ?? [];
                  if (list.isEmpty) return const Center(child: Text("No bookmarked reports yet."));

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
  }
}
