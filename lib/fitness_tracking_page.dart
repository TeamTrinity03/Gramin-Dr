import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'theme_provider.dart';

class FitnessTrackingPage extends StatefulWidget {
  const FitnessTrackingPage({super.key});

  @override
  State<FitnessTrackingPage> createState() => _FitnessTrackingPageState();
}

class _FitnessTrackingPageState extends State<FitnessTrackingPage> {
  bool _smartWearableEnabled = true;
  bool _isSaving = false;

  Future<void> _finishSetup() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() => _isSaving = true);
    try {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).update({
        'fitness_setup_completed': true,
        'smart_wearable_enabled': _smartWearableEnabled,
        'last_updated': FieldValue.serverTimestamp(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Fitness integration setup complete!"), backgroundColor: Color(0xFF38A899))
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error saving: $e"), backgroundColor: Colors.redAccent)
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Provider.of<ThemeProvider>(context).isDarkMode;
    const Color primaryBlue = Color(0xFF005696);
    const Color tealGreen = Color(0xFF38A899);

    return Scaffold(
      backgroundColor: isDarkMode ? const Color(0xFF121212) : const Color(0xFFF7FAFF),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, size: 20, color: isDarkMode ? Colors.white : primaryBlue),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Gramin Vaidya",
          style: TextStyle(color: isDarkMode ? Colors.white : primaryBlue, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 10),
            Text(
              "Fitness Integration",
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: isDarkMode ? Colors.white : const Color(0xFF2D3748)),
            ),
            const SizedBox(height: 8),
            Text(
              "Connect your devices to personalize your daily health index with real-time biometric data.",
              style: TextStyle(fontSize: 14, color: Colors.grey.shade600, height: 1.5),
            ),
            const SizedBox(height: 30),

            // Connected Devices Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: isDarkMode ? const Color(0xFF1E2633) : Colors.white,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("Connected Devices", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.blueGrey)),
                      Icon(Icons.sync, size: 18, color: Colors.grey.withValues(alpha: 0.5)),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(color: const Color(0xFFEBF8FF), borderRadius: BorderRadius.circular(10)),
                        child: const Icon(Icons.watch_outlined, color: primaryBlue, size: 20),
                      ),
                      const SizedBox(width: 16),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("Smart Wearable", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                            Text("Syncing automatically", style: TextStyle(color: Colors.grey, fontSize: 12)),
                          ],
                        ),
                      ),
                      Switch(
                        value: _smartWearableEnabled,
                        onChanged: (v) => setState(() => _smartWearableEnabled = v),
                        activeThumbColor: Colors.white,
                        activeTrackColor: const Color(0xFF48BB78),
                      ),
                    ],
                  ),
                  const Divider(height: 30),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(color: const Color(0xFFF7FAFC), borderRadius: BorderRadius.circular(10)),
                        child: const Icon(Icons.monitor_heart_outlined, color: Colors.blueGrey, size: 20),
                      ),
                      const SizedBox(width: 16),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("Pulse Monitor", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.grey)),
                            Text("Not connected", style: TextStyle(color: Colors.grey, fontSize: 12)),
                          ],
                        ),
                      ),
                      TextButton(onPressed: () {}, child: const Text("Pair", style: TextStyle(color: primaryBlue, fontWeight: FontWeight.bold, fontSize: 13))),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 30),

            // Metrics Row
            Row(
              children: [
                Expanded(
                  child: _buildMetricCard(Icons.directions_run_outlined, "STEP GOAL", "8,000", const Color(0xFF3182CE), 0.6),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildMetricCard(Icons.favorite_outline, "AVG HEART RATE", "72 BPM", Colors.redAccent, null),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Sleep Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: isDarkMode ? const Color(0xFF1E2633) : Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: const Color(0xFFF7FAFC), borderRadius: BorderRadius.circular(10)),
                    child: const Icon(Icons.nightlight_outlined, color: Colors.indigo, size: 20),
                  ),
                  const SizedBox(width: 16),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("SLEEP TARGET", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 0.5)),
                        Text("7h 30m", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      ],
                    ),
                  ),
                  Icon(Icons.auto_graph, color: Colors.grey.withValues(alpha: 0.3)),
                ],
              ),
            ),

            const SizedBox(height: 30),

            // AI Daily Health Index section
            Row(
              children: [
                const Icon(Icons.psychology_outlined, color: tealGreen, size: 20),
                const SizedBox(width: 8),
                Text("AI Daily Health Index", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isDarkMode ? Colors.white : primaryBlue)),
              ],
            ),
            const SizedBox(height: 20),
            _buildIndexItem("1", "Basal Rhythm:", "Our AI learns your resting heart rate and sleep patterns to establish a personalized \"Health Baseline.\""),
            _buildIndexItem("2", "Activity Weighting:", "Steps are correlated with age and pre-existing conditions to score your mobility accurately."),
            _buildIndexItem("3", "Predictive Scoring:", "Significant deviations from your norms trigger early alerts for community health workers."),

            const SizedBox(height: 40),

            // Finish Setup Button
            Container(
              width: double.infinity,
              height: 55,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: const LinearGradient(colors: [Color(0xFF38A899), Color(0xFF005696)]),
              ),
              child: ElevatedButton(
                onPressed: _isSaving ? null : _finishSetup,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: _isSaving 
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text("Finish Setup", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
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

  Widget _buildMetricCard(IconData icon, String label, String value, Color color, double? progress) {
    final isDarkMode = Provider.of<ThemeProvider>(context).isDarkMode;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1E2633) : Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.1), shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 16),
          Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 0.5)),
          const SizedBox(height: 4),
          Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDarkMode ? Colors.white : const Color(0xFF2D3748))),
          if (progress != null) ...[
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: progress,
              backgroundColor: Colors.grey.shade100,
              valueColor: AlwaysStoppedAnimation<Color>(color),
              minHeight: 4,
              borderRadius: BorderRadius.circular(2),
            ),
          ] else ...[
            const SizedBox(height: 12),
            Row(
              children: List.generate(5, (index) => Container(
                margin: const EdgeInsets.only(right: 4),
                width: 12,
                height: 15 + (index * 4).toDouble(),
                decoration: BoxDecoration(color: color.withValues(alpha: 0.2 + (index * 0.1)), borderRadius: BorderRadius.circular(2)),
              )),
            )
          ],
        ],
      ),
    );
  }

  Widget _buildIndexItem(String number, String title, String description) {
    final isDarkMode = Provider.of<ThemeProvider>(context).isDarkMode;
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: const BoxDecoration(color: Color(0xFFC6F6D5), shape: BoxShape.circle),
            alignment: Alignment.center,
            child: Text(number, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF22543D))),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: TextStyle(fontSize: 13, color: isDarkMode ? Colors.white70 : const Color(0xFF4A5568), height: 1.5),
                children: [
                  TextSpan(text: title, style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF38A899))),
                  const TextSpan(text: " "),
                  TextSpan(text: description),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
