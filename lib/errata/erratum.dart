import '../utils/extensions/json_extensions.dart';

class ErratumModel {
  final String name;
  final String set;
  final String? oldText;
  final String? newText;
  final List<FaqModel>? faqs;

  /// When present, only these cards display this entry in the gallery.
  final List<String>? galleryCards;
  final bool isOfficial;
  final bool isRiftboundFaq;
  final String? sourceUrl;

  const ErratumModel({
    required this.name,
    required this.set,
    this.oldText,
    this.newText,
    this.faqs,
    this.galleryCards,
    this.isOfficial = false,
    this.isRiftboundFaq = false,
    this.sourceUrl,
  });

  factory ErratumModel.fromJson(
    Map<String, dynamic> json, {
    bool isOfficial = false,
    bool isRiftboundFaq = false,
  }) {
    List<dynamic>? faqs = json.tryGet('faqs');

    return ErratumModel(
      name: json.tryGet('name'),
      oldText: json.tryGet('oldText'),
      newText: json.tryGet('newText'),
      set: json.tryGet('set') ?? '',
      galleryCards: (json['galleryCards'] as List<dynamic>?)?.cast<String>(),
      isOfficial: isOfficial,
      isRiftboundFaq: isRiftboundFaq,
      sourceUrl: json.tryGet('sourceUrl'),
      faqs: faqs
          ?.map((f) => FaqModel.fromJson(f as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {};
    data['name'] = name;
    data['set'] = set;
    data['oldText'] = oldText;
    data['newText'] = newText;
    data['faq'] = faqs;
    if (galleryCards != null) data['galleryCards'] = galleryCards;
    if (sourceUrl != null) data['sourceUrl'] = sourceUrl;
    return data;
  }

  @override
  String toString() => name;
}

class FaqModel {
  final String? question;
  final String? answer;

  const FaqModel({required this.question, required this.answer});

  factory FaqModel.fromJson(Map<String, dynamic> json) {
    return FaqModel(
      question: json.tryGet('question') ?? '',
      answer: json.tryGet('answer') ?? '',
    );
  }
}
