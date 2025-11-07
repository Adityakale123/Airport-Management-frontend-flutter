import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';
import '../models/user.dart';
import '../models/flight.dart';
import '../models/passenger.dart';
import '../models/booking.dart';
import '../models/staff.dart';
import '../models/terminal.dart';

class ApiService {
  // Helper to parse error messages from response body
  String _parseErrorMessage(String body) {
    try {
      final parsed = jsonDecode(body);
      return parsed['message'] ?? parsed['error'] ?? body;
    } catch (_) {
      return body;
    }
  }
  // Base URL selection:
  // - You can override at compile/run time with --dart-define=API_BASE_URL=<url>
  // - When running on the web, use localhost
  // - When running on an Android emulator (AVD) the host machine is reachable at 10.0.2.2
  // - For a real device, set API_BASE_URL to http://<YOUR_PC_IP>:8081/api and make sure
  //   the backend binds to 0.0.0.0 and the firewall allows incoming connections.
  static const String _envApiBaseUrl = String.fromEnvironment('API_BASE_URL', defaultValue: '');

  static String get baseUrl {
    if (_envApiBaseUrl.isNotEmpty) {
      return _envApiBaseUrl;
    }
    if (kIsWeb) {
      return 'http://localhost:8081/api';
    }
    // Default for native (assume Android emulator). For real devices set API_BASE_URL.
    return 'http://10.0.2.2:8081/api';
  }

  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  Future<Map<String, String>> getHeaders() async {
    final token = await getToken();
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  // Check if user is logged in (has valid token)
  Future<bool> isLoggedIn() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }

