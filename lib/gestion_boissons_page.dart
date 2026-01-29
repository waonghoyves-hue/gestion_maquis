import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

// Enum pour le type de boisson
enum TypeBoisson { Biere, Vin, Champagne, Liqueur }

// Modèle Boisson
class Boisson {
  String nom;
  TypeBoisson type;
  int bouteillesParCasier;
  int stockBouteilles;
  int prix;

  Boisson({
    required this.nom,
    required this.type,
    required this.bouteillesParCasier,
    this.stockBouteilles = 0,
    this.prix = 0,
  });

  // Pour sauvegarder dans SharedPreferences
  Map<String, dynamic> toMap() {
    return {
      'nom': nom,
      'type': type.index,
      'bouteillesParCasier': bouteillesParCasier,
      'stockBouteilles': stockBouteilles,
      'prix': prix,
    };
  }

  factory Boisson.fromMap(Map<String, dynamic> map) {
    return Boisson(
      nom: map['nom'],
      type: TypeBoisson.values[map['type']],
      bouteillesParCasier: map['bouteillesParCasier'],
      stockBouteilles: map['stockBouteilles'],
      prix: map['prix'],
    );
  }
}

class GestionBoissonsPage extends StatefulWidget {
  const GestionBoissonsPage({Key? key}) : super(key: key);

  @override
  State<GestionBoissonsPage> createState() => _GestionBoissonsPageState();
}

class _GestionBoissonsPageState extends State<GestionBoissonsPage> {
  List<Boisson> boissons = [];

  @override
  void initState() {
    super.initState();
    _loadBoissons();
  }

  // Charger les boissons depuis SharedPreferences
  Future<void> _loadBoissons() async {
    final prefs = await SharedPreferences.getInstance();
    final String? data = prefs.getString('boissons');
    if (data != null) {
      final List list = jsonDecode(data);
      setState(() {
        boissons = list.map((b) => Boisson.fromMap(b)).toList();
      });
    } else {
      // Valeurs par défaut
      setState(() {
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
              nom: 'Heineken',
              type: TypeBoisson.Biere,
              bouteillesParCasier: 24),
          Boisson(
              nom: 'Vin (100cl)',
              type: TypeBoisson.Vin,
              bouteillesParCasier: 12),
          Boisson(
              nom: 'Vin (50cl)',
              type: TypeBoisson.Vin,
              bouteillesParCasier: 12),
        ];
        _saveBoissons(); // sauvegarde initiale
      });
    }
  }

  // Sauvegarder les boissons
  Future<void> _saveBoissons() async {
    final prefs = await SharedPreferences.getInstance();
    final String data = jsonEncode(boissons.map((b) => b.toMap()).toList());
    await prefs.setString('boissons', data);
  }

  // Ajouter / Modifier boisson
  void _gererBoisson(Boisson boisson) {
    final prixCtrl = TextEditingController(text: boisson.prix.toString());
    final casierCtrl = TextEditingController();
    final bouteilleCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('🍺 ${boisson.nom}'),
        content: SingleChildScrollView(
          child: Column(
            children: [
              TextField(
                controller: prixCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Prix par bouteille (FCFA)',
                  prefixIcon: Icon(Icons.attach_money),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: casierCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText:
                      'Nombre de casiers (${boisson.bouteillesParCasier}/casier)',
                  prefixIcon: const Icon(Icons.inventory),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: bouteilleCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Bouteilles ajoutées',
                  prefixIcon: Icon(Icons.local_drink),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            child: const Text('Annuler'),
            onPressed: () => Navigator.pop(context),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.deepOrange),
            child: const Text('Enregistrer'),
            onPressed: () {
              setState(() {
                boisson.prix = int.tryParse(prixCtrl.text) ?? boisson.prix;
                final casiers = int.tryParse(casierCtrl.text) ?? 0;
                final bouteilles = int.tryParse(bouteilleCtrl.text) ?? 0;
                boisson.stockBouteilles +=
                    (casiers * boisson.bouteillesParCasier) + bouteilles;
              });
              _saveBoissons();
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }

  // Ajouter nouvelle boisson
  void _ajouterBoisson() {
    final nomCtrl = TextEditingController();
    final casierCtrl = TextEditingController();
    TypeBoisson? selectedType;

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('➕ Nouvelle boisson'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<TypeBoisson>(
              decoration: const InputDecoration(
                labelText: 'Type de boisson',
                prefixIcon: Icon(Icons.category),
              ),
              items: TypeBoisson.values.map((type) {
                return DropdownMenuItem(value: type, child: Text(type.name));
              }).toList(),
              onChanged: (val) => selectedType = val,
            ),
            const SizedBox(height: 10),
            TextField(
              controller: nomCtrl,
              decoration: const InputDecoration(
                labelText: 'Nom de la boisson',
                prefixIcon: Icon(Icons.local_bar),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: casierCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Bouteilles par casier',
                prefixIcon: Icon(Icons.inventory),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            child: const Text('Annuler'),
            onPressed: () => Navigator.pop(context),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.deepOrange),
            child: const Text('Ajouter'),
            onPressed: () {
              if (nomCtrl.text.isNotEmpty && selectedType != null) {
                setState(() {
                  boissons.add(
                    Boisson(
                      nom: nomCtrl.text,
                      type: selectedType!,
                      bouteillesParCasier: int.tryParse(casierCtrl.text) ?? 12,
                    ),
                  );
                });
                _saveBoissons();
                Navigator.pop(context);
              }
            },
          ),
        ],
      ),
    );
  }

  // Supprimer boisson
  void _supprimerBoisson(int index) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('❌ Supprimer la boisson'),
        content: const Text('Voulez-vous vraiment supprimer cette boisson ?'),
        actions: [
          TextButton(
            child: const Text('Non'),
            onPressed: () => Navigator.pop(context),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Oui, supprimer'),
            onPressed: () {
              setState(() {
                boissons.removeAt(index);
              });
              _saveBoissons();
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Groupement par type
    final Map<TypeBoisson, List<Boisson>> grouped = {};
    for (var type in TypeBoisson.values) {
      grouped[type] = boissons.where((b) => b.type == type).toList();
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestion des boissons'),
        backgroundColor: Colors.deepOrange,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: TypeBoisson.values.map((type) {
          final list = grouped[type]!;
          if (list.isEmpty) return const SizedBox.shrink();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                type.name.toUpperCase(),
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.deepOrange,
                ),
              ),
              const SizedBox(height: 10),
              Column(
                children: list.asMap().entries.map((entry) {
                  final i = entry.key;
                  final b = entry.value;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.08),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Colors.orange.withOpacity(0.2),
                        child: const Icon(
                          Icons.local_bar,
                          color: Colors.deepOrange,
                        ),
                      ),
                      title: Text(
                        b.nom,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      subtitle: Text(
                        'Stock : ${b.stockBouteilles} bt | Prix : ${b.prix} FCFA',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit, color: Colors.grey),
                            onPressed: () => _gererBoisson(b),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () => _supprimerBoisson(
                              boissons.indexOf(b),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
            ],
          );
        }).toList(),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.deepOrange,
        child: const Icon(Icons.add),
        onPressed: _ajouterBoisson,
      ),
    );
  }
}
