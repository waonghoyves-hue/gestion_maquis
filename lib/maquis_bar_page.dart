import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'gestion_boissons_page.dart';
import 'ventes_page.dart';

class MaquisBarPage extends StatefulWidget {
  const MaquisBarPage({Key? key}) : super(key: key);

  @override
  State<MaquisBarPage> createState() => _MaquisBarPageState();
}

class _MaquisBarPageState extends State<MaquisBarPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnim;

  List<Boisson> boissons = [];

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    );
    _fadeAnim = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);
    _controller.forward();

    _loadBoissons();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkStockAlert();
    });
  }

  void _checkStockAlert() {
    int total = boissons.fold(0, (sum, b) => sum + b.stockBouteilles);
    if (total <= 10) {
      _showAlert('⚠️ Stock faible : pensez à réapprovisionner', Colors.orange);
    }
  }

  void _showAlert(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );
  }

  Future<void> _loadBoissons() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString('boissons');
    if (data != null) {
      final list = jsonDecode(data) as List;
      setState(() {
        boissons = list.map((b) => Boisson.fromMap(b)).toList();
      });
    } else {
      // Liste par défaut si jamais rien n'est sauvegardé
      boissons = [
        Boisson(
            nom: 'Bock (66cl)',
            type: TypeBoisson.Biere,
            bouteillesParCasier: 12),
        Boisson(
            nom: 'Beaufort (50cl)',
            type: TypeBoisson.Biere,
            bouteillesParCasier: 12),
        Boisson(
            nom: 'Desperados',
            type: TypeBoisson.Biere,
            bouteillesParCasier: 24),
        Boisson(
            nom: 'Heineken', type: TypeBoisson.Biere, bouteillesParCasier: 24),
        Boisson(
            nom: 'Vin (100cl)', type: TypeBoisson.Vin, bouteillesParCasier: 12),
        Boisson(
            nom: 'Vin (50cl)', type: TypeBoisson.Vin, bouteillesParCasier: 12),
      ];
    }
  }

  Future<void> _saveBoissons() async {
    final prefs = await SharedPreferences.getInstance();
    final data = jsonEncode(boissons.map((b) => b.toMap()).toList());
    await prefs.setString('boissons', data);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F4F4),
      body: FadeTransition(
        opacity: _fadeAnim,
        child: Column(
          children: [
            // HEADER
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 50, 20, 30),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFFFF6F00), Color(0xFFFF8F00)],
                ),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(30),
                  bottomRight: Radius.circular(30),
                ),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Gestion Maquis / Bar',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Boissons, stock et ventes simplifiés',
                    style: TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            // DASHBOARD
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: GridView.count(
                  crossAxisCount: 2,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  children: [
                    _card(
                      icon: Icons.local_bar,
                      title: 'Gestion des boissons',
                      subtitle: 'Prix & quantités',
                      color: Colors.deepOrange,
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => GestionBoissonsPage(),
                          ),
                        );
                        // Recharger les boissons après modification
                        _loadBoissons();
                      },
                    ),
                    _card(
                      icon: Icons.inventory,
                      title: 'Stock',
                      subtitle: 'Casiers & bouteilles',
                      color: Colors.blue,
                    ),
                    _card(
                      icon: Icons.attach_money,
                      title: 'Ventes',
                      subtitle: 'Calcul automatique',
                      color: Colors.green,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => VentesPage(boissons: boissons),
                          ),
                        );
                      },
                    ),
                    _card(
                      icon: Icons.history,
                      title: 'Historique',
                      subtitle: 'Entrées & sorties',
                      color: Colors.purple,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(25),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(25),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.25),
              blurRadius: 10,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 30,
              backgroundColor: color.withOpacity(0.2),
              child: Icon(icon, color: color, size: 32),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
