class BrandPartnerModel {
  final String id;
  final String uuid;
  final String name;
  final String slug;
  final String logo;
  final String coverImage;
  final String shortDescription;
  final String description;
  final String categoryId;
  final String? website;
  final String? contactEmail;
  final String? contactNumber;
  final String? whatsapp;
  final String? address;
  final String? offerTitle;
  final String? offerDescription;
  final String? couponCode;
  final String? discountType;
  final dynamic discountValue;
  final String? validFrom;
  final String? validTo;
  final String? termsAndConditions;
  final int priority;
  final bool isFeatured;
  final bool isActive;
  final bool isVerified;
  final bool isSponsored;
  final String logoUrl;
  final String coverImageUrl;
  final BrandCategoryModel? category;

  BrandPartnerModel({
    required this.id,
    required this.uuid,
    required this.name,
    required this.slug,
    required this.logo,
    required this.coverImage,
    required this.shortDescription,
    required this.description,
    required this.categoryId,
    this.website,
    this.contactEmail,
    this.contactNumber,
    this.whatsapp,
    this.address,
    this.offerTitle,
    this.offerDescription,
    this.couponCode,
    this.discountType,
    this.discountValue,
    this.validFrom,
    this.validTo,
    this.termsAndConditions,
    required this.priority,
    required this.isFeatured,
    required this.isActive,
    required this.isVerified,
    required this.isSponsored,
    required this.logoUrl,
    required this.coverImageUrl,
    this.category,
  });

  factory BrandPartnerModel.fromJson(Map<String, dynamic> json) {
    return BrandPartnerModel(
      id: json['id']?.toString() ?? '',
      uuid: json['uuid']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
      logo: json['logo']?.toString() ?? '',
      coverImage: json['cover_image']?.toString() ?? '',
      shortDescription: json['short_description']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      categoryId: json['category_id']?.toString() ?? '',
      website: json['website']?.toString(),
      contactEmail: json['contact_email']?.toString(),
      contactNumber: json['contact_number']?.toString(),
      whatsapp: json['whatsapp']?.toString(),
      address: json['address']?.toString(),
      offerTitle: json['offer_title']?.toString(),
      offerDescription: json['offer_description']?.toString(),
      couponCode: json['coupon_code']?.toString(),
      discountType: json['discount_type']?.toString(),
      discountValue: json['discount_value'],
      validFrom: json['valid_from']?.toString(),
      validTo: json['valid_to']?.toString(),
      termsAndConditions: json['terms_and_conditions']?.toString(),
      priority: json['priority'] is int ? json['priority'] as int : int.tryParse(json['priority']?.toString() ?? '') ?? 0,
      isFeatured: json['is_featured'] == true,
      isActive: json['is_active'] == true,
      isVerified: json['is_verified'] == true,
      isSponsored: json['is_sponsored'] == true,
      logoUrl: json['logo_url']?.toString() ?? '',
      coverImageUrl: json['cover_image_url']?.toString() ?? '',
      category: json['category'] != null ? BrandCategoryModel.fromJson(json['category'] as Map<String, dynamic>) : null,
    );
  }
}

class BrandCategoryModel {
  final String id;
  final String name;
  final String icon;
  final String color;
  final int sortOrder;
  final String status;

  BrandCategoryModel({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    required this.sortOrder,
    required this.status,
  });

  factory BrandCategoryModel.fromJson(Map<String, dynamic> json) {
    return BrandCategoryModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      icon: json['icon']?.toString() ?? '',
      color: json['color']?.toString() ?? '#4A90E2',
      sortOrder: json['sort_order'] is int ? json['sort_order'] as int : int.tryParse(json['sort_order']?.toString() ?? '') ?? 0,
      status: json['status']?.toString() ?? '',
    );
  }
}
