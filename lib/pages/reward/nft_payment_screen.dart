import 'package:flutter/material.dart';
import 'package:websonix/pages/buy_superfan/superfan_order_confirmation_screen.dart';
import 'package:websonix/pages/live_events/order_confirmation_screen.dart';
import 'package:websonix/pages/reward/nft_order_confirmation_screen.dart';

class NftPaymentScreen extends StatefulWidget {
  final String image;
  final String nftName;
  final String collectionName;
  final String deliveryDate;
  final String deliveryTime;
  final double price;

  const NftPaymentScreen({
    super.key,
    this.image = 'assets/nft_yin_yang.png',
    this.nftName = 'NFT Collection',
    this.collectionName = 'Cookie Pass',
    this.deliveryDate = '24th Oct, 2025',
    this.deliveryTime = '12:23pm',
    this.price = 34,
  });

  @override
  _NftPaymentScreenState createState() => _NftPaymentScreenState();
}

class _NftPaymentScreenState extends State<NftPaymentScreen> {
  String? selectedPaymentMethod;
  String? selectedCardType;

  @override
  void initState() {
    super.initState();
    // Default to Card payment method
    selectedPaymentMethod = 'Card';
  }

  @override
  Widget build(BuildContext context) {
    // Use MediaQuery for responsive sizing
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Checkout', style: TextStyle(color: Colors.black)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: screenWidth * 0.04, 
          vertical: screenHeight * 0.02
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Order Summary',
              style: TextStyle(
                fontSize: 20, 
                fontWeight: FontWeight.bold, 
                color: Colors.black
              ),
            ),
            SizedBox(height: screenHeight * 0.02),
            
            // NFT image and details
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Padding(
                padding: EdgeInsets.all(screenWidth * 0.03),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.asset(
                        widget.image,
                        width: screenWidth * 0.2,
                        height: screenWidth * 0.2,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            width: screenWidth * 0.2,
                            height: screenWidth * 0.2,
                            color: Colors.grey.shade200,
                            child: const Center(
                              child: Icon(Icons.image_not_supported, color: Colors.black54),
                            ),
                          );
                        },
                      ),
                    ),
                    SizedBox(width: screenWidth * 0.03),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.nftName,
                            style: const TextStyle(
                              fontSize: 16, 
                              fontWeight: FontWeight.bold,
                              color: Colors.black
                            ),
                          ),
                          Text(
                            widget.collectionName,
                            style: TextStyle(color: Colors.grey[600]),
                          ),
                          SizedBox(height: screenHeight * 0.01),
                          Text(
                            '\$${widget.price.toStringAsFixed(0)}',
                            style: const TextStyle(
                              fontSize: 16, 
                              fontWeight: FontWeight.bold,
                              color: Colors.black
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            SizedBox(height: screenHeight * 0.025),
            
            // Delivery time
            const Text(
              'Delivery Time',
              style: TextStyle(
                fontSize: 16, 
                fontWeight: FontWeight.w500,
                color: Colors.black
              ),
            ),
            SizedBox(height: screenHeight * 0.01),
            Text(
              '${widget.deliveryDate}, ${widget.deliveryTime}',
              style: const TextStyle(fontSize: 16, color: Colors.black),
            ),
            
            SizedBox(height: screenHeight * 0.03),
            
            // Payment method
            const Text(
              'Payment method',
              style: TextStyle(
                fontSize: 16, 
                fontWeight: FontWeight.w500,
                color: Colors.black
              ),
            ),
            SizedBox(height: screenHeight * 0.015),
            
            // Payment options
            Row(
              children: [
                _paymentMethodCard(
                  'Card',
                  Icons.credit_card,
                  selectedPaymentMethod == 'Card',
                  'Pay securely using your credit or debit card',
                  screenWidth,
                  screenHeight,
                ),
                SizedBox(width: screenWidth * 0.03),
                _paymentMethodCard(
                  'Bank Transfer',
                  Icons.account_balance,
                  selectedPaymentMethod == 'Bank Transfer',
                  'Pay securely using your credit or debit card',
                  screenWidth,
                  screenHeight,
                ),
              ],
            ),
            
            // Card selection if Card is selected
            if (selectedPaymentMethod == 'Card') ...[
              SizedBox(height: screenHeight * 0.025),
              const Text(
                'Debit/Credit Card',
                style: TextStyle(
                  fontSize: 16, 
                  fontWeight: FontWeight.w500,
                  color: Colors.black
                ),
              ),
              SizedBox(height: screenHeight * 0.01),
              _cardOption('Visa', 'lib/assets/visa_logo.png'),
              _cardOption('Mastercard', 'lib/assets/mastercard_logo.png'),
            ],
            
            SizedBox(height: screenHeight * 0.04),
            
            // Place order button
            SizedBox(
              width: double.infinity,
              height: screenHeight * 0.06,
              child: ElevatedButton(
                onPressed: () {
                  // Handle payment submission
                  Navigator.push(context, MaterialPageRoute(builder: (context) =>  NFTOrderConfirmationScreen() ,));
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                  ),
                ),
                child: const Text(
                  'Place Order',
                  style: TextStyle(fontSize: 16, color: Colors.white),
                ),
              ),
            ),
            SizedBox(height: screenHeight * 0.02),
          ],
        ),
      ),
    );
  }

  Widget _paymentMethodCard(
      String method, 
      IconData icon, 
      bool isSelected, 
      String description,
      double screenWidth,
      double screenHeight) {
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => selectedPaymentMethod = method),
        child: Container(
          padding: EdgeInsets.all(screenWidth * 0.03),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(
              color: isSelected ? Colors.red : Colors.grey.shade300,
              width: isSelected ? 2 : 1,
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icon,
                    color: isSelected ? Colors.red : Colors.black54,
                    size: 20,
                  ),
                  SizedBox(width: screenWidth * 0.02),
                  Text(
                    method,
                    style: TextStyle(
                      fontWeight: FontWeight.w500,
                      color: isSelected ? Colors.red : Colors.black,
                    ),
                  ),
                ],
              ),
              SizedBox(height: screenHeight * 0.01),
              Text(
                description,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cardOption(String cardName, String logoPath) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 0),
      title: Text(cardName, style: const TextStyle(color: Colors.black)),
      leading: Radio<String>(
        value: cardName,
        groupValue: selectedCardType,
        activeColor: Colors.black,
        onChanged: (value) => setState(() => selectedCardType = value),
      ),
      trailing: Image.asset(
        logoPath,
        width: 40,
        errorBuilder: (context, error, stackTrace) {
          return Container(
            width: 40,
            height: 25,
            color: Colors.grey.shade200,
            child: Center(
              child: Text(
                cardName,
                style: const TextStyle(fontSize: 10, color: Colors.black),
              ),
            ),
          );
        },
      ),
    );
  }
}
