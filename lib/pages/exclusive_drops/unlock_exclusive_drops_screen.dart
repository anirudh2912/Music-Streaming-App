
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
  int exclusiveCoins = 0; // Default value
  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    uid = FirebaseAuth.instance.currentUser?.uid;
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    try {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });

      if (uid == null) {
        setState(() {
          exclusiveCoins = 0;
          isLoading = false;
          errorMessage = 'User not authenticated';
        });
        return;
      }

      final userData = await _getUserData();
      setState(() {
        exclusiveCoins = userData?['exclusive_coins'] ?? 0;
        isLoading = false;
      });
    } catch (e) {
      print('Error loading user data: $e');
      setState(() {
        exclusiveCoins = 0;
        isLoading = false;
        errorMessage = 'Failed to load user data: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF3A1100),
              Color(0xFF000000),
            ],
          ),
        ),
        child: Column(
          children: [
            // Custom AppBar
            Container(
              padding: const EdgeInsets.only(top: 50, left: 16, right: 16, bottom: 16),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const Expanded(
                    child: Text(
                      'Unlock Exclusive Drops',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Row(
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
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 20,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Main content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    if (errorMessage != null)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade100,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.orange.shade300),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.warning, color: Colors.orange.shade700),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                errorMessage!,
                                style: TextStyle(
                                  color: Colors.orange.shade700,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            IconButton(
                              icon: Icon(Icons.refresh, color: Colors.orange.shade700),
                              onPressed: _loadUserData,
                              iconSize: 20,
                            ),
                          ],
                        ),
                      ),
                    const Text(
                      'Get access to exclusive music drops and\nstreams your favourite anytime.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        height: 1.4,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Use Coins to get the Exclusive Drops.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.white,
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
            // Buy Now button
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
                    side: BorderSide(color: Colors.white),
                    backgroundColor: Colors.transparent,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(25),
                    ),
                  ),
                  child: const Text(
                    'Buy Now',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<Map<String, dynamic>?> _getUserData() async {
    if (uid == null) return null;
    try {
      final docs = await _cosmosService.find('users', {'uid': uid});
      if (docs.isEmpty) return null;
      return Map<String, dynamic>.from(docs.first);
    } catch (e) {
      print('Error in _getUserData: $e');
      return null;
    }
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
          color: isSelected ? const Color(0xFF2A2A2A) : const Color(0xFF1A1A1A),
          border: Border.all(
            color: isSelected ? Colors.white : Colors.grey.shade600,
            width: isSelected ? 1.5 : 1.0,
          ),
          borderRadius: BorderRadius.circular(8),
          boxShadow: isSelected
              ? [
            BoxShadow(
              color: Colors.white.withOpacity(0.1),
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
                      'lib/assets/logo_without bg.png',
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
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      '#Exclusive Content',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.white,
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
                            color: Colors.white,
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
                    color: isSelected ? Colors.white : Colors.grey.shade400,
                    width: 2,
                  ),
                  color: isSelected ? Colors.white : Colors.transparent,
                ),
                child: isSelected
                    ? Center(
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.black,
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

