import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'theme_provider.dart';

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();
  final TextEditingController _newPasswordController = TextEditingController();
  
  bool _isLoading = false;
  bool _otpSent = false;
  bool _otpVerified = false;
  String _verificationId = "";

  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<void> _sendOTP() async {
    String phone = _phoneController.text.trim();
    if (phone.isEmpty || phone.length < 10) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please enter a valid 10-digit mobile number")));
      return;
    }

    // Ensure phone is in E.164 format
    if (!phone.startsWith('+')) {
      phone = "+91$phone"; 
    }

    setState(() => _isLoading = true);

    try {
      await _auth.verifyPhoneNumber(
        phoneNumber: phone,
        verificationCompleted: (PhoneAuthCredential credential) async {
          // Auto-resolution (not common on most devices)
          await _verifyCredential(credential);
        },
        verificationFailed: (FirebaseAuthException e) {
          if (!mounted) return;
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Verification Failed: ${e.message}"), backgroundColor: Colors.redAccent));
        },
        codeSent: (String verId, int? resendToken) {
          if (!mounted) return;
          setState(() {
            _verificationId = verId;
            _otpSent = true;
            _isLoading = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("OTP Sent Successfully!"), backgroundColor: Color(0xFF38A899)));
        },
        codeAutoRetrievalTimeout: (String verId) {
          _verificationId = verId;
        },
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  Future<void> _verifyOTP() async {
    String otp = _otpController.text.trim();
    if (otp.isEmpty || otp.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please enter the 6-digit OTP")));
      return;
    }

    setState(() => _isLoading = true);

    try {
      PhoneAuthCredential credential = PhoneAuthProvider.credential(
        verificationId: _verificationId,
        smsCode: otp,
      );
      await _verifyCredential(credential);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Invalid OTP. Please try again."), backgroundColor: Colors.redAccent));
    }
  }

  Future<void> _verifyCredential(PhoneAuthCredential credential) async {
    try {
      // For password reset, we just need to verify the user owns the phone.
      // We sign in temporarily to prove identity.
      await _auth.signInWithCredential(credential);
      if (!mounted) return;
      setState(() {
        _otpVerified = true;
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Identity Verified! Please set your new password."), backgroundColor: Color(0xFF38A899)));
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Verification Error: $e"), backgroundColor: Colors.redAccent));
    }
  }

  Future<void> _updatePassword() async {
    String newPass = _newPasswordController.text.trim();
    if (newPass.isEmpty || newPass.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Password must be at least 6 characters")));
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Since the user is now signed in via Phone, we can update their password.
      // Note: This updates the password for the current auth session.
      User? user = _auth.currentUser;
      if (user != null) {
        await user.updatePassword(newPass);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Password changed successfully!"), backgroundColor: Color(0xFF38A899)));
        
        // Sign out and go back to login
        await _auth.signOut();
        if (mounted) Navigator.pop(context);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Failed to update password: $e"), backgroundColor: Colors.redAccent));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Provider.of<ThemeProvider>(context).isDarkMode;
    const Color primaryBlue = Color(0xFF005696);

    return Scaffold(
      backgroundColor: isDarkMode ? const Color(0xFF121212) : const Color(0xFFF7FAFF),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, size: 20, color: isDarkMode ? Colors.white : primaryBlue),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 20),
            Text(
              _otpVerified ? "New Password" : (_otpSent ? "Verify OTP" : "Reset Password"),
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: isDarkMode ? Colors.white : primaryBlue),
            ),
            const SizedBox(height: 12),
            Text(
              _otpVerified 
                ? "Enter your secure new password to regain access to your account."
                : (_otpSent 
                    ? "Enter the 6-digit code sent to +91 ${_phoneController.text}." 
                    : "Enter your registered mobile number. We will send you an OTP to verify your identity."),
              style: TextStyle(fontSize: 14, color: Colors.grey, height: 1.5),
            ),
            const SizedBox(height: 40),
            
            if (!_otpSent && !_otpVerified) ...[
              // Phone Input
              _buildInputContainer(
                isDarkMode,
                child: TextField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  maxLength: 10,
                  style: TextStyle(color: isDarkMode ? Colors.white : Colors.black),
                  decoration: const InputDecoration(
                    hintText: "98765 43210",
                    counterText: "",
                    border: InputBorder.none,
                    icon: Icon(Icons.phone_android_outlined, color: Colors.grey),
                  ),
                ),
              ),
              const SizedBox(height: 40),
              _buildActionButton("Send OTP", _isLoading ? null : _sendOTP),
            ] else if (_otpSent && !_otpVerified) ...[
              // OTP Input
              _buildInputContainer(
                isDarkMode,
                child: TextField(
                  controller: _otpController,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  style: TextStyle(color: isDarkMode ? Colors.white : Colors.black),
                  decoration: const InputDecoration(
                    hintText: "Enter 6-digit OTP",
                    counterText: "",
                    border: InputBorder.none,
                    icon: Icon(Icons.lock_open_outlined, color: Colors.grey),
                  ),
                ),
              ),
              const SizedBox(height: 40),
              _buildActionButton("Verify OTP", _isLoading ? null : _verifyOTP),
              const SizedBox(height: 20),
              Center(
                child: TextButton(
                  onPressed: _isLoading ? null : () => setState(() => _otpSent = false),
                  child: const Text("Change Mobile Number", style: TextStyle(color: Colors.grey)),
                ),
              )
            ] else if (_otpVerified) ...[
              // New Password Input
              _buildInputContainer(
                isDarkMode,
                child: TextField(
                  controller: _newPasswordController,
                  obscureText: true,
                  style: TextStyle(color: isDarkMode ? Colors.white : Colors.black),
                  decoration: const InputDecoration(
                    hintText: "Enter new password",
                    border: InputBorder.none,
                    icon: Icon(Icons.vpn_key_outlined, color: Colors.grey),
                  ),
                ),
              ),
              const SizedBox(height: 40),
              _buildActionButton("Update Password", _isLoading ? null : _updatePassword),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildInputContainer(bool isDarkMode, {required Widget child}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1E2633) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.2)),
      ),
      child: child,
    );
  }

  Widget _buildActionButton(String label, VoidCallback? onPressed) {
    return Container(
      width: double.infinity,
      height: 55,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          colors: onPressed == null 
            ? [Colors.grey, Colors.grey.shade400] 
            : [const Color(0xFF38A899), const Color(0xFF005696)],
        ),
      ),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        child: _isLoading 
          ? const CircularProgressIndicator(color: Colors.white)
          : Text(label, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
      ),
    );
  }
}
