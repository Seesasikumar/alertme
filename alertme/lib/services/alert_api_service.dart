import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

class Alert {
  final int? id;
  final String alertname;
  final int frequencySecs;
  final int beeps;

  Alert({this.id, required this.alertname, required this.frequencySecs, required this.beeps});

  factory Alert.fromJson(Map<String, dynamic> json) {
    return Alert(
      id: json['id'],
      alertname: json['alertname'],
      frequencySecs: json['frequency_secs'],
      beeps: json['beeps'],
    );
  }

  Map<String, dynamic> toJson() => {
        'alertname': alertname,
        'frequency_secs': frequencySecs,
        'beeps': beeps,
      };
}

class AlertApiService {
  static String get _baseUrl {
    // When running on Android emulator, use 10.0.2.2 to reach host machine
    if (Platform.isAndroid) return 'http://10.0.2.2:8000';
    return 'http://localhost:8000';
  }

  static Future<List<Alert>> getAlerts() async {
    final uri = Uri.parse('$_baseUrl/alerts/');
    final res = await http.get(uri);
    if (res.statusCode == 200) {
      final List<dynamic> data = json.decode(res.body);
      return data.map((e) => Alert.fromJson(e as Map<String, dynamic>)).toList();
    }
    throw Exception('Failed to load alerts: ${res.statusCode}');
  }

  static Future<Alert> createAlert({required String name, required int frequencySecs, required int beeps}) async {
    final uri = Uri.parse('$_baseUrl/alerts/');
    final res = await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: json.encode({
        'alertname': name,
        'frequency_secs': frequencySecs,
        'beeps': beeps,
      }),
    );

    if (res.statusCode == 201) {
      return Alert.fromJson(json.decode(res.body) as Map<String, dynamic>);
    }
    throw Exception('Failed to create alert: ${res.statusCode}');
  }
}
