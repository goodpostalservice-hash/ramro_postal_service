class TermsData {
  const TermsData({
    required this.title,
    required this.description,
    required this.sections,
    required this.contactInfo,
  });

  final String title;
  final String description;
  final List<TermsSection> sections;
  final TermsContactInfo contactInfo;

  factory TermsData.fromJson(Map<String, dynamic> json) {
    final rawData = json['data'];
    final data = rawData is Map<String, dynamic> ? rawData : json;
    final rawSections = data['sections'];

    return TermsData(
      title: data['title']?.toString() ?? '',
      description: data['description']?.toString() ?? '',
      sections: rawSections is List
          ? rawSections
                .whereType<Map>()
                .map(
                  (section) =>
                      TermsSection.fromJson(Map<String, dynamic>.from(section)),
                )
                .toList()
          : const [],
      contactInfo: TermsContactInfo.fromJson(
        data['contact_info'] is Map
            ? Map<String, dynamic>.from(data['contact_info'] as Map)
            : const {},
      ),
    );
  }

  Map<String, dynamic> toJson() => {
    'title': title,
    'description': description,
    'sections': sections.map((section) => section.toJson()).toList(),
    'contact_info': contactInfo.toJson(),
  };
}

class TermsSection {
  const TermsSection({required this.title, required this.content});

  final String title;
  final String content;

  factory TermsSection.fromJson(Map<String, dynamic> json) {
    return TermsSection(
      title: json['title']?.toString() ?? '',
      content: json['content']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {'title': title, 'content': content};
}

class TermsContactInfo {
  const TermsContactInfo({
    required this.website,
    required this.email,
    required this.phone,
    required this.address,
  });

  final String website;
  final String email;
  final String phone;
  final String address;

  factory TermsContactInfo.fromJson(Map<String, dynamic> json) {
    return TermsContactInfo(
      website: json['website']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      address: json['address']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'website': website,
    'email': email,
    'phone': phone,
    'address': address,
  };
}
