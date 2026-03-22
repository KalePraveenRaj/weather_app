import 'dart:convert';
import 'package:http/http.dart' as http;

class WeatherService {
  final String apiKey = "97875ade082d02fe5fd911302deb6999";

  Future<Map<String, dynamic>> getWeather(String city) async {
    final url =
        "https://api.openweathermap.org/data/2.5/weather?q=$city&appid=$apiKey&units=metric";

    final res = await http.get(Uri.parse(url));

    if (res.statusCode == 200) {
      return json.decode(res.body);
    } else {
      throw Exception(json.decode(res.body)['message']);
    }
  }

  Future<List<dynamic>> getForecast(String city) async {
    final url =
        "https://api.openweathermap.org/data/2.5/forecast?q=$city&appid=$apiKey&units=metric";

    final res = await http.get(Uri.parse(url));

    if (res.statusCode == 200) {
      return json.decode(res.body)['list'];
    } else {
      throw Exception("Forecast error");
    }
  }
}
