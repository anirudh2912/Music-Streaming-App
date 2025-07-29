import 'package:flutter/material.dart';
import 'package:websonix/pages/live_events/order_confirmation_screen.dart';

class PaymentScreen extends StatefulWidget {
  final String concertName;
  final String venue;
  final String date;
  final String time;
  final String section;

  const PaymentScreen({
    super.key,
    required this.concertName,
    required this.venue,
    required this.date,
    required this.time,
    required this.section,
  });

  @override
  _PaymentScreenState createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  String? selectedPaymentMethod;
  String? selectedCardType;

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(title: const Text('Payment')),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(screenWidth * 0.04), // 4% of screen width
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Order Summary',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.black),
            ),
            SizedBox(height: screenHeight * 0.02), // 2% of screen height
            // Concert image and details
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.asset(
                    'lib/assets/concert_image.png',
                    width: screenWidth * 0.2, // 20% of screen width
                    height: screenWidth * 0.2,
                    fit: BoxFit.cover,
                  ),
                ),
                SizedBox(width: screenWidth * 0.04), // 4% of screen width
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.concertName,
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black),
                    ),
                    Text(widget.venue,
                        style: TextStyle(color: Colors.grey[600])),
                  ],
                )
              ],
            ),
            SizedBox(height: screenHeight * 0.02), // 2% of screen height
            Container(
              padding: EdgeInsets.all(screenWidth * 0.03), // 3% of screen width
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _infoRow('Venue', widget.venue),
                      _infoRow('Date', widget.date),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _infoRow('Time', widget.time),
                      _infoRow('Section', widget.section),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(height: screenHeight * 0.03), // 3% of screen height
            const Text('Payment method',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black)),
            SizedBox(height: screenHeight * 0.02), // 2% of screen height
            Row(
              children: [
                _paymentMethodCard(
                    'Card', Icons.credit_card, selectedPaymentMethod == 'Card'),
                SizedBox(width: screenWidth * 0.03), // 3% of screen width
                _paymentMethodCard('UPI', Icons.account_balance,
                    selectedPaymentMethod == 'UPI'),
              ],
            ),
            if (selectedPaymentMethod == 'Card') ...[
              SizedBox(height: screenHeight * 0.02), // 2% of screen height
              const Text('Debit/Credit Card',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              _cardOption('Visa', 'lib/assets/visa_logo_white bg 1.png'),
              _cardOption('Mastercard', 'lib/assets/mastercard_logo_white bg 1.png'),
            ],
            SizedBox(height: screenHeight * 0.03), // 3% of screen height
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.push(context, MaterialPageRoute(builder: (context) => OrderConfirmationScreen(),));
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(vertical: screenHeight * 0.02), // 2% of screen height
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30)),
                ),
                child: const Text('Pay now', style: TextStyle(fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text('$label: ', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w500, color: Colors.black)),
        ],
      ),
    );
  }

  Widget _paymentMethodCard(String method, IconData icon, bool isSelected) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => selectedPaymentMethod = method),
        child: Container(
          padding: EdgeInsets.all(screenWidth * 0.03), // 3% of screen width
          decoration: BoxDecoration(
            color: isSelected ? Colors.red[50] : Colors.white,
            border: Border.all(
                color: isSelected ? Colors.red : Colors.grey.shade300),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: isSelected ? Colors.red : Colors.grey[700]),
              SizedBox(width: screenWidth * 0.02), // 2% of screen width
              Text(method, style: TextStyle(fontWeight: FontWeight.w500, color: Colors.black)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cardOption(String cardName, String logoPath) {
    return ListTile(
      title: Text(cardName),
      leading: Radio<String>(
        value: cardName,
        groupValue: selectedCardType,
        onChanged: (value) => setState(() => selectedCardType = value),
      ),
      trailing: Image.asset(logoPath, width: 40),
    );
  }
}