  // Clear auth token (logout)
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
  }

  // Handle common auth errors
  Never _handleAuthError(http.Response response) {
    switch (response.statusCode) {
      case 401:
        throw Exception('Authentication required. Please log in.');
      case 403:
        throw Exception('Access denied. You do not have permission for this action.');
      default:
        final errorMsg = _parseErrorMessage(response.body);
        throw Exception('Request failed: $errorMsg');
    }
  }

  // ========== USER AUTH APIs ==========
  Future<Map<String, dynamic>> userLogin(String email, String password) async {
    try {
      final requestBody = {
        'email': email.trim(),
        'password': password
      };

      final response = await http.post(
        Uri.parse('$baseUrl/user/auth/login'),
        headers: {
          'Content-Type': 'application/json'
        },
        body: jsonEncode(requestBody),
      );

      // For debugging - see exactly what the server sends back
      print('Login response status: ${response.statusCode}');
      print('Login response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        
        // Store the token for future authenticated requests
        if (data['token'] != null) {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('token', data['token']);
          print('Token stored successfully');
        } else {
          print('Warning: No token in login response');
        }
        
        return data;
      } else if (response.statusCode == 401) {
        throw Exception('Invalid email or password. Please try again.');
      } else if (response.statusCode == 403) {
        throw Exception('Access denied. Please check your credentials.');
      } else {
        final errorMsg = _parseErrorMessage(response.body);
        throw Exception('Login failed: $errorMsg');
      }
    } catch (e) {
      print('Login error: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> userRegister(Map<String, dynamic> data) async {
    try {
      // Log the request details for debugging
      print('Sending registration request to: $baseUrl/user/auth/register');
      print('Request body: ${jsonEncode(data)}');

      final response = await http.post(
        Uri.parse('$baseUrl/user/auth/register'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode(data),
      );

      print('Registration response status: ${response.statusCode}');
      print('Registration response body: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        final errorMsg = _parseErrorMessage(response.body);
        throw Exception('Registration failed: $errorMsg');
      }
    } catch (e) {
      print('Registration error: $e');
      rethrow;
    }
  }

  // ========== USER BOOKINGS APIs ==========
  Future<List<Booking>> getUserBookings() async {
    if (!await isLoggedIn()) {
      throw Exception('Please log in to view your bookings');
    }

    final response = await http.get(
      Uri.parse('$baseUrl/user/bookings'),
      headers: await getHeaders(),
    );

    if (response.statusCode == 200) {
      List<dynamic> data = jsonDecode(response.body);
      return data.map((json) => Booking.fromJson(json)).toList();
    } else if (response.statusCode == 401 || response.statusCode == 403) {
      _handleAuthError(response);
    } else {
      throw Exception('Failed to load bookings: ${_parseErrorMessage(response.body)}');
    }
  }

  Future<Booking> getUserBookingById(int id) async {
    final response = await http.get(
      Uri.parse('$baseUrl/user/bookings/$id'),
      headers: await getHeaders(),
    );

    if (response.statusCode == 200) {
      return Booking.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to load booking');
    }
  }

  Future<Booking> createUserBooking(Map<String, dynamic> data) async {
    final response = await http.post(
      Uri.parse('$baseUrl/user/bookings'),
      headers: await getHeaders(),
      body: jsonEncode(data),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return Booking.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to create booking');
    }
  }

  Future<Booking> updateUserBooking(int id, Map<String, dynamic> data) async {
    final response = await http.put(
      Uri.parse('$baseUrl/user/bookings/$id'),
      headers: await getHeaders(),
      body: jsonEncode(data),
    );

    if (response.statusCode == 200) {
      return Booking.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to update booking');
    }
  }

  Future<void> deleteUserBooking(int id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/user/bookings/$id'),
      headers: await getHeaders(),
    );

    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Failed to delete booking');
    }
  }

  // ========== USER PASSENGERS APIs ==========
  Future<List<Passenger>> getUserPassengers() async {
    final response = await http.get(
      Uri.parse('$baseUrl/user/passengers'),
      headers: await getHeaders(),
    );

    if (response.statusCode == 200) {
      List<dynamic> data = jsonDecode(response.body);
      return data.map((json) => Passenger.fromJson(json)).toList();
    } else {
      throw Exception('Failed to load passengers');
    }
  }

  Future<Passenger> getUserPassengerById(int id) async {
    final response = await http.get(
      Uri.parse('$baseUrl/user/passengers/$id'),
      headers: await getHeaders(),
    );

    if (response.statusCode == 200) {
      return Passenger.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to load passenger');
    }
  }

  Future<Passenger> createUserPassenger(Map<String, dynamic> data) async {
    final response = await http.post(
      Uri.parse('$baseUrl/user/passengers'),
      headers: await getHeaders(),
      body: jsonEncode(data),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return Passenger.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to create passenger');
    }
  }

  Future<Passenger> updateUserPassenger(
    int id,
    Map<String, dynamic> data,
  ) async {
    final response = await http.put(
      Uri.parse('$baseUrl/user/passengers/$id'),
      headers: await getHeaders(),
      body: jsonEncode(data),
    );

    if (response.statusCode == 200) {
      return Passenger.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to update passenger');
    }
  }

  Future<void> deleteUserPassenger(int id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/user/passengers/$id'),
      headers: await getHeaders(),
    );

    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Failed to delete passenger');
    }
  }

  // ========== ADMIN FLIGHTS APIs ==========
  Future<List<Flight>> getAdminFlights() async {
    final response = await http.get(
      Uri.parse('$baseUrl/admin/flights'),
      headers: await getHeaders(),
    );

    if (response.statusCode == 200) {
      List<dynamic> data = jsonDecode(response.body);
      return data.map((json) => Flight.fromJson(json)).toList();
    } else {
      throw Exception('Failed to load flights');
    }
  }

  Future<Flight> getAdminFlightById(int id) async {
    final response = await http.get(
      Uri.parse('$baseUrl/admin/flights/$id'),
      headers: await getHeaders(),
    );

    if (response.statusCode == 200) {
      return Flight.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to load flight');
    }
  }

  Future<Flight> createAdminFlight(Map<String, dynamic> data) async {
    final response = await http.post(
      Uri.parse('$baseUrl/admin/flights'),
      headers: await getHeaders(),
      body: jsonEncode(data),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return Flight.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to create flight');
    }
  }

  Future<Flight> updateAdminFlight(int id, Map<String, dynamic> data) async {
    final response = await http.put(
      Uri.parse('$baseUrl/admin/flights/$id'),
      headers: await getHeaders(),
      body: jsonEncode(data),
    );

    if (response.statusCode == 200) {
      return Flight.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to update flight');
    }
  }

  Future<void> deleteAdminFlight(int id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/admin/flights/$id'),
      headers: await getHeaders(),
    );

    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Failed to delete flight');
    }
  }

  // ========== ADMIN STAFF APIs ==========
  Future<List<Staff>> getAdminStaff() async {
    final response = await http.get(
      Uri.parse('$baseUrl/admin/staff'),
      headers: await getHeaders(),
    );

    if (response.statusCode == 200) {
      List<dynamic> data = jsonDecode(response.body);
      return data.map((json) => Staff.fromJson(json)).toList();
    } else {
      throw Exception('Failed to load staff');
    }
  }

  Future<Staff> getAdminStaffById(int id) async {
    final response = await http.get(
      Uri.parse('$baseUrl/admin/staff/$id'),
      headers: await getHeaders(),
    );

    if (response.statusCode == 200) {
      return Staff.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to load staff');
    }
  }

  Future<Staff> createAdminStaff(Map<String, dynamic> data) async {
    final response = await http.post(
      Uri.parse('$baseUrl/admin/staff'),
      headers: await getHeaders(),
      body: jsonEncode(data),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return Staff.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to create staff');
    }
  }

  Future<Staff> updateAdminStaff(int id, Map<String, dynamic> data) async {
    final response = await http.put(
      Uri.parse('$baseUrl/admin/staff/$id'),
      headers: await getHeaders(),
      body: jsonEncode(data),
    );

    if (response.statusCode == 200) {
      return Staff.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to update staff');
    }
  }

  Future<void> deleteAdminStaff(int id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/admin/staff/$id'),
      headers: await getHeaders(),
    );

    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Failed to delete staff');
    }
  }

  // ========== ADMIN TERMINALS APIs ==========
  Future<List<Terminal>> getAdminTerminals() async {
    final response = await http.get(
      Uri.parse('$baseUrl/admin/terminals'),
      headers: await getHeaders(),
    );

    if (response.statusCode == 200) {
      List<dynamic> data = jsonDecode(response.body);
      return data.map((json) => Terminal.fromJson(json)).toList();
    } else {
      throw Exception('Failed to load terminals');
    }
  }

  Future<Terminal> getAdminTerminalById(int id) async {
    final response = await http.get(
      Uri.parse('$baseUrl/admin/terminals/$id'),
      headers: await getHeaders(),
    );

    if (response.statusCode == 200) {
      return Terminal.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to load terminal');
    }
  }

  Future<Terminal> createAdminTerminal(Map<String, dynamic> data) async {
    final response = await http.post(
      Uri.parse('$baseUrl/admin/terminals'),
      headers: await getHeaders(),
      body: jsonEncode(data),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return Terminal.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to create terminal');
    }
  }

  Future<Terminal> updateAdminTerminal(
    int id,
    Map<String, dynamic> data,
  ) async {
    final response = await http.put(
      Uri.parse('$baseUrl/admin/terminals/$id'),
      headers: await getHeaders(),
      body: jsonEncode(data),
    );

    if (response.statusCode == 200) {
      return Terminal.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to update terminal');
    }
  }

  Future<void> deleteAdminTerminal(int id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/admin/terminals/$id'),
      headers: await getHeaders(),
    );

    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Failed to delete terminal');
    }
  }
}
