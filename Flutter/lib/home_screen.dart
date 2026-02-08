import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'settings_screen.dart';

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
                    // Top bar with profile and GPS button
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Profile button
                          CircleAvatar(
                            radius: 20,
                            backgroundColor: const Color(0xFFDDEBFF),
                            child: IconButton(
                              onPressed: () {
                                Navigator.pushNamed(context, '/profile');
                              },
                              icon: Icon(Icons.person, size: 24, color: Colors.grey.shade700),
                              padding: EdgeInsets.zero,
                            ),
                          ),
                          Row(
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
                        ],
                      ),
                    ),

                    const SizedBox(height: 8),

                    // Content based on selected tab
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: _buildContentForIndex(_selectedIndex, user),
                      ),
                    ),

                    // Bottom navigation
                    BottomNavigationBar(
                        currentIndex: _selectedIndex,
                        onTap: _onTabSelected,
                        selectedItemColor: const Color(0xFF163BB6),
                        items: const [
                          BottomNavigationBarItem(
                            icon: Icon(Icons.home),
                            label: 'Home',
                          ),
                          BottomNavigationBarItem(
                            icon: Icon(Icons.bookmark_border),
                            label: 'Saved',
                          ),
                          BottomNavigationBarItem(
                            icon: Icon(Icons.settings),
                            label: 'Settings',
                      ),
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
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const [
          Text(
            'Saved Recommendations',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          SizedBox(height: 10),
          Expanded(
            child: Center(
              child: Text(
                'No saved recommendations yet.',
                style: TextStyle(color: Colors.black54),
              ),
            ),
          ),
        ],
      );

    case 2:
      return const SettingsScreen();

    case 0:
    default:
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Overview',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Padding(
              padding: EdgeInsets.all(14),
              child: Text(
                'Discover curated recommendations to advance your career.',
              ),
            ),
          ),
        ],
      );
  }
}

}
