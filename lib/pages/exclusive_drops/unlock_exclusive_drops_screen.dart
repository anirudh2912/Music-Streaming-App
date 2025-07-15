import 'package:flutter/material.dart';
import 'package:websonix/pages/exclusive_drops/checkout_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:websonix/services/cosmos_rest_service.dart';

class UnlockExclusiveDropsScreen extends StatefulWidget {
  const UnlockExclusiveDropsScreen({super.key});

  @override
  State<UnlockExclusiveDropsScreen> createState() =>
      _UnlockExclusiveDropsScreenState();
}

class _UnlockExclusiveDropsScreenState
    extends State<UnlockExclusiveDropsScreen> {
  int? selectedPackageIndex;
  String? uid;
  final CosmosRestService _cosmosService = CosmosRestService();

  @override
  void initState() {
    super.initState();
    uid = FirebaseAuth.instance.currentUser?.uid;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Unlock Exclusive Drops',
          style: TextStyle(
            fontSize: 15,
            color: Colors.black,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          FutureBuilder<Map<String, dynamic>?>(
            future: _getUserData(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Padding(
                  padding: const EdgeInsets.only(right: 16.0),
                  child: CircularProgressIndicator(),
                );
              }
              if (snapshot.hasError ||
                  !snapshot.hasData ||
                  snapshot.data == null) {
                return Padding(
                  padding: const EdgeInsets.only(right: 16.0),
                  child: Text('0', style: TextStyle(color: Colors.black)),
                );
              }
              int exclusiveCoins = snapshot.data?['exclusive_coins'] ?? 0;
              return Padding(
                padding: const EdgeInsets.only(right: 16.0),
                child: Row(
                  children: [
                    Image.asset(
                      'lib/assets/exclusive_coin.png',
                      height: 24,
                      width: 24,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '$exclusiveCoins',
                      style: const TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
      body: FutureBuilder<Map<String, dynamic>?>(
        future: _getUserData(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data == null) {
            return Center(child: Text('User not found'));
          }
          int exclusiveCoins = snapshot.data?['exclusive_coins'] ?? 0;
          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const Text(
                        'Get access to exclusive music drops and\nstreams your favourite anytime.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          height: 1.4,
                          color: Colors.black,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Use Coins to get the Exclusive Drops.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.black,
                        ),
                      ),
                      const SizedBox(height: 24),
                      _buildPackageCard(
                        index: 0,
                        streamCount: '1000',
                        coinAmount: '1000',
                        price: 'Rs. 50',
                      ),
                      const SizedBox(height: 16),
                      _buildPackageCard(
                        index: 1,
                        streamCount: '100',
                        coinAmount: '100',
                        price: 'Rs. 35',
                      ),
                      const SizedBox(height: 16),
                      _buildPackageCard(
                        index: 2,
                        streamCount: '10',
                        coinAmount: '10',
                        price: 'Rs. 29',
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: selectedPackageIndex != null
                        ? () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => CheckoutScreen(
                                  selectedPackageIndex: selectedPackageIndex,
                                  streamCount: '1000',
                                  coinAmount: '1000',
                                  price: 'Rs. 50',
                                ),
                              ),
                            );
                          }
                        : null,
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: Colors.grey.shade800),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                    ),
                    child: const Text(
                      'Buy Now',
                      style: TextStyle(
                        color: Colors.black,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<Map<String, dynamic>?> _getUserData() async {
    if (uid == null) return null;
    final docs = await _cosmosService.find('users', {'_id': uid});
    if (docs.isEmpty) return null;
    return Map<String, dynamic>.from(docs.first);
  }

  Widget _buildPackageCard({
    required int index,
    required String streamCount,
    required String coinAmount,
    required String price,
  }) {
    bool isSelected = selectedPackageIndex == index;
    void _onPackageSelected(
        int index, String streamCount, String coinAmount, String price) {
      setState(() {
        selectedPackageIndex = index;
      });
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => CheckoutScreen(
            selectedPackageIndex: index,
            streamCount: streamCount,
            coinAmount: coinAmount,
            price: price,
          ),
        ),
      );
    }

    return GestureDetector(
      onTap: () {
        _onPackageSelected(index, streamCount, coinAmount, price);
      },
      child: Container(
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFEEEEEE) : Colors.white,
          border: Border.all(
            color: isSelected ? Colors.black : Colors.grey.shade300,
            width: isSelected ? 1.5 : 1.0,
          ),
          borderRadius: BorderRadius.circular(8),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.2),
                    spreadRadius: 1,
                    blurRadius: 2,
                    offset: const Offset(0, 1),
                  )
                ]
              : [],
        ),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Row(
            children: [
              Stack(
                alignment: Alignment.bottomLeft,
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    color: const Color(0xFF1A0933),
                    child: Image.asset(
                      'lib/assets/logo.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                  Container(
                    color: Colors.black.withOpacity(0.7),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    child: const Text(
                      'Exclusive Drop',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$streamCount streams',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      '#Exclusive Content',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Image.asset(
                          'lib/assets/exclusive_coin.png',
                          height: 18,
                          width: 18,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '$coinAmount= $price',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.black,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSelected ? Colors.black : Colors.grey.shade400,
                    width: 2,
                  ),
                  color: isSelected ? Colors.black : Colors.white,
                ),
                child: isSelected
                    ? Center(
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white,
                          ),
                        ),
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
