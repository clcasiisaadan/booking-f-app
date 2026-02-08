import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:lottie/lottie.dart'; // Hubi inaad soo dartay koodkan
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import '../constants/themes.dart';

class AdsBannerWidget extends StatefulWidget {
  const AdsBannerWidget({super.key});

  @override
  State<AdsBannerWidget> createState() => _AdsBannerWidgetState();
}

class _AdsBannerWidgetState extends State<AdsBannerWidget> {
  int activeIndex = 0;

  final List<Map<String, String>> adsData = [
    {
      "title": "Apple Store",
      "subtitle": "Find the Apple product and accessories you’re looking for",
      "lottie": "assets/laptops/Laptop.json",
    },
    {
      "title": "New Arrivals",
      "subtitle": "Discover the latest gadgets and electronics today",
      "lottie": "assets/laptops/E-commerce.json ",
    },
    {
      "title": "Special Offer",
      "subtitle": "Get up to 20% discount on all headsets this month",
      "lottie": "assets/products/Ecommerce.json",
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        CarouselSlider.builder(
          itemCount: adsData.length,
          itemBuilder: (context, index, realIndex) {
            final ad = adsData[index];
            // Halkan waxaan u dhiibaynaa 'lottie' halkii ay ka ahayd 'image'
            return _buildBannerCard(
              ad['title']!,
              ad['subtitle']!,
              ad['lottie']!,
            );
          },
          options: CarouselOptions(
            height: 170,
            autoPlay: true,
            viewportFraction: 1.0,
            onPageChanged: (index, reason) {
              setState(() => activeIndex = index);
            },
          ),
        ),
        const Gap(10),
        AnimatedSmoothIndicator(
          activeIndex: activeIndex,
          count: adsData.length,
          effect: const ExpandingDotsEffect(
            dotHeight: 8,
            dotWidth: 8,
            activeDotColor: kPrimaryColor,
            dotColor: Colors.grey,
          ),
        ),
      ],
    );
  }

  Widget _buildBannerCard(String title, String subtitle, String lottiePath) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: kPrimaryColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 2, // Qoraalka meel ballaran sii
            child: Container(
              padding: const EdgeInsets.only(left: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    title,
                    style: AppTheme.kBigTitle,
                  ),
                  const Gap(8),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.kBodyText
                        .copyWith(color: kWhiteColor, fontSize: 12),
                  ),
                  const Gap(8),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kWhiteColor,
                      foregroundColor: kSecondaryColor,
                      padding: const EdgeInsets.symmetric(horizontal: 15),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: () {},
                    child: const Text('Shop Now'),
                  )
                ],
              ),
            ),
          ),
          // Halkan waxaan ku dhex bedelnay Image.asset oo aan ka dhignay Lottie.asset
          Expanded(
            flex: 1,
            child: Lottie.asset(
              lottiePath,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) {
                return const Icon(Icons.error, color: Colors.white);
              },
            ),
          ),
        ],
      ),
    );
  }
}
