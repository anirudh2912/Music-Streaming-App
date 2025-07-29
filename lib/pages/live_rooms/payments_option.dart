import 'package:flutter/material.dart';

class PaymentComponent extends StatelessWidget {
  const PaymentComponent({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(color: Colors.white),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Your Coins Are Not Sufficient To Buy Sticker!",
            style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 20),
          const Text(
            "Buy Coins",
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.black),
          ),
          const SizedBox(height: 16),
          _buildCoinOfferCard(),
          const SizedBox(height: 10),
          const Text(
            "\$4 Saved",
            style: TextStyle(
              color: Colors.pink,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 10),
          _buildUPIOption(),
          const SizedBox(height: 10),
          const Text("UPI ID", style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          TextFormField(
            decoration: InputDecoration(
              hintText: "user@upihandle",
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            "A UPI ID consists of your user ID and bank handle in the following format: user@upihandle",
            style: TextStyle(color: Colors.grey, fontSize: 12),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: () {
                
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.pink,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
              child: const Text(
                "Complete Purchase",
                style: TextStyle(fontSize: 16, color: Colors.white),
              ),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildCoinOfferCard() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.black),
        borderRadius: BorderRadius.circular(12),
        
      ),
      child: Row(
        children: [
          // const Icon(Icons.monetization_on, color: Colors.amber, size: 32),
          Image.asset("lib/assets/coin_logo_white bg 1.png", height: 32,),
          const SizedBox(width: 8),
          const Text("15", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black)),
          const Spacer(),
          const Text("\$4", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black)),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: const [
              Text(
                "\$8",
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.black,
                  decoration: TextDecoration.lineThrough,
                ),
              ),
              SizedBox(height: 4),
              Chip(
                label: Text("50%off", style: TextStyle(color: Colors.white)),
                backgroundColor: Colors.red,
                visualDensity: VisualDensity.compact,
              ),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildUPIOption() {
    return Container(
      // width: 100,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.redAccent),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Image.asset(
            "lib/assets/upi.png",
            height: 32,
          ),
          const SizedBox(width: 12),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("UPI app", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black)),
              Text("Pay securely using UPI app", style: TextStyle(color: Colors.grey)),
            ],
          ),
        ],
      ),
    );
  }
}

