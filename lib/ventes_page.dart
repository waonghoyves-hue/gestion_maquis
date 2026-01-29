import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'gestion_boissons_page.dart';

class VentesPage extends StatefulWidget {
  final List<Boisson> boissons;

  const VentesPage({Key? key, required this.boissons}) : super(key: key);

  @override
  State<VentesPage> createState() => _VentesPageState();
}

class Vente {
  final Boisson boisson;
  final int casiers;
  final int bouteilles;
  final int montant;
  final DateTime date;

  Vente({
    required this.boisson,
    required this.casiers,
    required this.bouteilles,
    required this.montant,
    required this.date,
  });

  Map<String, dynamic> toMap() {
    return {
      'boisson': boisson.toMap(),
      'casiers': casiers,
      'bouteilles': bouteilles,
      'montant': montant,
      'date': date.toIso8601String(),
    };
  }

  factory Vente.fromMap(Map<String, dynamic> map) {
    return Vente(
      boisson: Boisson.fromMap(map['boisson']),
      casiers: map['casiers'],
      bouteilles: map['bouteilles'],
      montant: map['montant'],
      date: DateTime.parse(map['date']),
    );
  }
}

class _VentesPageState extends State<VentesPage> {
  TypeBoisson? selectedType;
  Boisson? selectedBoisson;
  final casierCtrl = TextEditingController();
  final bouteilleCtrl = TextEditingController();

  List<Vente> historiqueVentes = [];
  int totalVentes = 0;

  @override
  void initState() {
    super.initState();
    _loadVentes();
  }

  @override
  void dispose() {
    casierCtrl.dispose();
    bouteilleCtrl.dispose();
    super.dispose();
  }

  // Chargement des ventes et calcul du total
  Future<void> _loadVentes() async {
    final prefs = await SharedPreferences.getInstance();
    final String? data = prefs.getString('ventes');
    if (data != null) {
      final List list = jsonDecode(data);
      setState(() {
        historiqueVentes = list.map((v) => Vente.fromMap(v)).toList();
        totalVentes = historiqueVentes.fold(0, (sum, v) => sum + v.montant);
      });
    }
  }

  // Sauvegarde des ventes
  Future<void> _saveVentes() async {
    final prefs = await SharedPreferences.getInstance();
    final String data =
        jsonEncode(historiqueVentes.map((v) => v.toMap()).toList());
    await prefs.setString('ventes', data);
  }

  void _validerVente() {
    if (selectedBoisson == null) return;
    final casiers = int.tryParse(casierCtrl.text) ?? 0;
    final bouteilles = int.tryParse(bouteilleCtrl.text) ?? 0;
    final totalBouteilles =
        (casiers * selectedBoisson!.bouteillesParCasier) + bouteilles;

    if (totalBouteilles > selectedBoisson!.stockBouteilles) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("⚠️ Stock insuffisant"),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final montant = totalBouteilles * selectedBoisson!.prix;

    setState(() {
      selectedBoisson!.stockBouteilles -= totalBouteilles;

      final vente = Vente(
        boisson: selectedBoisson!,
        casiers: casiers,
        bouteilles: bouteilles,
        montant: montant,
        date: DateTime.now(),
      );

      historiqueVentes.insert(0, vente);
      totalVentes += montant;

      casierCtrl.clear();
      bouteilleCtrl.clear();
      selectedType = null;
      selectedBoisson = null;
    });

    _saveVentes();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          "✅ Vente enregistrée : $totalBouteilles bouteilles, $montant FCFA",
        ),
        backgroundColor: Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Map<TypeBoisson, List<Boisson>> grouped = {};
    for (var type in TypeBoisson.values) {
      grouped[type] = widget.boissons.where((b) => b.type == type).toList();
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("Ventes"),
        backgroundColor: Colors.deepOrange,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(50),
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Text(
              "Total ventes : $totalVentes FCFA",
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Formulaire de vente
          Card(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            elevation: 6,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  DropdownButtonFormField<TypeBoisson>(
                    decoration: const InputDecoration(
                      labelText: 'Type de boisson',
                      prefixIcon: Icon(Icons.category),
                    ),
                    items: TypeBoisson.values.map((type) {
                      return DropdownMenuItem(
                        value: type,
                        child: Text(type.name),
                      );
                    }).toList(),
                    onChanged: (val) {
                      setState(() {
                        selectedType = val;
                        selectedBoisson = null;
                      });
                    },
                    value: selectedType,
                  ),
                  const SizedBox(height: 12),
                  if (selectedType != null)
                    DropdownButtonFormField<Boisson>(
                      decoration: const InputDecoration(
                        labelText: 'Sélection boisson',
                        prefixIcon: Icon(Icons.local_bar),
                      ),
                      items: grouped[selectedType]!.map((b) {
                        return DropdownMenuItem(
                          value: b,
                          child: Text("${b.nom} (Stock: ${b.stockBouteilles})"),
                        );
                      }).toList(),
                      onChanged: (val) => setState(() {
                        selectedBoisson = val;
                      }),
                      value: selectedBoisson,
                    ),
                  const SizedBox(height: 12),
                  if (selectedBoisson != null) ...[
                    TextField(
                      controller: casierCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText:
                            "Casiers vendus (${selectedBoisson!.bouteillesParCasier}/casier)",
                        prefixIcon: const Icon(Icons.inventory),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: bouteilleCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: "Bouteilles vendues",
                        prefixIcon: Icon(Icons.local_drink),
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.check),
                      label: const Text("Valider la vente"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.deepOrange,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      onPressed: _validerVente,
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Historique des ventes
          const Text(
            "Historique des ventes",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          ...historiqueVentes.map((vente) {
            Color bgColor;
            switch (vente.boisson.type) {
              case TypeBoisson.Biere:
                bgColor = Colors.orange.shade100;
                break;
              case TypeBoisson.Vin:
                bgColor = Colors.red.shade100;
                break;
              case TypeBoisson.Champagne:
                bgColor = Colors.yellow.shade100;
                break;
              case TypeBoisson.Liqueur:
                bgColor = Colors.purple.shade100;
                break;
              default:
                bgColor = Colors.grey.shade100;
            }
            return Card(
              color: bgColor,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15)),
              margin: const EdgeInsets.symmetric(vertical: 6),
              child: ListTile(
                title: Text("${vente.boisson.nom}"),
                subtitle: Text(
                  "${vente.casiers} casiers + ${vente.bouteilles} bouteilles\n${vente.date.hour}:${vente.date.minute}",
                ),
                trailing: Text(
                  "${vente.montant} FCFA",
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            );
          }).toList(),
          if (historiqueVentes.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: Text("Aucune vente enregistrée pour l'instant."),
              ),
            ),
        ],
      ),
    );
  }
}
