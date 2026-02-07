import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  late Future<User?> _userFuture;

  Future<User?> _getCurrentUser() async {
    try {
      return FirebaseAuth.instance.currentUser;
    } catch (e) {
      debugPrint('Error fetching user: $e');
      return null;
    }
  }

  Future<void> _signOut(BuildContext context) async {
    try {
      await FirebaseAuth.instance.signOut();
      Navigator.pushReplacementNamed(context, '/login');
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error signing out: ${e.toString()}')),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    _userFuture = _getCurrentUser();
  }

  void _onTabSelected(int index) {
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: FutureBuilder<User?>(
          future: _userFuture,
          builder: (context, snapshot) {
            final user = snapshot.data;

            return Stack(
              children: [
                // Subtle background gradient
                Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFFF5F7FF), Color(0xFFEFF3FF)],
                    ),
                  ),
                ),

                // Main content
                Column(
                  children: [
                    // Top bar with dummy GPS button
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          IconButton(
                            onPressed: () async {
                              final confirm = await showDialog<bool>(
                                context: context,
                                builder: (context) => AlertDialog(
                                  title: const Text('Confirm sign out'),
                                  content: const Text('Are you sure you want to sign out?'),
                                  actions: [
                                    TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                                    TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Sign out')),
                                  ],
                                ),
                              );

                              if (confirm == true) {
                                await _signOut(context);
                              }
                            },
                            icon: const Icon(Icons.logout, color: Color(0xFF6B7280)),
                          ),
                          IconButton(
                            onPressed: () {
                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('GPS location (dummy)')));
                            },
                            icon: const Icon(Icons.gps_fixed, color: Color(0xFF2F6BED)),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 8),

                    // App title and primary CTA centered
                    Expanded(
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'The Path of the Chosen',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 34,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF163BB6),
                                height: 1.05,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Discover your direction. Start a short assessment to find curated career paths.',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
                            ),
                            const SizedBox(height: 32),
                            SizedBox(
                              width: 260,
                              height: 56,
                              child: ElevatedButton(
                                onPressed: () {
                                  // navigate to assessment flow (placeholder)
                                  Navigator.pushNamed(context, '/assessment');
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF163BB6),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                                  elevation: 4,
                                ),
                                child: const Text('Start Assessment', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                              ),
                            ),
                            const SizedBox(height: 20),
                            Text('The assessment is quick and personalized.', style: TextStyle(color: Colors.grey.shade600)),
                          ],
                        ),
                      ),
                    ),

                    // Bottom navigation
                    BottomNavigationBar(
                      currentIndex: _selectedIndex,
                      onTap: _onTabSelected,
                      selectedItemColor: const Color(0xFF163BB6),
                      items: const [
                        BottomNavigationBarItem(icon: Icon(Icons.home_filled), label: 'Main'),
                        BottomNavigationBarItem(icon: Icon(Icons.bookmark_border), label: 'Saved'),
                        BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
                      ],
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildContentForIndex(int index, User? user) {
    switch (index) {
      case 1:
        // Saved / recommendations placeholder
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text('Saved Recommendations', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            SizedBox(height: 10),
            Expanded(
              child: Center(child: Text('No saved recommendations yet.', style: TextStyle(color: Colors.black54))),
            ),
          ],
        );

      case 2:
        // Profile view
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Profile', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    CircleAvatar(radius: 28, backgroundColor: const Color(0xFFDDEBFF), child: Icon(Icons.person, size: 28, color: Colors.grey.shade700)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(user?.displayName ?? 'No name', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 4),
                          Text(user?.email ?? '', style: const TextStyle(color: Colors.black54)),
                        ],
                      ),
                    ),
                    SizedBox(
                      width: 120,
                      child: ElevatedButton(
                        onPressed: () async {
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text('Confirm sign out'),
                              content: const Text('Are you sure you want to sign out?'),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                                TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Sign out')),
                              ],
                            ),
                          );

                          if (confirm == true) {
                            await _signOut(context);
                          }
                        },
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
                        child: const Text('Sign out'),
                      ),
                    )
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Text('Account settings and preferences will appear here.', style: TextStyle(color: Colors.black54)),
          ],
        );

      case 0:
      default:
        // Main landing content
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Overview', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text('Welcome to The Path of the Chosen', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                    SizedBox(height: 8),
                    Text('Discover curated recommendations to advance your career. Use the tabs below to navigate.', style: TextStyle(color: Colors.black54)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: Center(
                child: Image(
                  image: AssetImage('assets/illustration.png'),
                  fit: BoxFit.contain,
                  // The asset may not exist; this is a gentle placeholder.
                ),
              ),
            ),
          ],
        );
    }
  }
}
