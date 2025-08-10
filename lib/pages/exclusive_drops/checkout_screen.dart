import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:websonix/services/cosmos_rest_service.dart';
import 'package:websonix/pages/exclusive_drops/payment_confirmation.dart';
import 'package:websonix/services/webs_token_service.dart'; // Add this import

class CheckoutScreen extends StatefulWidget {
  final int? selectedPackageIndex;
  final String streamCount;
  final String coinAmount;
  final String price;

  const CheckoutScreen({
    Key? key,
    this.selectedPackageIndex,
    required this.streamCount,
    required this.coinAmount,
    required this.price,
  }) : super(key: key);

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  String selectedPaymentMethod = 'card'; // Default to card payment
  final TextEditingController cardNumberController = TextEditingController();
  final TextEditingController nameController = TextEditingController();
  final TextEditingController expiryDateController = TextEditingController();
  final TextEditingController cvvController = TextEditingController();
  final TextEditingController upiIdController = TextEditingController();
  bool isLoading = false;

  @override
  Widget build(BuildContext context) {
    return isLoading
        ? Scaffold(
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
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                    SizedBox(height: 20),
                    Text(
                      'Processing your purchase...',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                      ),
                    ),
                    SizedBox(height: 10),
                    Text(
                      'Please wait while we transfer your WEBS tokens',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
        : Scaffold(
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
                  AppBar(
                    backgroundColor: Colors.transparent,
                    elevation: 0,
                    centerTitle: true,
                    iconTheme: const IconThemeData(color: Colors.white),
                    title: const Text(
                      "Checkout",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Selected Package Summary
                          Container(
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey.shade300),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    Row(
                                      children: [
                                        Image.asset(
                                          'lib/assets/exclusive_coin.png',
                                          height: 24,
                                          width: 24,
                                          errorBuilder:
                                              (context, error, stackTrace) {
                                            return Icon(Icons.monetization_on,
                                                color: Colors.amber, size: 24);
                                          },
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          widget.coinAmount,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const Spacer(),
                                    // Price
                                    Text(
                                      widget.price,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ],
                                ),
                                SizedBox(height: 4),
                                Row(
                                  children: [
                                    // Image - RESOLVED: Using white logo instead of dark purple
                                    Stack(
                                      alignment: Alignment.bottomLeft,
                                      children: [
                                        Container(
                                          width: 70,
                                          height: 70,
                                          color: Colors
                                              .transparent, // Removed dark purple background
                                          child: Image.asset(
                                            'lib/assets/logo_without bg.png', // Using white logo
                                            fit: BoxFit.contain,
                                            errorBuilder:
                                                (context, error, stackTrace) {
                                              return Icon(Icons.music_note,
                                                  color: Colors.white,
                                                  size: 40);
                                            },
                                          ),
                                        ),
                                        Container(
                                          color: Colors.black.withOpacity(0.7),
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 4, vertical: 2),
                                          child: const Text(
                                            'Exclusive Drop',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 9,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(width: 16),
                                    // Stream details
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          '#Exclusive Content',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 14,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${widget.streamCount} streams',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 20),

                          // Payment method section
                          const Text(
                            'Payment method',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          const SizedBox(height: 16),

                          // Payment methods
                          Row(
                            children: [
                              // Card payment option
                              Expanded(
                                child: GestureDetector(
                                  onTap: () {
                                    setState(() {
                                      selectedPaymentMethod = 'card';
                                    });
                                  },
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: selectedPaymentMethod == 'card'
                                          ? null
                                          : const Color(0xFF000000),
                                      gradient: selectedPaymentMethod == 'card'
                                          ? LinearGradient(
                                              colors: [
                                                const Color(0xFF36215A),
                                                const Color(0xFFEC8136),
                                              ],
                                            )
                                          : null,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    padding: const EdgeInsets.all(12),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Image.asset(
                                              'lib/assets/visa_logo.png', // Using available visa logo
                                              height: 24,
                                              width: 36,
                                              errorBuilder:
                                                  (context, error, stackTrace) {
                                                return Icon(Icons.credit_card,
                                                    color: Colors.white,
                                                    size: 24);
                                              },
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              'Card',
                                              style: TextStyle(
                                                color: selectedPaymentMethod ==
                                                        'card'
                                                    ? Colors.white
                                                    : Colors.white,
                                                fontSize: 16,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          'Pay using your credit or debit card',
                                          style: TextStyle(
                                            color:
                                                selectedPaymentMethod == 'card'
                                                    ? Colors.white
                                                    : Colors.white,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),

                              const SizedBox(width: 12),

                              // UPI payment option
                              Expanded(
                                child: GestureDetector(
                                  onTap: () {
                                    setState(() {
                                      selectedPaymentMethod = 'upi';
                                    });
                                  },
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: selectedPaymentMethod == 'upi'
                                          ? null
                                          : const Color(0xFF000000),
                                      gradient: selectedPaymentMethod == 'upi'
                                          ? LinearGradient(
                                              colors: [
                                                const Color(0xFF36215A),
                                                const Color(0xFFEC8136),
                                              ],
                                            )
                                          : null,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    padding: const EdgeInsets.all(12),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Image.asset(
                                              'lib/assets/upi.png',
                                              height: 24,
                                              width: 36,
                                              errorBuilder:
                                                  (context, error, stackTrace) {
                                                return Icon(Icons.payment,
                                                    color: Colors.white,
                                                    size: 24);
                                              },
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              'UPI app',
                                              style: TextStyle(
                                                color: selectedPaymentMethod ==
                                                        'upi'
                                                    ? Colors.white
                                                    : Colors.white,
                                                fontSize: 16,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          'Pay through your UPI app',
                                          style: TextStyle(
                                            color:
                                                selectedPaymentMethod == 'upi'
                                                    ? Colors.white
                                                    : Colors.white,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 24),

                          // Card payment fields (shown only if card is selected)
                          if (selectedPaymentMethod == 'card') ...[
                            _buildCardField('Card Number',
                                controller: cardNumberController,
                                suffix: Padding(
                                  padding: const EdgeInsets.only(right: 8.0),
                                  child: Image.asset('lib/assets/card.png',
                                      height: 24, width: 36, errorBuilder:
                                          (context, error, stackTrace) {
                                    return Icon(Icons.credit_card,
                                        color: Colors.grey, size: 24);
                                  }),
                                )),

                            const SizedBox(height: 16),

                            _buildCardField('Name on card',
                                controller: nameController),

                            const SizedBox(height: 16),

                            // Expiry Date and CVV in a row
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Expiry Date',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 16,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      TextField(
                                        controller: expiryDateController,
                                        decoration: InputDecoration(
                                          border: OutlineInputBorder(
                                            borderRadius:
                                                BorderRadius.circular(4),
                                            borderSide: BorderSide(
                                                color: Colors.grey.shade300),
                                          ),
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                                  horizontal: 12, vertical: 16),
                                          hintText: 'MM/YY',
                                          hintStyle: TextStyle(
                                              color: Colors.grey.shade400),
                                        ),
                                        style: const TextStyle(
                                            color: Color(0xFFEC8136)),
                                        cursorColor: const Color(0xFFEC8136),
                                        keyboardType: TextInputType.datetime,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'CVV',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 16,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      TextField(
                                        controller: cvvController,
                                        decoration: InputDecoration(
                                          border: OutlineInputBorder(
                                            borderRadius:
                                                BorderRadius.circular(4),
                                            borderSide: BorderSide(
                                                color: Colors.grey.shade300),
                                          ),
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                                  horizontal: 12, vertical: 16),
                                          hintText: '123',
                                          hintStyle: TextStyle(
                                              color: Colors.grey.shade400),
                                        ),
                                        style: const TextStyle(
                                            color: Color(0xFFEC8136)),
                                        cursorColor: const Color(0xFFEC8136),
                                        keyboardType: TextInputType.number,
                                        obscureText: true,
                                        maxLength: 3,
                                        buildCounter: (context,
                                                {required currentLength,
                                                required isFocused,
                                                maxLength}) =>
                                            null,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],

                          // UPI fields (shown only if UPI is selected)
                          if (selectedPaymentMethod == 'upi') ...[
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'UPI ID',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: upiIdController,
                                  decoration: InputDecoration(
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(20),
                                      borderSide: BorderSide(
                                          color: Colors.grey.shade300),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 16),
                                    hintText: 'user@upihandle',
                                    hintStyle:
                                        TextStyle(color: Colors.grey.shade400),
                                  ),
                                  style: const TextStyle(color: Color(0xFFEC8136)),
                                  cursorColor: const Color(0xFFEC8136),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'A UPI ID consists of your user ID and bank handle in the following format: user@upihandle',
                                  style: TextStyle(
                                    color: Colors.grey.shade300,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ],

                          const SizedBox(height: 32),

                          // Complete Purchase button
                          Container(
                            width: double.infinity,
                            height: 50,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  const Color(0xFF36215A),
                                  const Color(0xFFEC8136),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(25),
                            ),
                            child: ElevatedButton(
                              onPressed: _completePurchase,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                shadowColor: Colors.transparent,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(25),
                                ),
                              ),
                              child: const Text(
                                'Complete Purchase',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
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

  void _completePurchase() async {
    setState(() {
      isLoading = true;
    });

    String uid = FirebaseAuth.instance.currentUser?.uid ?? "";

    try {
      // Determine the number of exclusive coins based on the selected package
      int exclusiveCoinsToAdd = widget.selectedPackageIndex == 0
          ? 1000 // 1000 streams = 1000 coins
          : widget.selectedPackageIndex == 1
              ? 100 // 100 streams = 100 coins
              : 10; // 10 streams = 10 coins

    // Update the user's exclusive coins using CosmosRestService
    final cosmosService = CosmosRestService();
    await cosmosService.updateOne('users', uid, {
      r'$inc': {'exclusive_coins': exclusiveCoinsToAdd},
    }, extraHeaders: {
      'x-ms-documentdb-partitionkey': '["$uid"]'
    });

      // Step 1: Send WEBS tokens to user (this will automatically opt-in if needed and fund their account)
      print('🪙 Sending WEBS tokens to user...');
      bool tokenTransferSuccess =
          await WebsTokenService.sendWebsTokens(uid, exclusiveCoinsToAdd);

      if (!tokenTransferSuccess) {
        print('❌ Failed to transfer WEBS tokens');
        _showErrorDialog('Failed to transfer tokens. Please try again.');
        return;
      }

      print('✅ WEBS tokens transferred successfully');

      // Step 2: Update exclusive_coins in database (separate from the coins field that WebsTokenService updates)
      
      await cosmosService.updateOne('users', uid, {
        'exclusive_coins': exclusiveCoinsToAdd,
      }, extraHeaders: {
        'x-ms-documentdb-partitionkey': '["$uid"]'
      });

      print('✅ Database updated with exclusive coins');

      // Step 3: Navigate to payment confirmation screen
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => PaymentConfirmation(
            coins: exclusiveCoinsToAdd,
            amount: double.parse(widget.price.replaceAll('Rs. ', '')),
          ),
        ),
      );
    } catch (e) {
      print('❌ Purchase error: $e');
      _showErrorDialog('Purchase failed. Please try again.');
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Color(0xFF1a1a1a),
          title: Text(
            'Purchase Failed',
            style: TextStyle(color: Colors.white),
          ),
          content: Text(
            message,
            style: TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: Text(
                'OK',
                style: TextStyle(color: Color(0xFFEC8136)),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildCardField(String label,
      {required TextEditingController controller, Widget? suffix}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          decoration: InputDecoration(
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(4),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
            suffixIcon: suffix,
          ),
          style: const TextStyle(color: Color(0xFFEC8136)),
          cursorColor: const Color(0xFFEC8136),
        ),
      ],
    );
  }
}
