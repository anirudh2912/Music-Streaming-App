import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:websonix/services/cosmos_rest_service.dart';
import 'package:websonix/pages/exclusive_drops/payment_confirmation.dart';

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
  bool isLoading = false; // Add this variable

  @override
  Widget build(BuildContext context) {
    return isLoading
        ? Center(child: CircularProgressIndicator()) // Show loading indicator
        : Scaffold(
            backgroundColor: Colors.white,
            appBar: AppBar(
              backgroundColor: Colors.white,
              elevation: 0,
              centerTitle: true,
              iconTheme: const IconThemeData(color: Colors.black),
              title: const Text(
                "Checkout",
                style: TextStyle(
                  color: Colors.black,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            body: SingleChildScrollView(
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
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  widget.coinAmount,
                                  style: const TextStyle(
                                    color: Colors.black,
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
                                color: Colors.black,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 4),
                        Row(
                          children: [
                            // Image
                            Stack(
                              alignment: Alignment.bottomLeft,
                              children: [
                                Container(
                                  width: 70,
                                  height: 70,
                                  color: const Color(
                                      0xFF1A0933), // Dark purple background
                                  child: Image.asset(
                                    'lib/assets/logo.png',
                                    fit: BoxFit.contain,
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
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  '#Exclusive Content',
                                  style: TextStyle(
                                    color: Colors.black,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${widget.streamCount} streams',
                                  style: const TextStyle(
                                    color: Colors.black,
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
                      color: Colors.black,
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
                              border: Border.all(
                                color: selectedPaymentMethod == 'card'
                                    ? Colors.red.shade300
                                    : Colors.grey.shade300,
                              ),
                              borderRadius: BorderRadius.circular(8),
                              color: selectedPaymentMethod == 'card'
                                  ? Colors.red.shade50
                                  : Colors.white,
                            ),
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Image.asset(
                                      'lib/assets/visa_logo.png',
                                      height: 24,
                                      width: 36,
                                    ),
                                    const SizedBox(width: 8),
                                    const Text(
                                      'Card',
                                      style: TextStyle(
                                        color: Colors.black,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'Pay using your credit or debit card',
                                  style: TextStyle(
                                    color: Colors.black,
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
                              border: Border.all(
                                color: selectedPaymentMethod == 'upi'
                                    ? Colors.red.shade300
                                    : Colors.grey.shade300,
                              ),
                              borderRadius: BorderRadius.circular(8),
                              color: selectedPaymentMethod == 'upi'
                                  ? Colors.red.shade50
                                  : Colors.white,
                            ),
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Image.asset(
                                      'lib/assets/upi.png',
                                      height: 24,
                                      width: 36,
                                    ),
                                    const SizedBox(width: 8),
                                    const Text(
                                      'UPI app',
                                      style: TextStyle(
                                        color: Colors.black,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'Pay through your UPI app',
                                  style: TextStyle(
                                    color: Colors.black,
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
                              height: 24, width: 36),
                        )),

                    const SizedBox(height: 16),

                    _buildCardField('Name on card', controller: nameController),

                    const SizedBox(height: 16),

                    // Expiry Date and CVV in a row
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Expiry Date',
                                style: TextStyle(
                                  color: Colors.black,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 8),
                              TextField(
                                controller: expiryDateController,
                                decoration: InputDecoration(
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(4),
                                    borderSide:
                                        BorderSide(color: Colors.grey.shade300),
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 16),
                                  hintText: 'MM/YY',
                                  hintStyle:
                                      TextStyle(color: Colors.grey.shade400),
                                ),
                                style: const TextStyle(color: Colors.black),
                                keyboardType: TextInputType.datetime,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'CVV',
                                style: TextStyle(
                                  color: Colors.black,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 8),
                              TextField(
                                controller: cvvController,
                                decoration: InputDecoration(
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(4),
                                    borderSide:
                                        BorderSide(color: Colors.grey.shade300),
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 16),
                                  hintText: '123',
                                  hintStyle:
                                      TextStyle(color: Colors.grey.shade400),
                                ),
                                style: const TextStyle(color: Colors.black),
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
                            color: Colors.black,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: upiIdController,
                          decoration: InputDecoration(
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(20),
                              borderSide:
                                  BorderSide(color: Colors.grey.shade300),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 16),
                            hintText: 'user@upihandle',
                            hintStyle: TextStyle(color: Colors.grey.shade400),
                          ),
                          style: const TextStyle(color: Colors.black),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'A UPI ID consists of your user ID and bank handle in the following format: user@upihandle',
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],

                  const SizedBox(height: 32),

                  // Complete Purchase button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _completePurchase,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFF3EBF), // Pink color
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
          );
  }

  void _completePurchase() async {
    setState(() {
      isLoading = true; // Set loading to true
    });

    String uid = FirebaseAuth.instance.currentUser?.uid ?? "";

    // Determine the number of exclusive coins based on the selected package
    int exclusiveCoinsToAdd = widget.selectedPackageIndex == 0
        ? 1000 // 1000 streams = 1000 coins
        : widget.selectedPackageIndex == 1
            ? 100 // 100 streams = 100 coins
            : 10; // 10 streams = 10 coins

    // Update the user's exclusive coins using CosmosRestService
    final cosmosService = CosmosRestService();
    await cosmosService.updateOne('users', uid, {
      'exclusive_coins': exclusiveCoinsToAdd,
    }, extraHeaders: {
      'x-ms-documentdb-partitionkey': '["$uid"]'
    });

    // Navigate to the payment confirmation screen
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PaymentConfirmation(
          coins: exclusiveCoinsToAdd, // Pass the calculated coins
          amount: double.parse(
              widget.price.replaceAll('Rs. ', '')), // Convert price to double
        ),
      ),
    );

    setState(() {
      isLoading = false; // Set loading to false after processing
    });
  }

  Widget _buildCardField(String label,
      {required TextEditingController controller, Widget? suffix}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Colors.black,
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
          style: const TextStyle(color: Colors.black),
        ),
      ],
    );
  }
}
