import 'dart:async';

import 'package:flutter/material.dart';

class ExclusiveDrops extends StatelessWidget {
  const ExclusiveDrops({super.key});

  @override
  Widget build(BuildContext context) {
    // Get screen dimensions
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    
    // Determine grid columns based on screen width
    int gridColumns = screenWidth < 600 ? 3 : (screenWidth < 900 ? 4 : 6);
    
    // Adjust padding based on screen size
    double horizontalPadding = screenWidth * 0.04; // 4% of screen width
    double verticalPadding = screenHeight * 0.02; // 2% of screen height
    
    return Stack(
      children: [
        // Original ExclusiveDrops content
        Container(
          color: const Color(0xFF14082B),
          child: SingleChildScrollView(
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: horizontalPadding, 
                vertical: verticalPadding
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Featured Drops Section
                  Container(
                    decoration: BoxDecoration(
                      color: const Color.fromARGB(255, 58, 29, 104),
                      borderRadius: BorderRadius.circular(screenWidth * 0.04), // Responsive border radius
                    ),
                    padding: EdgeInsets.all(screenWidth * 0.03), // Responsive padding
                    child: Column(
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Featured Drops',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: screenWidth * 0.055, // Responsive font size
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        SizedBox(height: screenHeight * 0.015), // Responsive spacing
                        Row(
                          children: [
                            Expanded(
                              child: _buildFeaturedCard(
                                'lib/assets/chaleya.png',
                                context,
                              ),
                            ),
                            SizedBox(width: screenWidth * 0.025), // Responsive spacing
                            Expanded(
                              child: _buildFeaturedCard(
                                'lib/assets/chaleya.png',
                                context,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  SizedBox(height: screenHeight * 0.025), // Responsive spacing

                  // Trending Exclusive Drop Section
                  Text(
                    'Trending Exclusive Drop',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: screenWidth * 0.055, // Responsive font size
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: screenHeight * 0.015), // Responsive spacing

                  // Grid for trending drops
                  GridView.count(
                    crossAxisCount: gridColumns, // Responsive grid columns
                    crossAxisSpacing: screenWidth * 0.025, // Responsive spacing
                    mainAxisSpacing: screenHeight * 0.015, // Responsive spacing
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    childAspectRatio: screenWidth < 600 ? 0.8 : 1.0, // Adjust aspect ratio based on screen size
                    children: List.generate(
                      12,
                      (index) => TrendingCard(
                        imagePath: 'lib/assets/chaleya.png',
                      ),
                    ),
                  ),

                  // Bottom spacing
                  SizedBox(height: screenHeight * 0.025), // Responsive spacing
                ],
              ),
            ),
          ),
        ),

        // Uncomment and modify this section if you need the lock overlay
        /*
        // Translucent lock overlay
        Container(
          color: Colors.black.withOpacity(0.7), // Translucent background
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Lock icon
                Container(
                  padding: EdgeInsets.all(screenWidth * 0.05),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.purple.withOpacity(0.5),
                  ),
                  child: Icon(
                    Icons.lock_rounded,
                    size: screenWidth * 0.15, // Responsive icon size
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: screenHeight * 0.03),

                // Unlock button
                Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF8A2BE2), Color(0xFF4B0082)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(screenWidth * 0.08),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.purple.withOpacity(0.5),
                        spreadRadius: 1,
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ElevatedButton(
                    onPressed: () {
                      // Navigation logic
                      // Navigator.push(...);
                    },
                    style: ElevatedButton.styleFrom(
                      padding: EdgeInsets.symmetric(
                        horizontal: screenWidth * 0.1, 
                        vertical: screenHeight * 0.02
                      ),
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(screenWidth * 0.08),
                      ),
                    ),
                    child: Text(
                      'Unlock Exclusive Content',
                      style: TextStyle(
                        fontSize: screenWidth * 0.045,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),

                SizedBox(height: screenHeight * 0.025),
                // Additional text explanation
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.1),
                  child: Text(
                    'Get premium access to view exclusive drops and limited editions',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: screenWidth * 0.04,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        */
      ],
    );
  }

  Widget _buildFeaturedCard(String imagePath, BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    
    return ClipRRect(
      borderRadius: BorderRadius.circular(screenWidth * 0.03), // Responsive border radius
      child: AspectRatio(
        aspectRatio: 1.2,
        child: Image.asset(
          imagePath,
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}

class TrendingCard extends StatefulWidget {
  final String imagePath;
  const TrendingCard({Key? key, required this.imagePath}) : super(key: key);

  @override
  State<TrendingCard> createState() => _TrendingCardState();
}

class _TrendingCardState extends State<TrendingCard> {
  bool _showCountdown = false;
  int _countdown = 10;
  Timer? _timer;

  void _startPreview() {
    setState(() {
      _showCountdown = true;
      _countdown = 10;
    });

    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        if (_countdown > 0) {
          _countdown--;
        } else {
          _showCountdown = false;
          timer.cancel();
        }
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Get screen dimensions for responsive sizing
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    
    // Calculate responsive measurements
    final cardBorderRadius = screenWidth * 0.03; // 3% of screen width
    final imagePadding = screenWidth * 0.01; // 1% of screen width
    final buttonFontSize = screenWidth < 600 ? screenWidth * 0.025 : screenWidth * 0.02; // Adjust font size based on screen
    final buttonIconSize = screenWidth * 0.04; // 4% of screen width
    
    // Determine image height based on device size
    final imageHeight = screenWidth < 600 ? 
                         screenWidth * 0.2 : 
                         (screenWidth < 900 ? screenWidth * 0.15 : screenWidth * 0.1);
    
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color.fromARGB(255, 58, 29, 104),
        borderRadius: BorderRadius.circular(cardBorderRadius),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.vertical(top: Radius.circular(cardBorderRadius)),
            child: Image.asset(
              widget.imagePath,
              fit: BoxFit.cover,
              height: imageHeight,
              width: double.infinity,
            ),
          ),
          Padding(
            padding: EdgeInsets.all(imagePadding),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: _showCountdown
                  ? Padding(
                      padding: EdgeInsets.all(screenWidth * 0.02),
                      child: Text(
                        '$_countdown s',
                        key: const ValueKey('countdown'),
                        style: TextStyle(
                          fontSize: screenWidth * 0.04, // Responsive font size
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    )
                  : Row(
                      key: const ValueKey('buttons'),
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        Expanded(
                          flex: 2, // 2 parts of available space
                          child: ElevatedButton(
                            onPressed: _startPreview,
                            style: ElevatedButton.styleFrom(
                              padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.02),
                              minimumSize: Size(0, screenHeight * 0.035),
                            ),
                            child: Text(
                              'Preview', 
                              style: TextStyle(fontSize: buttonFontSize)
                            ),
                          ),
                        ),
                        SizedBox(width: screenWidth * 0.01),
                        Expanded(
                          flex: 1, // 1 part of available space
                          child: ElevatedButton(
                            onPressed: () {},
                            style: ElevatedButton.styleFrom(
                              padding: EdgeInsets.symmetric(horizontal: 0),
                              minimumSize: Size(0, screenHeight * 0.035),
                            ),
                            child: Icon(Icons.hourglass_empty, size: buttonIconSize),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}



// import 'dart:async';

// import 'package:flutter/material.dart';

// class ExclusiveDrops extends StatelessWidget {
//   const ExclusiveDrops({super.key});

//   @override
//   Widget build(BuildContext context) {
//     return Stack(
//       children: [
//         // Original ExclusiveDrops content
//         Container(
//           color: const Color(0xFF14082B),
//           child: SingleChildScrollView(
//             child: Padding(
//               padding:
//                   const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   // Featured Drops Section
//                   Container(
//                     decoration: BoxDecoration(
//                       color: const Color.fromARGB(255, 58, 29, 104),
//                       borderRadius: BorderRadius.circular(16),
//                     ),
//                     padding: const EdgeInsets.all(12),
//                     child: Column(
//                       children: [
//                         Align(
//                           alignment: Alignment.centerLeft,
//                           child: const Text(
//                             'Featured Drops',
//                             style: TextStyle(
//                               color: Colors.white,
//                               fontSize: 20,
//                               fontWeight: FontWeight.bold,
//                             ),
//                           ),
//                         ),
//                         const SizedBox(height: 12),
//                         Row(
//                           children: [
//                             Expanded(
//                               child:
//                                   _buildFeaturedCard('lib/assets/chaleya.png'),
//                             ),
//                             const SizedBox(width: 10),
//                             Expanded(
//                               child:
//                                   _buildFeaturedCard('lib/assets/chaleya.png'),
//                             ),
//                           ],
//                         ),
//                       ],
//                     ),
//                   ),

//                   const SizedBox(height: 20),

//                   // Trending Exclusive Drop Section
//                   const Text(
//                     'Trending Exclusive Drop',
//                     style: TextStyle(
//                       color: Colors.white,
//                       fontSize: 20,
//                       fontWeight: FontWeight.bold,
//                     ),
//                   ),
//                   const SizedBox(height: 12),

//                   // Grid for trending drops
//                   GridView.count(
//                     crossAxisCount: 3,
//                     crossAxisSpacing: 10,
//                     mainAxisSpacing: 10,
//                     shrinkWrap: true,
//                     physics: NeverScrollableScrollPhysics(),
//                     childAspectRatio: 0.8,
//                     children: List.generate(
//                       12,
//                       (index) =>
//                           TrendingCard(imagePath: 'lib/assets/chaleya.png'),
//                     ),
//                   ),

//                   // Bottom spacing
//                   const SizedBox(height: 20),
//                 ],
//               ),
//             ),
//           ),
//         ),

//         // Translucent lock overlay
//         // Container(
//         //   color: Colors.black.withOpacity(0.7), // Translucent background
//         //   child: Center(
//         //     child: Column(
//         //       mainAxisAlignment: MainAxisAlignment.center,
//         //       children: [
//         //         // Lock icon
//         //         Container(
//         //           padding: const EdgeInsets.all(20),
//         //           decoration: BoxDecoration(
//         //             shape: BoxShape.circle,
//         //             color: Colors.purple.withOpacity(0.5),
//         //           ),
//         //           child: const Icon(
//         //             Icons.lock_rounded,
//         //             size: 60,
//         //             color: Colors.white,
//         //           ),
//         //         ),
//         //         const SizedBox(height: 24),

//         //         // Unlock button
//         //         Container(
//         //           decoration: BoxDecoration(
//         //             gradient: const LinearGradient(
//         //               colors: [Color(0xFF8A2BE2), Color(0xFF4B0082)],
//         //               begin: Alignment.topLeft,
//         //               end: Alignment.bottomRight,
//         //             ),
//         //             borderRadius: BorderRadius.circular(30),
//         //             boxShadow: [
//         //               BoxShadow(
//         //                 color: Colors.purple.withOpacity(0.5),
//         //                 spreadRadius: 1,
//         //                 blurRadius: 8,
//         //                 offset: const Offset(0, 4),
//         //               ),
//         //             ],
//         //           ),
//         //           child: ElevatedButton(
//         //             onPressed: () {
//         //               // Navigation logic
//         //               Navigator.push(context, MaterialPageRoute(builder: (context) => YourExclusiveStreamsScreen(),)); // Replace with your navigation route
//         //             },
//         //             style: ElevatedButton.styleFrom(
//         //               padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 16),
//         //               backgroundColor: Colors.transparent,
//         //               shadowColor: Colors.transparent,
//         //               shape: RoundedRectangleBorder(
//         //                 borderRadius: BorderRadius.circular(30),
//         //               ),
//         //             ),
//         //             child: const Text(
//         //               'Unlock Exclusive Content',
//         //               style: TextStyle(
//         //                 fontSize: 18,
//         //                 fontWeight: FontWeight.bold,
//         //                 color: Colors.white,
//         //               ),
//         //             ),
//         //           ),
//         //         ),

//         //         const SizedBox(height: 20),
//         //         // Additional text explanation
//         //         Padding(
//         //           padding: const EdgeInsets.symmetric(horizontal: 40),
//         //           child: Text(
//         //             'Get premium access to view exclusive drops and limited editions',
//         //             textAlign: TextAlign.center,
//         //             style: TextStyle(
//         //               color: Colors.white.withOpacity(0.8),
//         //               fontSize: 16,
//         //             ),
//         //           ),
//         //         ),
//         //       ],
//         //     ),
//         //   ),
//         // ),
//       ],
//     );
//   }

//   Widget _buildFeaturedCard(String imagePath) {
//     return ClipRRect(
//       borderRadius: BorderRadius.circular(12),
//       child: AspectRatio(
//         aspectRatio: 1.2,
//         child: Image.asset(
//           imagePath,
//           fit: BoxFit.cover,
//         ),
//       ),
//     );
//   }

//   // Widget _buildTrendingCard(String imagePath) {
//   //   return ClipRRect(
//   //     borderRadius: BorderRadius.circular(12),
//   //     child: Image.asset(
//   //       imagePath,
//   //       fit: BoxFit.cover,
//   //     ),
//   //   );
//   // }

//   Widget _buildTrendingCard(String imagePath) {
//     return Container(
//       width: double.infinity,
//       decoration: BoxDecoration(
//         color: const Color.fromARGB(255, 58, 29, 104),
//         borderRadius: BorderRadius.circular(12),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black12,
//             blurRadius: 4,
//             offset: Offset(0, 2),
//           ),
//         ],
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.stretch,
//         children: [
//           ClipRRect(
//             borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
//             child: Image.asset(
//               imagePath,
//               fit: BoxFit.cover,
//               height: 80,
//               width: double.infinity,
//             ),
//           ),
//           Padding(
//             padding: const EdgeInsets.all(4.0),
//             child: Row(
//               mainAxisAlignment: MainAxisAlignment.spaceEvenly,
//               children: [
//                 Expanded(
//                   child: ElevatedButton(
//                     onPressed: () {},
//                     child: Text('Like', style: TextStyle(fontSize: 10)),
//                     style: ElevatedButton.styleFrom(
//                       padding: EdgeInsets.symmetric(horizontal: 0),
//                       minimumSize: Size(0, 30),
//                     ),
//                   ),
//                 ),
//                 SizedBox(width: 4),
//                 Expanded(
//                   child: ElevatedButton(
//                     onPressed: () {},
//                     child: Text('Share', style: TextStyle(fontSize: 10)),
//                     style: ElevatedButton.styleFrom(
//                       padding: EdgeInsets.symmetric(horizontal: 0),
//                       minimumSize: Size(0, 30),
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }

// // class TrendingCard extends StatefulWidget {
// //   final String imagePath;
// //   const TrendingCard({Key? key, required this.imagePath}) : super(key: key);

// //   @override
// //   State<TrendingCard> createState() => _TrendingCardState();
// // }

// // class _TrendingCardState extends State<TrendingCard> {
// //   bool _showSlider = false;
// //   double _progress = 0.0;
// //   Timer? _timer;

// //   void _startPreview() {
// //     setState(() {
// //       _showSlider = true;
// //       _progress = 0.0;
// //     });

// //     _timer?.cancel();
// //     _timer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
// //       setState(() {
// //         _progress += 0.1 / 3; // 0.1 every 100ms for 3 seconds
// //         if (_progress >= 1.0) {
// //           _progress = 1.0;
// //           _showSlider = false;
// //           timer.cancel();
// //         }
// //       });
// //     });
// //   }

// //   @override
// //   void dispose() {
// //     _timer?.cancel();
// //     super.dispose();
// //   }

// //   @override
// //   Widget build(BuildContext context) {
// //     return Container(
// //       width: double.infinity,
// //       decoration: BoxDecoration(
// //         color: const Color.fromARGB(255, 58, 29, 104),
// //         borderRadius: BorderRadius.circular(12),
// //         boxShadow: [
// //           BoxShadow(
// //             color: Colors.black12,
// //             blurRadius: 4,
// //             offset: Offset(0, 2),
// //           ),
// //         ],
// //       ),
// //       child: Column(
// //         crossAxisAlignment: CrossAxisAlignment.stretch,
// //         children: [
// //           ClipRRect(
// //             borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
// //             child: Image.asset(
// //               widget.imagePath,
// //               fit: BoxFit.cover,
// //               height: 80,
// //               width: double.infinity,
// //             ),
// //           ),
// //           Padding(
// //             padding: const EdgeInsets.all(4.0),
// //             child: AnimatedSwitcher(
// //               duration: const Duration(milliseconds: 200),
// //               child: _showSlider
// //                   ?

// //                       Padding(
// //                         padding: const EdgeInsets.all(8.0),
// //                         child: LinearProgressIndicator(
// //                             key: const ValueKey('slider'),
// //                             value: _progress,
// //                             backgroundColor: Colors.white24,
// //                             valueColor: AlwaysStoppedAnimation<Color>(Colors.pink),
// //                           ),
// //                       )
// //                   : Row(
// //                       key: const ValueKey('buttons'),
// //                       mainAxisAlignment: MainAxisAlignment.spaceEvenly,
// //                       children: [
// //                         Expanded(
// //                           child: ElevatedButton(
// //                             onPressed: _startPreview,
// //                             child: const Text('Preview', style: TextStyle(fontSize: 10)),
// //                             style: ElevatedButton.styleFrom(
// //                               padding: EdgeInsets.symmetric(horizontal: 0),
// //                               minimumSize: Size(0, 30),
// //                             ),
// //                           ),
// //                         ),
// //                         const SizedBox(width: 4),
// //                         Expanded(
// //                           child: ElevatedButton(
// //                             onPressed: () {},
// //                             child: const Icon(Icons.hourglass_empty, size: 16),
// //                             style: ElevatedButton.styleFrom(
// //                               padding: EdgeInsets.symmetric(horizontal: 0),
// //                               minimumSize: Size(0, 30),
// //                             ),
// //                           ),
// //                         ),
// //                       ],
// //                     ),
// //             ),
// //           ),
// //         ],
// //       ),
// //     );
// //   }
// // }

// class TrendingCard extends StatefulWidget {
//   final String imagePath;
//   const TrendingCard({Key? key, required this.imagePath}) : super(key: key);

//   @override
//   State<TrendingCard> createState() => _TrendingCardState();
// }

// class _TrendingCardState extends State<TrendingCard> {
//   bool _showCountdown = false;
//   int _countdown = 10;
//   Timer? _timer;

//   void _startPreview() {
//     setState(() {
//       _showCountdown = true;
//       _countdown = 10;
//     });

//     _timer?.cancel();
//     _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
//       setState(() {
//         if (_countdown > 0) {
//           _countdown--;
//         } else {
//           _showCountdown = false;
//           timer.cancel();
//         }
//       });
//     });
//   }

//   @override
//   void dispose() {
//     _timer?.cancel();
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       width: double.infinity,
//       decoration: BoxDecoration(
//         color: const Color.fromARGB(255, 58, 29, 104),
//         borderRadius: BorderRadius.circular(12),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black12,
//             blurRadius: 4,
//             offset: Offset(0, 2),
//           ),
//         ],
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.stretch,
//         children: [
//           ClipRRect(
//             borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
//             child: Image.asset(
//               widget.imagePath,
//               fit: BoxFit.cover,
//               height: 80,
//               width: double.infinity,
//             ),
//           ),
//           Padding(
//             padding: const EdgeInsets.all(4.0),
//             child: AnimatedSwitcher(
//               duration: const Duration(milliseconds: 200),
//               child: _showCountdown
//                   ? Padding(
//                       padding: const EdgeInsets.all(8.0),
//                       child: Text(
//                         '$_countdown s',
//                         key: const ValueKey('countdown'),
//                         style: const TextStyle(
//                           fontSize: 16,
//                           fontWeight: FontWeight.bold,
//                           color: Colors.white,
//                         ),
//                         textAlign: TextAlign.center,
//                       ),
//                     )
//                   // : Row(
//                   //     key: const ValueKey('buttons'),
//                   //     mainAxisAlignment: MainAxisAlignment.spaceEvenly,
//                   //     children: [
//                   //       Expanded(
//                   //         child: ElevatedButton(
//                   //           onPressed: _startPreview,
//                   //           child: const Text('  Preview  ',
//                   //               style: TextStyle(fontSize: 10)),
//                   //           style: ElevatedButton.styleFrom(
//                   //             padding: EdgeInsets.symmetric(horizontal: 0),
//                   //             minimumSize: Size(0, 30),
//                   //           ),
//                   //         ),
//                   //       ),
//                   //       const SizedBox(width: 4),
//                   //       Expanded(
//                   //         child: ElevatedButton(
//                   //           onPressed: () {},
//                   //           child: const Icon(Icons.hourglass_empty, size: 16),
//                   //           style: ElevatedButton.styleFrom(
//                   //             padding: EdgeInsets.symmetric(horizontal: 0),
//                   //             minimumSize: Size(0, 30),
//                   //           ),
//                   //         ),
//                   //       ),
//                   //     ],
//                   //   ),
//                   : Row(
//   key: const ValueKey('buttons'),
//   mainAxisAlignment: MainAxisAlignment.spaceEvenly,
//   children: [
//     Expanded(
//       flex: 2,  // 2 parts of available space
//       child: ElevatedButton(
//         onPressed: _startPreview,
//         child: const Text('Preview', style: TextStyle(fontSize: 12)),
//         style: ElevatedButton.styleFrom(
//           padding: EdgeInsets.symmetric(horizontal: 8),  // Increased horizontal padding
//           minimumSize: Size(0, 30),
//         ),
//       ),
//     ),
//     const SizedBox(width: 4),
//     Expanded(
//       flex: 1,  // 1 part of available space
//       child: ElevatedButton(
//         onPressed: () {},
//         child: const Icon(Icons.hourglass_empty, size: 18),
//         style: ElevatedButton.styleFrom(
//           padding: EdgeInsets.symmetric(horizontal: 0),
//           minimumSize: Size(0, 30),
//         ),
//       ),
//     ),
//   ],
// ),

//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
