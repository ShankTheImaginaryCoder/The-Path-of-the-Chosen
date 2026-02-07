import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
// using custom Gmail button; removed flutter_signin_button import

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();

  bool _isLoading = false;

  Future<void> _signUp() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);

      try {
        final credential =
            await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
        );

        await credential.user!.updateDisplayName(_nameController.text.trim());
        await credential.user!.reload();

        Navigator.pushNamed(context, '/home');
      } on FirebaseAuthException catch (e) {
        String message;
        switch (e.code) {
          case 'weak-password':
            message = 'The password provided is too weak.';
            break;
          case 'email-already-in-use':
            message = 'An account already exists with that email.';
            break;
          case 'invalid-email':
            message = 'Invalid email format.';
            break;
          case 'network-request-failed':
            message = 'Network error. Please check your internet connection.';
            break;
          case 'too-many-requests':
            message = 'Too many requests. Please try again later.';
            break;
          default:
            message = 'Registration failed. Please try again.';
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}')),
        );
      } finally {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          Container(
            height: 220,
            decoration: const BoxDecoration(
              color: Color(0xFF2F6BED),
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(36),
                bottomRight: Radius.circular(36),
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                child: Column(
                  children: [
                    const SizedBox(height: 24),
                    Card(
                      elevation: 8,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 28),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            children: [
                              Container(
                                width: 120,
                                height: 100,
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Center(
                                  child: Icon(Icons.person_add, size: 56, color: Color(0xFF5B6FE1)),
                                ),
                              ),
                              const SizedBox(height: 18),
                              const Text('Create Account', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                              const SizedBox(height: 6),
                              Text('Join us and start your career journey', style: TextStyle(fontSize: 13, color: Colors.grey.shade600), textAlign: TextAlign.center),
                              const SizedBox(height: 18),

                              // Name pill
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(30),
                                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8)],
                                ),
                                child: TextFormField(
                                  controller: _nameController,
                                  decoration: const InputDecoration(icon: Icon(Icons.person_outline, color: Color(0xFF5B6FE1)), border: InputBorder.none, hintText: 'Full Name'),
                                  validator: (value) => value!.isEmpty ? 'Enter your full name' : null,
                                ),
                              ),
                              const SizedBox(height: 12),

                              // Email pill
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(30),
                                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8)],
                                ),
                                child: TextFormField(
                                  controller: _emailController,
                                  keyboardType: TextInputType.emailAddress,
                                  decoration: const InputDecoration(icon: Icon(Icons.email_outlined, color: Color(0xFF5B6FE1)), border: InputBorder.none, hintText: 'you@email.com'),
                                  validator: (value) => value!.isEmpty ? 'Enter your email' : null,
                                ),
                              ),
                              const SizedBox(height: 12),

                              // Password pill
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(30),
                                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8)],
                                ),
                                child: TextFormField(
                                  controller: _passwordController,
                                  obscureText: true,
                                  decoration: const InputDecoration(icon: Icon(Icons.lock_outline, color: Color(0xFF5B6FE1)), border: InputBorder.none, hintText: 'Password'),
                                  validator: (value) => value!.length < 6 ? 'Minimum 6 characters' : null,
                                ),
                              ),

                              const SizedBox(height: 12),

                              // Confirm password pill
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(30),
                                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8)],
                                ),
                                child: TextFormField(
                                  controller: _confirmPasswordController,
                                  obscureText: true,
                                  decoration: const InputDecoration(icon: Icon(Icons.lock_outline, color: Color(0xFF5B6FE1)), border: InputBorder.none, hintText: 'Confirm Password'),
                                  validator: (value) {
                                    if (value == null || value.length < 6) return 'Minimum 6 characters';
                                    if (value != _passwordController.text) return 'Passwords do not match';
                                    return null;
                                  },
                                ),
                              ),

                              const SizedBox(height: 18),
                              SizedBox(
                                width: double.infinity,
                                height: 50,
                                child: ElevatedButton(
                                  onPressed: _isLoading ? null : _signUp,
                                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF163BB6), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30))),
                                  child: _isLoading ? const CircularProgressIndicator(color: Colors.white) : const Text('Create Account', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                                ),
                              ),

                              const SizedBox(height: 14),
                              Text('Or connect using', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                              const SizedBox(height: 12),

                              // Gmail button
                              SizedBox(
                                width: double.infinity,
                                height: 44,
                                child: ElevatedButton.icon(
                                  onPressed: () {
                                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Gmail Sign-Up coming soon')));
                                  },
                                  icon: Container(width: 28, height: 28, decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFFDB4437)), child: const Center(child: Text('G', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)))),
                                  label: const Text('Continue with Gmail', style: TextStyle(fontSize: 14)),
                                  style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.black87, elevation: 1, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                                ),
                              ),

                              const SizedBox(height: 18),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text('Already have an account? ', style: TextStyle(color: Colors.grey.shade600)),
                                  GestureDetector(onTap: () => Navigator.pushNamed(context, '/login'), child: Text('Sign in', style: TextStyle(color: const Color(0xFF163BB6), fontWeight: FontWeight.w600))),
                                ],
                              )
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
