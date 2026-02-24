import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../models/document_category.dart';
import '../../config/backend_config.dart';

class BackendApiService {
  static String? _accessToken;
  
  static void setToken(String token) {
    _accessToken = token;
  }

  static Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    if (_accessToken != null) 'Authorization': 'Bearer $_accessToken',
  };

  // ============ AUTH ============
  static Future<Map<String, dynamic>> login(String email, String password) async {
    final response = await http.post(
      Uri.parse('${BackendConfig.baseUrl}/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'password': password}),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      _accessToken = data['accessToken'];
      return data;
    } else {
      throw Exception('Login failed: ${response.body}');
    }
  }

  // ============ CATEGORIES ============
  static Future<List<MainCategory>> getCategories() async {
    final response = await http.get(
      Uri.parse('${BackendConfig.baseUrl}/category'),
      headers: _headers,
    );

    if (response.statusCode == 200) {
      final List data = jsonDecode(response.body);
      return data.map((item) => MainCategory.fromJson(item)).toList();
    } else {
      throw Exception('Failed to load categories');
    }
  }

  static Future<List<SubCategory>> getSubCategories(String mainCategoryId) async {
    final response = await http.get(
      Uri.parse('${BackendConfig.baseUrl}/category/$mainCategoryId/subcategories'),
      headers: _headers,
    );

    if (response.statusCode == 200) {
      final List data = jsonDecode(response.body);
      return data.map((item) => SubCategory.fromJson(item)).toList();
    } else {
      throw Exception('Failed to load subcategories');
    }
  }

  // ============ DOCUMENTS ============
  static Future<List<DocumentItem>> getDocumentsByType(String documentTypeId) async {
    final response = await http.get(
      Uri.parse('${BackendConfig.baseUrl}/document/type/$documentTypeId'),
      headers: _headers,
    );

    if (response.statusCode == 200) {
      final List data = jsonDecode(response.body);
      return data.map((item) => DocumentItem.fromJson(item)).toList();
    } else {
      throw Exception('Failed to load documents');
    }
  }

  static Future<List<DocumentItem>> searchDocuments(String query) async {
    final response = await http.get(
      Uri.parse('${BackendConfig.baseUrl}/document/search?query=$query'),
      headers: _headers,
    );

    if (response.statusCode == 200) {
      final List data = jsonDecode(response.body);
      return data.map((item) => DocumentItem.fromJson(item)).toList();
    } else {
      throw Exception('Search failed');
    }
  }
}
