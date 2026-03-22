import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:http/http.dart' as http;

import '../services/weather_service.dart';

class Responsive {
  static bool isMobile(BuildContext context) =>
      MediaQuery.of(context).size.width < 600;

  static bool isDesktop(BuildContext context) =>
      MediaQuery.of(context).size.width >= 1024;
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final cityController = TextEditingController();
  final weatherService = WeatherService();

  Map<String, dynamic>? weatherData;
  List forecastData = [];
  List<String> favorites = [];

  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    loadFavorites();
  }

  Future<void> fetchWeather() async {
    if (cityController.text.trim().isEmpty) return;

    setState(() => isLoading = true);

    try {
      final data = await weatherService.getWeather(cityController.text);
      final forecast = await weatherService.getForecast(cityController.text);

      setState(() {
        weatherData = data;
        forecastData = forecast;
      });
    } catch (e) {
      showSnack(e.toString());
    }

    setState(() => isLoading = false);
  }

  Future<void> getLocationWeather() async {
    setState(() => isLoading = true);

    Position pos = await Geolocator.getCurrentPosition();

    final url =
        "https://api.openweathermap.org/data/2.5/weather?lat=${pos.latitude}&lon=${pos.longitude}&appid=${weatherService.apiKey}&units=metric";

    final res = await http.get(Uri.parse(url));

    setState(() {
      weatherData = json.decode(res.body);
      isLoading = false;
    });
  }

  Future<void> saveCity(String city) async {
    final prefs = await SharedPreferences.getInstance();
    if (!favorites.contains(city)) {
      favorites.add(city);
      prefs.setStringList('cities', favorites);
    }
    setState(() {});
  }

  Future<void> loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    favorites = prefs.getStringList('cities') ?? [];
    setState(() {});
  }

  void showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Widget buildChart(double width) {
    return SizedBox(
      height: width * 0.4,
      child: LineChart(
        LineChartData(
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(show: false),
          lineBarsData: [
            LineChartBarData(
              spots: List.generate(
                forecastData.length > 8 ? 8 : forecastData.length,
                (i) => FlSpot(
                  i.toDouble(),
                  forecastData[i]['main']['temp'].toDouble(),
                ),
              ),
              isCurved: true,
              dotData: FlDotData(show: false),
            ),
          ],
        ),
      ),
    );
  }

  Widget infoCard(String title, String value, IconData icon, double width) {
    return Container(
      width: width * 0.35,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Icon(icon, color: Colors.white),
          Text(title, style: const TextStyle(color: Colors.white70)),
          Text(value, style: const TextStyle(color: Colors.white)),
        ],
      ),
    );
  }

  Widget forecastList(double width) {
    return SizedBox(
      height: width * 0.25,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: forecastData.length > 8 ? 8 : forecastData.length,
        itemBuilder: (c, i) {
          final item = forecastData[i];
          return Container(
            width: width * 0.2,
            margin: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  "${item['main']['temp']}°C",
                  style: const TextStyle(color: Colors.white),
                ),
                Image.network(
                  "https://openweathermap.org/img/wn/${item['weather'][0]['icon']}.png",
                  height: width * 0.1,
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        double width = constraints.maxWidth;

        bool isDay =
            weatherData != null &&
            weatherData!['weather'][0]['icon'].contains('d');

        return Scaffold(
          body: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isDay
                    ? [Color(0xFF4facfe), Color(0xFF00f2fe)]
                    : [Color(0xFF141E30), Color(0xFF243B55)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
            child: SafeArea(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(width * 0.05),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: cityController,
                            style: const TextStyle(color: Colors.white),
                            decoration: InputDecoration(
                              hintText: "Enter City",
                              filled: true,
                              fillColor: Colors.white.withOpacity(0.2),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(15),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.my_location,
                            color: Colors.white,
                          ),
                          onPressed: getLocationWeather,
                        ),
                        IconButton(
                          icon: const Icon(Icons.favorite, color: Colors.white),
                          onPressed: () => saveCity(cityController.text),
                        ),
                      ],
                    ),

                    ElevatedButton(
                      onPressed: fetchWeather,
                      child: const Text("Search"),
                    ),

                    const SizedBox(height: 20),

                    if (isLoading)
                      const CircularProgressIndicator(color: Colors.white),

                    if (weatherData != null)
                      Column(
                        children: [
                          Text(
                            weatherData!['name'],
                            style: TextStyle(
                              fontSize: width * 0.05,
                              color: Colors.white,
                            ),
                          ),

                          Image.network(
                            "https://openweathermap.org/img/wn/${weatherData!['weather'][0]['icon']}@4x.png",
                            height: width * 0.25,
                          ),

                          Text(
                            "${weatherData!['main']['temp']}°C",
                            style: TextStyle(
                              fontSize: width * 0.1,
                              color: Colors.white,
                            ),
                          ),

                          const SizedBox(height: 20),

                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              infoCard(
                                "Humidity",
                                "${weatherData!['main']['humidity']}%",
                                Icons.water_drop,
                                width,
                              ),
                              infoCard(
                                "Wind",
                                "${weatherData!['wind']['speed']} m/s",
                                Icons.air,
                                width,
                              ),
                            ],
                          ),

                          const SizedBox(height: 20),

                          forecastList(width),

                          const SizedBox(height: 20),

                          buildChart(width),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
