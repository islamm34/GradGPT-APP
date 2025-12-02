import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'login.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();

  bool _showPassword = false;
  bool _showConfirmPassword = false;
  bool _isLoading = false;

  // Validate email format
  bool _isValidEmail(String email) {
    final emailRegex = RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
    return emailRegex.hasMatch(email);
  }

  // Validate password meets minimum requirements
  bool _isPasswordValid(String password) {
    if (password.length < 8) return false;

    final requirements = _validatePasswordRequirements(password);
    final metRequirements = requirements.values.where((met) => met).length;

    return metRequirements >= 3;
  }

  // Validate password requirements
  Map<String, bool> _validatePasswordRequirements(String password) {
    return {
      'length': password.length >= 8,
      'uppercase': password.contains(RegExp(r'[A-Z]')),
      'lowercase': password.contains(RegExp(r'[a-z]')),
      'number': password.contains(RegExp(r'[0-9]')),
      'special': password.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]')),
    };
  }

  // Send email verification - الإصدار البسيط والآمن
  Future<void> _sendEmailVerification(User user) async {
    try {
      // استخدم الإصفح البسيط بدون أي إعدادات إضافية
      await user.sendEmailVerification();

      print('✅ Verification email sent to ${user.email}');

    } catch (e) {
      print('❌ Error sending verification email: $e');
      // عرض الخطأ الحقيقي للمستخدم
      throw 'Failed to send verification email: ${e.toString()}';
    }
  }

  // Firebase Sign Up Function
  Future<void> _firebaseSignUp() async {
    try {
      setState(() {
        _isLoading = true;
      });

      UserCredential userCredential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      // Update user display name
      await userCredential.user!.updateDisplayName(_nameController.text.trim());

      // Send email verification
      await _sendEmailVerification(userCredential.user!);

      // Save user data to Hive (but mark as not verified)
      await _saveUserData(userCredential.user!);

      print('✅ User signed up successfully: ${userCredential.user!.uid}');

      _showVerificationDialog();

    } on FirebaseAuthException catch (e) {
      String errorMessage = 'An error occurred';

      if (e.code == 'weak-password') {
        errorMessage = 'The password provided is too weak.';
      } else if (e.code == 'email-already-in-use') {
        errorMessage = 'The account already exists for that email.';
      } else if (e.code == 'invalid-email') {
        errorMessage = 'The email address is not valid.';
      } else if (e.code == 'operation-not-allowed') {
        errorMessage = 'Email/password accounts are not enabled. Please contact support.';
      }

      _showErrorDialog(errorMessage);
    } catch (e) {
      _showErrorDialog('An unexpected error occurred: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Save user data to Hive
  Future<void> _saveUserData(User user) async {
    final userBox = Hive.box('user_data');
    await userBox.put('user_name', _nameController.text);
    await userBox.put('user_email', _emailController.text);
    await userBox.put('is_email_verified', false);
    await userBox.put('user_id', user.uid);
    await userBox.put('signup_time', DateTime.now().toIso8601String());
  }

  // Sign up validation and processing
  Future<void> _signUp() async {
    if (_nameController.text.isEmpty) {
      _showErrorDialog('Please enter your name');
      return;
    }

    if (_emailController.text.isEmpty) {
      _showErrorDialog('Please enter your email');
      return;
    }

    if (!_isValidEmail(_emailController.text)) {
      _showErrorDialog('Please enter a valid email address');
      return;
    }

    if (_passwordController.text.isEmpty) {
      _showErrorDialog('Please enter your password');
      return;
    }

    if (_confirmPasswordController.text.isEmpty) {
      _showErrorDialog('Please confirm your password');
      return;
    }

    if (_passwordController.text != _confirmPasswordController.text) {
      _showErrorDialog('Passwords do not match');
      return;
    }

    if (!_isPasswordValid(_passwordController.text)) {
      _showErrorDialog('Password is too weak. Use at least 8 characters with mix of letters, numbers, and symbols');
      return;
    }

    await _firebaseSignUp();
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        title: const Text('Error', style: TextStyle(color: Colors.white)),
        content: SingleChildScrollView(
          child: Text(message, style: const TextStyle(color: Colors.white70)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('OK', style: TextStyle(color: Colors.red.shade400)),
          ),
        ],
      ),
    );
  }

  void _showVerificationDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        title: const Row(
          children: [
            Icon(Icons.email, color: Colors.orange),
            SizedBox(width: 8),
            Text('Verify Your Email', style: TextStyle(color: Colors.white)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'We sent a verification email to:',
              style: TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.grey.shade800,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                _emailController.text,
                style: TextStyle(
                  color: Colors.red.shade400,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              '📋 Next Steps:',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            _buildStepItem('1. Check your email inbox'),
            _buildStepItem('2. Look in SPAM folder if not found'),
            _buildStepItem('3. Click the verification link'),
            _buildStepItem('4. Return to login'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const LoginScreen()),
              );
            },
            child: Text('Go to Login', style: TextStyle(color: Colors.red.shade400)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await _resendVerificationEmail();
            },
            child: Text('Resend Email', style: TextStyle(color: Colors.blue.shade400)),
          ),
        ],
      ),
    );
  }

  Widget _buildStepItem(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Text(
        text,
        style: const TextStyle(color: Colors.white70, fontSize: 12),
      ),
    );
  }

  Future<void> _resendVerificationEmail() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null && !user.emailVerified) {
      try {
        setState(() {
          _isLoading = true;
        });

        await _sendEmailVerification(user);

        _showSuccessDialog('Verification email sent successfully!');

      } catch (e) {
        _showErrorDialog('Failed to resend verification email: $e');
      } finally {
        setState(() {
          _isLoading = false;
        });
      }
    } else {
      _showErrorDialog('No unverified user found. Please sign up again.');
    }
  }

  void _showSuccessDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        title: const Text('Success', style: TextStyle(color: Colors.white)),
        content: Text(message, style: const TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('OK', style: TextStyle(color: Colors.red.shade400)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 40),

              const Text(
                "GradGPT",
                style: TextStyle(
                  fontSize: 42,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),

              const SizedBox(height: 5),

              const Text(
                "Create Your Account",
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.white70,
                ),
              ),

              const SizedBox(height: 35),

              _inputField(
                icon: Icons.person,
                hint: "Enter Your Name",
                controller: _nameController,
              ),

              const SizedBox(height: 18),

              _inputField(
                icon: Icons.email,
                hint: "Enter Your Email",
                controller: _emailController,
              ),

              const SizedBox(height: 18),

              _inputField(
                icon: Icons.lock,
                hint: "Enter Your Password",
                obscure: !_showPassword,
                controller: _passwordController,
                isPassword: true,
                showPassword: _showPassword,
                onTogglePassword: () {
                  setState(() {
                    _showPassword = !_showPassword;
                  });
                },
              ),

              const SizedBox(height: 18),

              _inputField(
                icon: Icons.lock,
                hint: "Confirm Your Password",
                obscure: !_showConfirmPassword,
                controller: _confirmPasswordController,
                isPassword: true,
                showPassword: _showConfirmPassword,
                onTogglePassword: () {
                  setState(() {
                    _showConfirmPassword = !_showConfirmPassword;
                  });
                },
              ),

              const SizedBox(height: 25),

              _isLoading
                  ? const CircularProgressIndicator(color: Colors.red)
                  : SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _signUp,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red.shade700,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  child: const Text(
                    "Sign Up",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 25),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    "Already Have Account?",
                    style: TextStyle(color: Colors.white70),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (context) => const LoginScreen()),
                      );
                    },
                    child: Text(
                      "Login",
                      style: TextStyle(color: Colors.red.shade400),
                    ),
                  )
                ],
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _inputField({
    required IconData icon,
    required String hint,
    bool obscure = false,
    required TextEditingController controller,
    bool isPassword = false,
    bool showPassword = false,
    VoidCallback? onTogglePassword,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(20),
      ),
      child: TextField(
        controller: controller,
        obscureText: obscure,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          prefixIcon: Icon(icon, color: Colors.red.shade400),
          suffixIcon: isPassword
              ? IconButton(
            icon: Icon(
              showPassword ? Icons.visibility : Icons.visibility_off,
              color: Colors.white54,
            ),
            onPressed: onTogglePassword,
          )
              : null,
          hintText: hint,
          hintStyle: const TextStyle(color: Colors.white54),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 18),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }
}