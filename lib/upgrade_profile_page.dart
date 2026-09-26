import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'theme_provider.dart';
import 'prevention_page.dart';
import 'chronic_mgmt_page.dart';
import 'fitness_tracking_page.dart';

class UpgradeProfilePage extends StatefulWidget {
  const UpgradeProfilePage({super.key});

  @override
  State<UpgradeProfilePage> createState() => _UpgradeProfilePageState();
}

class _UpgradeProfilePageState extends State<UpgradeProfilePage> {
  String _selectedGoal = 'Symptom Checking';
  bool _smartWatchEnabled = true;

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Provider.of<ThemeProvider>(context).isDarkMode;
    const Color primaryBlue = Color(0xFF005696);
    const Color tealGreen = Color(0xFF2C7A7B);

    return Scaffold(
      backgroundColor: isDarkMode ? const Color(0xFF121212) : const Color(0xFFF8FAFF),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, size: 20, color: isDarkMode ? Colors.white : primaryBlue),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Gramin Vaidya",
          style: TextStyle(color: isDarkMode ? Colors.white : primaryBlue, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 10),
            // Progress Bar
            Container(
              height: 4,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(2),
              ),
              child: Row(
                children: [
                  Container(
                    width: MediaQuery.of(context).size.width * 0.45,
                    decoration: BoxDecoration(
                      color: tealGreen,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30),
            Text(
              "Build your health profile",
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: isDarkMode ? Colors.white : const Color(0xFF2D3748)),
            ),
            const SizedBox(height: 8),
            Text(
              "Tell us a bit about your health goals to help our AI provide personalized guidance.",
              style: TextStyle(fontSize: 14, color: Colors.grey.shade600, height: 1.5),
            ),
            const SizedBox(height: 30),
            Text(
              "Primary Health Goal",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isDarkMode ? Colors.white : const Color(0xFF2D3748)),
            ),
            const SizedBox(height: 20),
            
            // Goal Grid
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.8,
              children: [
                _buildGoalCard("Symptom Checking", Icons.medical_services_outlined, _selectedGoal == "Symptom Checking"),
                _buildGoalCard("Chronic Mgmt", Icons.assignment_outlined, _selectedGoal == "Chronic Mgmt"),
                _buildGoalCard("Prevention", Icons.shield_outlined, _selectedGoal == "Prevention"),
                _buildGoalCard("Fitness Tracking", Icons.height, _selectedGoal == "Fitness Tracking"),
              ],
            ),

            const SizedBox(height: 30),

            // Health Sync Section
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: isDarkMode ? const Color(0xFF1E2633) : Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: isDarkMode ? [] : [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 10, offset: const Offset(0, 4))],
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(color: const Color(0xFFEBF8FF), borderRadius: BorderRadius.circular(10)),
                        child: const Icon(Icons.sync, color: primaryBlue, size: 20),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("Quick Health Sync", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                            Text("Sync medical records", style: TextStyle(color: Colors.grey, fontSize: 12)),
                          ],
                        ),
                      ),
                      TextButton(onPressed: () {}, child: const Text("Add Now", style: TextStyle(color: primaryBlue, fontWeight: FontWeight.bold, fontSize: 13))),
                    ],
                  ),
                  const Divider(height: 30),
                  Row(
                    children: [
                      const Icon(Icons.watch_outlined, color: Colors.grey, size: 20),
                      const SizedBox(width: 12),
                      const Expanded(child: Text("Smart Watch / Wearables", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500))),
                      Switch(
                        value: _smartWatchEnabled,
                        onChanged: (v) => setState(() => _smartWatchEnabled = v),
                        activeThumbColor: Colors.white,
                        activeTrackColor: const Color(0xFF48BB78),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(Icons.badge_outlined, color: Colors.grey, size: 20),
                      const SizedBox(width: 12),
                      const Expanded(child: Text("ABHA ID (Digital Health)", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500))),
                      ElevatedButton(
                        onPressed: () {},
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFEBF8FF),
                          foregroundColor: primaryBlue,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          minimumSize: const Size(0, 32),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        child: const Text("Link", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 30),

            // Encryption Info
            Container(
              width: double.infinity,
              height: 120,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                image: const DecorationImage(
                  image: NetworkImage('https://img.freepik.com/free-photo/smart-watch-with-heart-rate-icon_1127-3135.jpg'), // Placeholder for watch image
                  fit: BoxFit.cover,
                ),
              ),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  gradient: LinearGradient(colors: [Colors.black.withValues(alpha: 0.7), Colors.transparent]),
                ),
                alignment: Alignment.centerLeft,
                child: const Text(
                  "Your data is secured with AES-256\nencryption.",
                  style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500, height: 1.5),
                ),
              ),
            ),

            const SizedBox(height: 30),

            // Form Fields
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: isDarkMode ? const Color(0xFF1E2633) : Colors.white,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Current Weight (kg)", style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.grey)),
                  const SizedBox(height: 8),
                  TextField(
                    decoration: InputDecoration(
                      hintText: "70",
                      suffixText: "kg",
                      border: InputBorder.none,
                      hintStyle: TextStyle(color: Colors.grey.shade300),
                    ),
                  ),
                  const Divider(),
                  const SizedBox(height: 10),
                  const Text("Known Allergies", style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.grey)),
                  const SizedBox(height: 8),
                  TextField(
                    decoration: InputDecoration(
                      hintText: "e.g. Penicillin, Peanuts",
                      border: InputBorder.none,
                      hintStyle: TextStyle(color: Colors.grey.shade300),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 40),

            // Continue Button
            Container(
              width: double.infinity,
              height: 55,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: const LinearGradient(colors: [Color(0xFF2C7A7B), Color(0xFF005696)]),
              ),
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text("Continue", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                    SizedBox(width: 8),
                    Icon(Icons.arrow_forward_ios, color: Colors.white, size: 14),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildGoalCard(String title, IconData icon, bool isSelected) {
    final isDarkMode = Provider.of<ThemeProvider>(context).isDarkMode;
    return GestureDetector(
      onTap: () {
        setState(() => _selectedGoal = title);
        if (title == "Prevention") {
          Navigator.push(context, MaterialPageRoute(builder: (context) => const PreventionPage()));
        } else if (title == "Chronic Mgmt") {
          Navigator.push(context, MaterialPageRoute(builder: (context) => const ChronicMgmtPage()));
        } else if (title == "Fitness Tracking") {
          Navigator.push(context, MaterialPageRoute(builder: (context) => const FitnessTrackingPage()));
        }
      },
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isDarkMode ? (isSelected ? const Color(0xFF005696).withValues(alpha: 0.3) : const Color(0xFF1E2633)) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isSelected ? const Color(0xFF005696) : Colors.transparent, width: 1.5),
          boxShadow: isDarkMode ? [] : [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 10)],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFF005696).withValues(alpha: 0.1) : (isDarkMode ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFF7FAFC)),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: isSelected ? const Color(0xFF005696) : (isDarkMode ? Colors.white54 : Colors.grey), size: 18),
            ),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: isDarkMode ? Colors.white : const Color(0xFF2D3748),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
