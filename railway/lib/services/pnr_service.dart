import 'dart:convert';
import 'package:http/http.dart' as http;

class PNRService {
  // Update this with your backend URL
  static const String baseUrl = 'http://localhost:5000';

  Future<Map<String, dynamic>> getPNRStatus(String pnrNumber) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/pnr/$pnrNumber'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('PNR Response: $data'); // Debug print
        return data;
      } else {
        print('Error Response: ${response.body}'); // Debug print
        throw Exception(
            'Failed to get PNR status: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      print('Error: $e'); // Debug print
      throw Exception('Error fetching PNR status: $e');
    }
  }
}
