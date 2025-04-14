import 'package:flutter/material.dart';

class ShopsScreen extends StatefulWidget {
  const ShopsScreen({super.key});

  @override
  State<ShopsScreen> createState() => _ShopsScreenState();
}

class _ShopsScreenState extends State<ShopsScreen> {
  @override
  Widget build(BuildContext context) {
    // We need to constrain the GridView with a fixed height
    return SizedBox(
      height: MediaQuery.of(context).size.height - 230, // Adjust this value based on your UI
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: ProductGrid(products: dummyProducts),
      ),
    );
  }
}

// Reusable Product Grid Component
class ProductGrid extends StatelessWidget {
  final List<ProductModel> products;
  
  const ProductGrid({
    super.key,
    required this.products,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      // Prevent the GridView from trying to be infinitely tall
      shrinkWrap: true,
      // Use non-bouncing physics
      physics: const ClampingScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.7,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemCount: products.length,
      itemBuilder: (context, index) {
        return ProductCard(product: products[index]);
      },
    );
  }
}

// Reusable Product Card Component
class ProductCard extends StatelessWidget {
  final ProductModel product;
  
  const ProductCard({
    super.key,
    required this.product,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade800),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              children: [
                // Product Image with error handling
                Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(8),
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(8),
                    ),
                    child: Image.asset(
                      product.imageUrl,
                      fit: BoxFit.cover,
                      // Add error handling for images
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          color: Colors.grey[800],
                          child: const Center(
                            child: Icon(Icons.image_not_supported, color: Colors.white),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                // Discount Label
                Positioned(
                  left: 0,
                  top: 8, // Fixed position
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.horizontal(
                        right: Radius.circular(4),
                      ),
                    ),
                    child: Text(
                      '${product.discountPercentage}% Off',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name, // Use dynamic product name
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                  ),
                ),
                
                const SizedBox(height: 8),
                // Bitcoin Cost Button
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: Colors.grey.shade700),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Use placeholder icon instead of asset to avoid errors
                      Image.asset('lib/assets/coin_logo.png', width: 20, height: 20),
                      const SizedBox(width: 4),
                      Text(
                        product.bitcoinCost.toString(),
                        style: const TextStyle(
                          fontWeight: FontWeight.w600, 
                          fontSize: 15, 
                          color: Colors.white
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Updated Product Model with name field
class ProductModel {
  final String name;
  final String imageUrl;
  final int discountPercentage;
  final int bitcoinCost;

  ProductModel({
    required this.name,
    required this.imageUrl,
    required this.discountPercentage,
    required this.bitcoinCost,
  });
}

// Updated Dummy Product Data with names
final List<ProductModel> dummyProducts = [
  ProductModel(
    name: 'Classic T-Shirt',
    imageUrl: 'lib/assets/tshirt1.png', // Changed back to original path
    discountPercentage: 20,
    bitcoinCost: 10,
  ),
  ProductModel(
    name: 'Graphic T-Shirt',
    imageUrl: 'lib/assets/tshirt2.png',
    discountPercentage: 15,
    bitcoinCost: 12,
  ),
  ProductModel(
    name: 'V-Neck T-Shirt',
    imageUrl: 'lib/assets/tshirt3.png',
    discountPercentage: 25,
    bitcoinCost: 8,
  ),
  ProductModel(
    name: 'Polo Shirt',
    imageUrl: 'lib/assets/tshirt1.png',
    discountPercentage: 10,
    bitcoinCost: 15,
  ),
  ProductModel(
    name: 'Long Sleeve',
    imageUrl: 'lib/assets/tshirt2.png',
    discountPercentage: 30,
    bitcoinCost: 9,
  ),
  ProductModel(
    name: 'Casual Shirt',
    imageUrl: 'lib/assets/tshirt3.png',
    discountPercentage: 20,
    bitcoinCost: 11,
  ),
];