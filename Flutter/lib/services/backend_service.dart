import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';

class BackendService {
  static const String baseUrl = "http://10.0.2.2:5000/api"; 
  // IMPORTANT:
  // If Android emulator use 10.0.2.2
  // If physical device use your laptop IP

  static Future<void> createUserOnBackend() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final token = await user.getIdToken();

    await http.post(
      Uri.parse("$baseUrl/create-user"),
      headers: {
        "Authorization": "Bearer $token",
        "Content-Type": "application/json"
      },
    );
  }
}
