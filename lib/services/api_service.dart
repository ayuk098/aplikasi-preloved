import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:project_akhir_preloved/models/barang_model.dart';

class ApiService {
  static const String url =
      "https://api-preloved-ydhf.vercel.app/data_barang.json";

  Future<List<Barang>> fetchBarang() async {
    final response = await http.get(Uri.parse(url));

    if (response.statusCode == 200) {
      final Map<String, dynamic> jsonMap = json.decode(response.body);
      final List<dynamic> jsonData = jsonMap['data_barang'];

      return jsonData.map((item) => Barang.fromJson(item)).toList();
    } else {
      throw Exception('Failed to load data');
    }
  }
}
