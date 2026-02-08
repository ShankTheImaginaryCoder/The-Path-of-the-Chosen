import 'dart:io';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  // 🎨 Theme colors
  static const Color primaryColor = Color(0xFF1F3C88);
  static const Color bgColor = Color(0xFFF4F6FA);
  static const Color cardBorder = Color(0xFFE5E7EB);
  static const Color textPrimary = Color(0xFF1C1C1E);
  static const Color textSecondary = Color(0xFF6B7280);

  late Future<User?> _userFuture;
  bool _isUploadingImage = false;
  bool _isEditing = false;
  bool _isSendingVerification = false;
  Timer? _emailCheckTimer;
  bool _verificationMailSent = false;


  late TextEditingController _nameController;
  

  // ==================== DATA ====================

  Future<User?> _getCurrentUser() async {
    return FirebaseAuth.instance.currentUser;
  }

  // ==================== AUTH ====================

  Future<void> _signOut() async {
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.pushReplacementNamed(context, '/login');
  }

  Future<void> _sendVerificationEmail(User user) async {
  try {
    setState(() {
      _isSendingVerification = true;
      _verificationMailSent = true;
    });

    await user.sendEmailVerification();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Verification email sent')),
      );
    }

    _startEmailVerificationCheck(user);
  } catch (e) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  } finally {
    if (mounted) {
      setState(() => _isSendingVerification = false);
    }
  }
}


  void _startEmailVerificationCheck(User user) {
  _emailCheckTimer?.cancel();

  // ⏱️ Check every 3 seconds, max 2 minutes
  int attempts = 0;
  const maxAttempts = 40; // 40 × 3s = 120 seconds

  _emailCheckTimer =
      Timer.periodic(const Duration(seconds: 3), (timer) async {
    attempts++;

    try {
      await user.reload();
      final refreshed = FirebaseAuth.instance.currentUser;

      if (refreshed?.emailVerified ?? false) {
        timer.cancel();
        if (mounted) {
          setState(() {
            _userFuture = _getCurrentUser();
            _verificationMailSent = false; // reset state
          });

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Email verified successfully')),
          );
        }
      }

      // ⛔ Stop after timeout
      if (attempts >= maxAttempts) {
        timer.cancel();
      }
    } catch (_) {
      // silently ignore reload errors
    }
  });
}


  // ==================== IMAGE ====================

  Future<void> _pickAndUploadImage() async {
    try {
      final picker = ImagePicker();
      final image =
          await picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
      if (image == null) return;

      setState(() => _isUploadingImage = true);

      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final ref = FirebaseStorage.instance
          .ref()
          .child('profile_pictures/${user.uid}.jpg');

      final snapshot = await ref.putFile(File(image.path));
      final url = await snapshot.ref.getDownloadURL();

      await user.updatePhotoURL(url);

      setState(() {
        _isUploadingImage = false;
        _userFuture = _getCurrentUser();
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile picture updated')),
        );
      }
    } catch (e) {
      setState(() => _isUploadingImage = false);
    }
  }

  // ==================== LIFECYCLE ====================

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _userFuture = _getCurrentUser();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        _nameController.text = user.displayName ?? '';
      }
      setState(() {});
    });
  }

  @override
  void dispose() {
    _emailCheckTimer?.cancel();
    _nameController.dispose();
    super.dispose();
  }

  // ==================== UI ====================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: FutureBuilder<User?>(
          future: _userFuture,
          builder: (context, snapshot) {
            final user = snapshot.data;

            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            

            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _buildHeader(),
                  const SizedBox(height: 16),
                  _buildProfileSection(user),
                  const SizedBox(height: 24),
                  _buildAccountInfo(user),
                  const SizedBox(height: 24),
                  _buildAccountStatus(user),
                  const SizedBox(height: 24),
                  _buildSignOutButton(),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: const [
        Icon(Icons.person, color: primaryColor),
        SizedBox(width: 8),
        Text('Profile',
            style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w600,
                color: primaryColor)),
      ],
    );
  }

  Widget _buildProfileSection(User? user) {
    return Column(
      children: [
        Stack(
          children: [
            CircleAvatar(
              radius: 56,
              backgroundImage:
                  user?.photoURL != null ? NetworkImage(user!.photoURL!) : null,
              child: user?.photoURL == null
                  ? const Icon(Icons.person, size: 48)
                  : null,
            ),
            Positioned(
              bottom: 0,
              right: 0,
              child: InkWell(
                onTap: _isUploadingImage ? null : _pickAndUploadImage,
                child: const CircleAvatar(
                  radius: 18,
                  backgroundColor: primaryColor,
                  child: Icon(Icons.camera_alt, size: 16, color: Colors.white),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _isEditing ? _buildEditFields(user) : _buildProfileText(user),
      ],
    );
  }

  Widget _buildProfileText(User? user) {
    return Column(
      children: [
        Text(user?.displayName ?? 'Your Name',
            style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: textPrimary)),
        const SizedBox(height: 6),
        Text(user?.email ?? '',
            style:
                const TextStyle(fontSize: 13, color: textSecondary)),
        IconButton(
          icon: const Icon(Icons.edit, color: primaryColor),
          onPressed: () => setState(() => _isEditing = true),
        ),
      ],
    );
  }

  Widget _buildEditFields(User? user) {
    return Column(
      children: [
        TextField(
          controller: _nameController,
          decoration: const InputDecoration(labelText: 'Name'),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton(
              onPressed: () async {
                if (user == null) return;
                await user.updateDisplayName(_nameController.text.trim());
                setState(() {
                  _isEditing = false;
                  _userFuture = _getCurrentUser();
                });
              },
              child: const Text('Save'),
            ),
            const SizedBox(width: 12),
            OutlinedButton(
              onPressed: () {
                setState(() => _isEditing = false);
                _nameController.text = user?.displayName ?? '';
              },
              child: const Text('Cancel'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAccountInfo(User? user) {
    return _card('Account Info', [
      _field('Email', user?.email ?? '—'),
       _field('Phone', user?.phoneNumber ?? '—'),
      _field('User ID', user?.uid ?? '—'),
    ]);
  }


  Widget _buildAccountStatus(User? user) {
  final isVerified = user?.emailVerified ?? false;

  return _card('Account Status', [
    Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text('Email Verified'),
        Chip(
          label: Text(
            isVerified ? 'Verified' : 'Not Verified',
            style: const TextStyle(color: Colors.white),
          ),
          backgroundColor: isVerified ? Colors.green : Colors.orange,
        ),
      ],
    ),

    const SizedBox(height: 12),

    if (!isVerified)
      SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: (_verificationMailSent || _isSendingVerification || user == null)
              ? null
              : () => _sendVerificationEmail(user),
          child: _verificationMailSent
              ? const Text('Verification mail sent')
              : const Text('Verify Email'),
        ),
      ),
  ]);
}


  Widget _buildSignOutButton() {
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(50),
        side: const BorderSide(color: Colors.redAccent),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
      onPressed: _signOut,
      child: const Text(
        'Sign Out',
        style:
            TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _card(String title, List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _field(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label.toUpperCase(),
              style:
                  const TextStyle(fontSize: 11, color: textSecondary)),
          Text(value,
              style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}
