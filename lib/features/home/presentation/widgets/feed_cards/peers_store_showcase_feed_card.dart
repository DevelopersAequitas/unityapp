import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:unity_app/core/router/app_router.dart';
import 'package:unity_app/core/utils/media_url_utils.dart';
import 'package:unity_app/features/home/presentation/widgets/feed_cards/theme/timeline_card_theme.dart';

class PeerStoreProduct {
  final String id;
  final String name;
  final String sellerName;
  final String sellerCity;
  final String priceText;
  final String discountTag;
  final String? imageUrl;

  const PeerStoreProduct({
    required this.id,
    required this.name,
    required this.sellerName,
    required this.sellerCity,
    required this.priceText,
    required this.discountTag,
    this.imageUrl,
  });
}

/// Wave 3 - Widget 16: Peers Store Showcase (`L4 Product Grid`)
/// Highlights high-value B2B products and exclusive peer-discounted services.
class PeersStoreShowcaseFeedCard extends StatelessWidget {
  final List<PeerStoreProduct> products;
  final VoidCallback? onExploreStore;
  final ValueChanged<PeerStoreProduct>? onProductTap;

  const PeersStoreShowcaseFeedCard({
    super.key,
    required this.products,
    this.onExploreStore,
    this.onProductTap,
  });

  @override
  Widget build(BuildContext context) {
    if (products.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: TimelineCardTheme.cardMargin,
      decoration: TimelineCardTheme.standardCardDecoration,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: TimelineCardTheme.actionBlue.withOpacity(0.08),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.storefront_rounded,
                    size: 18,
                    color: TimelineCardTheme.actionBlue,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'PEERS B2B STORE',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                          color: TimelineCardTheme.actionBlue,
                        ),
                      ),
                      Text(
                        'Exclusive Peer Deals & Procurement',
                        style: TimelineCardTheme.captionStyle.copyWith(
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // 2-Column Product Cards
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: products.take(2).map((prod) {
                final resolvedImg = prod.imageUrl != null
                    ? MediaUrlUtils.resolve(prod.imageUrl!)
                    : null;

                return Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: TimelineCardTheme.feedMist.withOpacity(0.35),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: TimelineCardTheme.feedMist),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () {
                        if (onProductTap != null) {
                          onProductTap!(prod);
                        }
                      },
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Product Image
                          SizedBox(
                            height: 100,
                            width: double.infinity,
                            child: resolvedImg != null
                                ? CachedNetworkImage(
                                    imageUrl: resolvedImg,
                                    fit: BoxFit.cover,
                                    errorWidget: (context, url, error) =>
                                        Container(
                                          color: TimelineCardTheme.feedMist,
                                        ),
                                    placeholder: (context, url) => Container(
                                      color: TimelineCardTheme.feedMist,
                                    ),
                                  )
                                : Container(color: TimelineCardTheme.feedMist),
                          ),

                          Padding(
                            padding: const EdgeInsets.all(10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Discount Pill
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: TimelineCardTheme.actionBlue
                                        .withOpacity(0.12),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    prod.discountTag,
                                    style: const TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w700,
                                      color: TimelineCardTheme.actionBlue,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),

                                // Product Name
                                Text(
                                  prod.name,
                                  style: const TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: TimelineCardTheme.navy,
                                    height: 1.25,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),

                                // Seller
                                Text(
                                  '${prod.sellerName} · ${prod.sellerCity}',
                                  style: TimelineCardTheme.captionStyle
                                      .copyWith(fontSize: 10.5),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 6),

                                // Price
                                Text(
                                  prod.priceText,
                                  style: const TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: TimelineCardTheme.navy,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 16),

          // Primary CTA Button
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: SizedBox(
              width: double.infinity,
              height: TimelineCardTheme.buttonHeight,
              child: ElevatedButton.icon(
                onPressed:
                    onExploreStore ??
                    () => Navigator.pushNamed(context, AppRoutes.storeHome),
                icon: const Icon(
                  Icons.shopping_bag_outlined,
                  size: 18,
                  color: Colors.white,
                ),
                label: const Text(
                  'Explore Peers Store Deals',
                  style: TimelineCardTheme.buttonText,
                ),
                style: TimelineCardTheme.primaryButtonStyle.copyWith(
                  backgroundColor: WidgetStateProperty.all(
                    TimelineCardTheme.actionBlue,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
