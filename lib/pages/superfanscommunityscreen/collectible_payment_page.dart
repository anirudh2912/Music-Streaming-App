import 'package:flutter/material.dart';
import 'collectible_payment_success_page.dart';

class CollectiblePaymentPage extends StatefulWidget {
  final String imageUrl;
  final String title;
  final String artistName;
  final double itemPrice;
  final double tax;
  final double shipping;
  final double total;
  final String? id;

  const CollectiblePaymentPage({
    Key? key,
    this.imageUrl = '',
    this.title = 'Limited Edition Print',
    this.artistName = 'Artist Name',
    this.itemPrice = 456,
    this.tax = 23.6,
    this.shipping = 12.6,
    this.total = 254,
    this.id,
  }) : super(key: key);

  @override
  State<CollectiblePaymentPage> createState() => _CollectiblePaymentPageState();
}

class _CollectiblePaymentPageState extends State<CollectiblePaymentPage> {
  int _paymentMethod = 0; // 0: Card, 1: Paypal

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: SingleChildScrollView(
          child: Container(
            width: 400,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // Image omitted as requested
                    // const SizedBox(width: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title,
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: Colors.black),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'By ${widget.artistName}',
                          style: TextStyle(color: Colors.black54, fontSize: 15),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 32),
                Text('Price Details', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: Colors.black)),
                const SizedBox(height: 16),
                _priceRow('Item Price', '\$${widget.itemPrice.toStringAsFixed(0)}'),
                _priceRow('Tax', '\$${widget.tax.toStringAsFixed(1)}'),
                _priceRow('Shipping', '\$${widget.shipping.toStringAsFixed(1)}'),
                const Divider(height: 32),
                _priceRow('Total', '\$${widget.total.toStringAsFixed(0)}', isBold: true),
                const SizedBox(height: 32),
                Text('Payment Method', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: Colors.black)),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Radio<int>(
                      value: 0,
                      groupValue: _paymentMethod,
                      onChanged: (val) => setState(() => _paymentMethod = val!),
                      activeColor: Colors.black,
                    ),
                    const Text('Credit/Debit Card', style: TextStyle(fontSize: 16, color: Colors.black)),
                  ],
                ),
                Row(
                  children: [
                    Radio<int>(
                      value: 1,
                      groupValue: _paymentMethod,
                      onChanged: (val) => setState(() => _paymentMethod = val!),
                      activeColor: Colors.black,
                    ),
                    const Text('Paypal', style: TextStyle(fontSize: 16, color: Colors.black)),
                  ],
                ),
                const SizedBox(height: 24),
                if (_paymentMethod == 0) ...[
                  _inputField('Card Number', hint: '1234 4567 5678'),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: _inputField('Expiry Date', hint: 'mm/yy')),
                      const SizedBox(width: 12),
                      Expanded(child: _inputField('CVV', hint: '123')),
                    ],
                  ),
                  const SizedBox(height: 24),
                ],
                Center(
                  child: SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () async {
                        final result = await Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) => CollectiblePaymentSuccessPage(
                              coins: 1000,
                              totalPaid: widget.total,
                              collectibleId: widget.id,
                            ),
                          ),
                        );
                        if (result == true) {
                          Navigator.of(context).pop(true);
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.pink,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        elevation: 0,
                      ),
                      child: const Text('Pay', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _priceRow(String label, String value, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontWeight: isBold ? FontWeight.bold : FontWeight.normal, color: Colors.black)),
          Text(value, style: TextStyle(fontWeight: isBold ? FontWeight.bold : FontWeight.normal, color: Colors.black)),
        ],
      ),
    );
  }

  Widget _inputField(String label, {String hint = ''}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 13, color: Colors.black54)),
        const SizedBox(height: 4),
        TextField(
          decoration: InputDecoration(
            hintText: hint,
            filled: true,
            fillColor: Colors.grey[100],
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          ),
          keyboardType: label == 'Card Number' ? TextInputType.number : TextInputType.text,
          obscureText: label == 'CVV',
        ),
      ],
    );
  }
} 