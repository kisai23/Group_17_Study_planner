import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

// Backend address
String get baseUrl {
  if (kIsWeb) {
    return 'http://127.0.0.1:8000';
  }

  // Android emulator
  return 'http://10.0.2.2:8000';
}

// READ: Retrieve goals from MySQL
Future<List<Map<String, dynamic>>> getGoals() async {
  final response = await http.get(Uri.parse('$baseUrl/goals'));

  if (response.statusCode == 200) {
    final List data = jsonDecode(response.body);

    return data.map((goal) {
      return <String, dynamic>{
        'id': goal['id'],
        'subject': goal['subject'],
        'hours': goal['hours'],
        'done': goal['done'] == true || goal['done'] == 1,
      };
    }).toList();
  }

  throw Exception('Could not retrieve goals');
}

// CREATE: Save a new goal in MySQL
Future<int> insertGoal(Map<String, dynamic> goal) async {
  final response = await http.post(
    Uri.parse('$baseUrl/goals'),
    headers: {'Content-Type': 'application/json'},
    body: jsonEncode({
      'subject': goal['subject'],
      'hours': goal['hours'],
      'done': goal['done'] ?? false,
    }),
  );

  if (response.statusCode == 201 || response.statusCode == 200) {
    final data = jsonDecode(response.body);
    return data['id'];
  }

  throw Exception('Could not save goal: ${response.body}');
}

// UPDATE: Change completion status
Future<void> updateGoal(int id, bool done) async {
  final response = await http.put(
    Uri.parse('$baseUrl/goals/$id'),
    headers: {'Content-Type': 'application/json'},
    body: jsonEncode({'done': done}),
  );

  if (response.statusCode != 200) {
    throw Exception('Could not update goal');
  }
}

// DELETE: Remove a goal from MySQL
Future<void> deleteGoal(int id) async {
  final response = await http.delete(Uri.parse('$baseUrl/goals/$id'));

  if (response.statusCode != 200) {
    throw Exception('Could not delete goal');
  }
}
