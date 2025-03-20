import 'package:flutter/material.dart';
import 'package:websonix/pages/live_events/preview_ticket_screen.dart';

class TicketSelectionScreen extends StatefulWidget {
  const TicketSelectionScreen({
    super.key,
  });

  @override
  State<TicketSelectionScreen> createState() => _TicketSelectionScreenState();
}

class _TicketSelectionScreenState extends State<TicketSelectionScreen> {
  int? selectedTicketIndex;

  final List<Map<String, dynamic>> ticketClasses = [
    {
      'name': 'VP Class',
      'seats': 12,
      'price': 674.5,
      'iconPath':
          'lib/assets/vp_ticket.png', // Replace with your actual icon path
      'color': const Color(0xFFFFD699), // Light orange
    },
    {
      'name': 'General Seat',
      'seats': 80,
      'price': 200.5,
      'iconPath':
          'lib/assets/general_ticket.png', // Replace with your actual icon path
      'color': const Color(0xFFF5F5F5), // Light grey
    },
    {
      'name': 'First Festival class',
      'seats': 30,
      'price': 474.5,
      'iconPath':
          'lib/assets/festival_ticket.png', // Replace with your actual icon path
      'color': const Color(0xFFD1FFD1), // Light green
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF1A3A4A),
              Color(0xFF0F2A3A)
            ], // Dark blue gradient
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Event title and date
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    Text(
                      "Sheppard Tour Concert",
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "WED, NOV 12 at 6 pm",
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),

              // Stadium image
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.asset(
                    "lib/assets/stadium.png",
                    width: double.infinity,
                    height: 200,
                    fit: BoxFit.cover,
                  ),
                ),
              ),

              // Choose class text
              const Padding(
                padding: EdgeInsets.all(16.0),
                child: Text(
                  'Choose Class',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              // Ticket class options
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: ListView.builder(
                    itemCount: ticketClasses.length,
                    itemBuilder: (context, index) {
                      final isSelected = selectedTicketIndex == index;
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            selectedTicketIndex = index;
                          });
                        },
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: ticketClasses[index]['color'],
                            borderRadius: BorderRadius.circular(16),
                            border: isSelected
                                ? Border.all(color: Colors.red, width: 2)
                                : null,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(12.0),
                            child: Row(
                              children: [
                                // Ticket icon
                                Image.asset(
                                  ticketClasses[index]['iconPath'],
                                  width: 48,
                                  height: 48,
                                ),
                                const SizedBox(width: 12),
                                // Ticket details
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        ticketClasses[index]['name'],
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.black,
                                        ),
                                      ),
                                      Text(
                                        '${ticketClasses[index]['seats']} seats available',
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: Colors.grey[600],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                // Price
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    const Text(
                                      'Price',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey,
                                      ),
                                    ),
                                    Text(
                                      '\$${ticketClasses[index]['price']}',
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.black,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),

              // Preview Ticket button
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: selectedTicketIndex != null
                        ? () {
                            Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => PreviewTicketScreen(
                                    seats: ticketClasses[selectedTicketIndex!]
                                            ['seats']
                                        .toString(),
                                    price: ticketClasses[selectedTicketIndex!]
                                            ['price']
                                        .toString(),
                                    image: ticketClasses[selectedTicketIndex!]
                                        ['iconPath'],
                                    color: ticketClasses[selectedTicketIndex!]
                                        ['color'],
                                  ),
                                ));
                          }
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      disabledBackgroundColor: Colors.grey,
                    ),
                    child: const Text(
                      'Preview Ticket',
                      style: TextStyle(fontSize: 16),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
