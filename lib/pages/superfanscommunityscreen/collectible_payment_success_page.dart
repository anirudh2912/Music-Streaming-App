import 'package:flutter/material.dart';

class CollectiblePaymentSuccessPage extends StatelessWidget {
  final int coins;
  final double totalPaid;
  final String? collectibleId;
  const CollectiblePaymentSuccessPage({
    Key? key,
    this.coins = 1000,
    this.totalPaid = 35,
    this.collectibleId,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.green[100],
                    ),
                    child: Center(
                      child: Icon(Icons.check, color: Colors.green, size: 64),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text('Payment Confirmed', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Congratulations', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                        const SizedBox(width: 8),
                        Icon(Icons.monetization_on, color: Colors.amber, size: 24),
                        const SizedBox(width: 4),
                        Text(coins.toString(), style: TextStyle(fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text('Now you have Excess', style: TextStyle(color: Colors.black54, fontSize: 13)),
                  const SizedBox(height: 2),
                  Text('Excess to Exclusive Drops', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 24),
                  Text('Total Paid:  Rs. ${totalPaid.toStringAsFixed(0)}', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: 180,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.of(context).pop(true);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.pink,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        elevation: 0,
                      ),
                      child: const Text('Done', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton(
                icon: Icon(Icons.close, size: 28),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }
} 