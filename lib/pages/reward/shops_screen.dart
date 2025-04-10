import 'package:flutter/material.dart';



class ShopsScreen extends StatelessWidget {
  const ShopsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Padding(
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
                // Product Image
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.vertical(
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
                    ),
                  ),
                ),
                // Discount Label
                Positioned(
                  left: 0,
                  top: -5,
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
                const Text(
                  'Shirt',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                  ),
                ),
                
                const SizedBox(height: 8),
                // "Use" Button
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
          Image.asset(
            'lib/assets/coin_logo.png', 
            width: 20,
            height: 20,
          ),
          SizedBox(width: 4), 
          Text(product.bitcoinCost.toString(),
                    style: TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 15)),
          

              
            
          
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

// Product Model
class ProductModel {
  final String imageUrl;
  final int discountPercentage;
  final int bitcoinCost;

  ProductModel({
    required this.imageUrl,
    required this.discountPercentage,
    required this.bitcoinCost,
  });
}

// Dummy Product Data
final List<ProductModel> dummyProducts = [
  ProductModel(
    imageUrl: 'lib/assets/tshirt1.png',
    discountPercentage: 20,
    bitcoinCost: 10,
  ),
  ProductModel(
    imageUrl: 'lib/assets/tshirt2.png',
    discountPercentage: 20,
    bitcoinCost: 10,
  ),
  ProductModel(
    imageUrl: 'lib/assets/tshirt3.png',
    discountPercentage: 20,
    bitcoinCost: 10,
  ),
  ProductModel(
    imageUrl: 'lib/assets/tshirt1.png',
    discountPercentage: 20,
    bitcoinCost: 10,
  ),
  ProductModel(
    imageUrl: 'lib/assets/tshirt2.png',
    discountPercentage: 20,
    bitcoinCost: 10,
  ),
  ProductModel(
    imageUrl: 'lib/assets/tshirt3.png',
    discountPercentage: 20,
    bitcoinCost: 10,
  ),
];