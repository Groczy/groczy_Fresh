import 'dart:math';

import '../models/models.dart';

/// A single product's display stats (rating / reviews / sold).
class DummyProductStats {
  final double rating;
  final int reviewCount;
  final int soldCount;
  const DummyProductStats({
    required this.rating,
    required this.reviewCount,
    required this.soldCount,
  });
}

/// Deterministic, per-product dummy rating / sold / reviews.
///
/// Every value is seeded from the product id, so:
///  * the same product always shows the same rating, sold count and reviews
///    (no flicker between screens or reloads), while
///  * different products get different values and different review text.
///
/// Review text is built from category-aware Hinglish + English templates
/// combined without replacement, plus a unique reviewer, rating and date
/// per review — so reviews never repeat within a product and do not look
/// copy-pasted across products. Real Firestore values, when present, always
/// win over these dummies.
class DummyProductData {
  DummyProductData._();

  // ── Stable seed (FNV-1a) ───────────────────────────────────────────────────
  static int _seedFor(String key) {
    var hash = 0x811c9dc5;
    for (final unit in key.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return hash;
  }

  static String _key(ProductModel p) =>
      p.id.isNotEmpty ? p.id : p.name.toLowerCase();

  // ── Stats ──────────────────────────────────────────────────────────────────
  static DummyProductStats _dummyStats(ProductModel p) {
    final rng = Random(_seedFor('stats:${_key(p)}'));

    // Rating: 3.8 – 4.9, featured / organic products skew a little higher.
    var tenth = 38 + rng.nextInt(12); // 38..49
    if (p.isFeatured || p.isOrganic) tenth += rng.nextInt(2);
    if (tenth > 49) tenth = 49;
    final rating = tenth / 10;

    // Sold: featured items sell much more than regular ones.
    final int sold;
    if (p.isFeatured) {
      sold = 2500 + rng.nextInt(7000);
    } else if (p.isOrganic) {
      sold = 900 + rng.nextInt(3400);
    } else if (p.hasDiscount) {
      sold = 600 + rng.nextInt(3000);
    } else {
      sold = 150 + rng.nextInt(2400);
    }
    final soldRounded = (sold / 10).round() * 10;

    // Reviews roughly track sales (8–18% of buyers review).
    final reviewCount =
        (soldRounded * (0.08 + rng.nextDouble() * 0.10)).round().clamp(35, 1800);

    return DummyProductStats(
      rating: rating,
      reviewCount: reviewCount,
      soldCount: soldRounded,
    );
  }

  /// Real Firestore rating wins; dummy rating fills the gap.
  static double displayRating(ProductModel p) =>
      p.rating > 0 ? p.rating : _dummyStats(p).rating;

  /// Real sold count wins; dummy sold count fills the gap.
  static int displaySoldCount(ProductModel p) =>
      p.soldCount > 0 ? p.soldCount : _dummyStats(p).soldCount;

  /// Real review count wins; otherwise derive from (real or dummy) sales.
  static int displayReviewCount(ProductModel p) {
    if (p.reviewCount > 0) return p.reviewCount;
    final stats = _dummyStats(p);
    final sold = p.soldCount > 0 ? p.soldCount : stats.soldCount;
    final rng = Random(_seedFor('rc:${_key(p)}'));
    return (sold * (0.08 + rng.nextDouble() * 0.10)).round().clamp(35, 1800);
  }

  /// 450 → "450+", 1200 → "1.2k+", 8500 → "8.5k+", 12000 → "12k+"
  static String formatCompact(int n) {
    if (n < 1000) return '$n';
    if (n < 10000) {
      final v = n / 1000;
      final s = v.toStringAsFixed(1).replaceAll(RegExp(r'\.0$'), '');
      return '${s}k';
    }
    return '${(n / 1000).round()}k';
  }

  static String formatSold(int n) => '${formatCompact(n)}+ sold';

  // ── Reviewers ──────────────────────────────────────────────────────────────
  static const _reviewers = <String>[
    'Priya Sharma',
    'Rahul Verma',
    'Sneha Patel',
    'Amit Kumar',
    'Kavita Singh',
    'Rohan Gupta',
    'Anjali Mehta',
    'Vikram Yadav',
    'Pooja Desai',
    'Arjun Nair',
    'Neha Joshi',
    'Karan Malhotra',
    'Divya Reddy',
    'Sandeep Tiwari',
    'Ritu Agarwal',
    'Manish Chauhan',
    'Shreya Kulkarni',
    'Nikhil Bose',
    'Komal Jain',
    'Aditya Rao',
    'Simran Kaur',
    'Varun Kapoor',
    'Ishita Bhatt',
    'Rajesh Mishra',
    'Ananya Iyer',
    'Deepak Pandey',
    'Meera Pillai',
    'Sachin Verma',
    'Nisha Kapoor',
    'Harsh Vardhan',
    'Tanvi Shah',
    'Manoj Kumar',
    'Kavya Menon',
    'Akashdeep Singh',
    'Roshni Das',
    'Farhan Khan',
    'Anita Rani',
    'Gaurav Saxena',
    'Sunita Devi',
    'Imran Sheikh',
    'Lakshmi Narayan',
    'Yogesh Patil',
    'Bhavna Joshi',
    'Tarun Mittal',
    'Rekha Nair',
    'Vivek Anand',
    'Shalini Gupta',
    'Ojaswi Thakur',
  ];

  // ── Templates ──────────────────────────────────────────────────────────────
  // Reviews deliberately do NOT use the exact product/brand name — real
  // customers rarely write "Apple Kinnaur tastes fresh…". They say "yeh",
  // "iska taste", "this one", or at most a generic noun ("yeh apples",
  // "yeh doodh"). {q} = category quality sentence, {n}/{N} = that generic
  // noun (lowercase mid-sentence / capitalised at sentence start).
  static const _hinglishTemplates = <String>[
    'Bahut badhiya quality hai iski. {q} Ghar walo ko bhi pasand aaya, dobara order karunga.',
    'Is baar bilkul fresh mila. {q} Packaging bhi proper thi, koi damage nahi aaya.',
    'Is price me genuinely achha mila. {q} Delivery bhi time par ho gayi.',
    'Pehle bhi liya tha, quality consistent hai. {q} Is baar bhi bilkul waisa hi mila.',
    'Iska taste ekdum natural laga. {q} Family ne bhi bola ki achha hai.',
    'Solid product hai ye. {q} Quantity bhi sahi mili, kam nahi lagi.',
    'Expectation se better nikla ye wala. {q} Packing tight thi, fresh feel aaya.',
    'Roz ke use ke liye perfect hai ye. {q} Ghar me sabko pasand aaya.',
    'Quality dekh ke khushi hui. {q} Koi kami nahi lagi is baar.',
    'Iski shelf life bhi achhi lagi. {q} Taste me koi compromise nahi hai.',
    'Bahut fresh aur saaf mila ye. {q} Dobara zaroor lunga.',
    'Paisa vasool hai ye. {q} Size aur quality dono sahi mile.',
    'Mummy ko bhi bahut pasand aaya ye. {q} Freshness dekh ke hi samajh gaya tha quality achhi hogi.',
    'Dekhne me hi premium laga ye. {q} Use karne ke baad aur better laga.',
    'Har baar ki tarah is baar bhi fresh hi mila. {q} Aise hi quality maintain rakho.',
    'Ghar ke liye perfect hai ye. {q} Bachcho ko bhi khane me maza aaya.',
  ];

  static const _englishTemplates = <String>[
    'Really good quality. {q} Would definitely order this again.',
    'Fresh and exactly as shown in the picture. {q} Packaging was neat too.',
    'Value for money at this price. {q} My family loved it.',
    'Ordered this for the first time and quite impressed. {q} Delivery was quick as well.',
    'Good product overall. {q} No complaints so far, will reorder.',
    'Tastes fresh and natural. {q} Quantity was exactly as mentioned.',
    'Bought this on offer and it turned out better than expected. {q}',
    'Consistent quality every time I order this. {q} Highly recommended.',
    'Liked the freshness a lot. {q} Even the packing felt premium.',
    'Perfect for daily use at home. {q} Everyone in the family liked it.',
    'It was delivered with proper sealing and the expiry was far ahead. {q}',
    'Quality is genuinely good for the price. {q} Happy with the purchase.',
    'Freshness was the first thing I noticed. {q} Taste is just as it should be.',
    'Bought this for the family and everyone loved it. {q} Will buy again next week.',
    'Decent size, good taste and fresh stock. {q} Satisfied with this order.',
    'Tried many brands before, but this one felt more natural. {q}',
  ];

  /// Templates that use the generic noun ({n}) instead of a pronoun. Only
  /// used when a sensible generic noun exists for the product (apples,
  /// doodh, chips…), never the exact catalogue name.
  static const _hinglishNounTemplates = <String>[
    '{N} ki quality dekh ke hi khushi ho gayi. {q} Dobara zaroor lunga.',
    'Is baar {n} ki freshness bilkul sahi mili. {q} Packaging bhi proper thi.',
    '{N} dekh ke hi samajh gaya tha ki fresh stock hoga. {q} Bilkul waisa hi mila.',
    '{N} ka taste try karke hi pata chal gaya quality achhi hai. {q} Family ko bhi pasand aaya.',
  ];

  static const _englishNounTemplates = <String>[
    'The quality of {n} is really good. {q} Would order again.',
    '{N} tasted fresh and natural. {q} Quantity was exactly as mentioned.',
    'Bought {n} for the first time and quite impressed. {q} Delivery was quick as well.',
    'Compared to other brands, this batch of {n} felt more natural. {q}',
  ];

  /// Mild-criticism templates used for the occasional 3★ review — a couple
  /// of honest, small complaints make the rest of the reviews believable.
  static const _criticalTemplates = <String>[
    'Quantity thodi kam lagi price ke hisab se, baaki sab theek hai. {q} Fresh to mila hai.',
    'Overall okay hai ye. {q} Thoda aur better ho sakta tha, baki sab theek tha.',
    'Freshness achhi hai but packing aur better ho sakti thi. {q} Taste me koi badi problem nahi.',
    'Product normal hai, kuch khaas nahi. {q} Price thoda zyada laga is quality ke liye.',
    'Theek-thaak mila ye is baar. {q} Delivery ek din late ho gayi thi.',
  ];

  /// Extra end-lines used only if a generated text would otherwise repeat.
  static const _extraDetails = <String>[
    'Delivery bhi time par ho gayi.',
    'Price ke hisab se value for money hai.',
    'Packing dekh ke hi bharosa ho gaya.',
    'Next order me phir lunga.',
    'Ghar walo ne bhi tareef ki.',
    'Expiry date bhi kaafi aage ki mili.',
  ];

  // ── Category quality sentences ─────────────────────────────────────────────
  static List<String> _qualityPool(ProductModel p) {
    final hay =
        '${p.name} ${p.categoryName} ${p.tags.join(' ')} ${p.brand ?? ''}'
            .toLowerCase();
    bool has(String needle) => hay.contains(needle);
    bool any(List<String> needles) => needles.any(has);

    if (any(['egg', 'chicken', 'mutton', 'fish', 'meat'])) {
      return const [
        'Fresh stock mila, smell bilkul clean thi.',
        'Size sahi mila aur fresh laga, cooking me maza aaya.',
        'Properly cleaned aur fresh tha, taste bhi badhiya aaya.',
        'Freshness dekh ke hi bharosa ho gaya, quality achhi hai.',
        'Good quality and fresh, no off smell at all.',
      ];
    }
    if (any(['frozen', 'nuggets', 'momos', 'fries'])) {
      return const [
        'Thanda hi mila, melt bilkul nahi hua tha.',
        'Crispy bana cooking ke baad, taste bhi sahi tha.',
        'Packing frozen state me hi aayi, quality theek lagi.',
        'Came frozen solid, cooked well and tasted fresh.',
      ];
    }
    if (any(['milk', 'curd', 'dahi', 'paneer', 'cheese', 'butter', 'ghee', 'yogurt', 'cream', 'makhan'])) {
      return const [
        'Fresh taste hai, thickness aur creaminess dono sahi mili.',
        'Bilkul taaza laga, khatta ya ajeeb taste nahi aaya.',
        'Texture smooth tha aur fresh feel aaya khane me.',
        'Creamy and fresh, bilkul ghar jaisa taste mila.',
        'Thick, fresh and tasty — quality ekdum sahi hai.',
      ];
    }
    if (any(['bread', 'bun', 'cake', 'pastry', 'rusk', 'khari', 'bakery'])) {
      return const [
        'Soft aur fresh tha, expiry bhi aage ki mili.',
        'Texture soft raha, stale bilkul nahi laga.',
        'Fresh baked jaisa feel aaya, taste badhiya tha.',
        'Soft texture and good taste, chai ke sath perfect laga.',
      ];
    }
    if (any(['juice', 'tea', 'coffee', 'cold drink', 'soda', 'sharbat', 'milkshake', 'drink'])) {
      return const [
        'Taste fresh aur natural laga, zyada meetha nahi tha.',
        'Expiry bhi kaafi aage ki mili, taste sahi tha.',
        'Flavour ekdum fresh hai, artificial bilkul nahi laga.',
        'Chilled peene me maza aaya, taste refreshing tha.',
      ];
    }
    if (any(['soap', 'shampoo', 'toothpaste', 'face wash', 'moisturizer', 'moisturiser', 'lotion', 'sunscreen', 'hair oil'])) {
      return const [
        'Use karne ke baad skin/hair par achha feel aaya.',
        'Quality genuine lagi, fragrance bhi pleasant thi.',
        'Roz ke use ke liye sahi hai, irritation bilkul nahi hui.',
        'Sealed pack mila, quantity bhi sahi thi.',
      ];
    }
    if (any(['detergent', 'dishwash', 'cleaner', 'phenyl', 'tissue', 'garbage', 'scrub pad'])) {
      return const [
        'Cleaning me asardar laga, quantity bhi sahi mili.',
        'Kaam sahi karta hai, fragrance bhi theek thi.',
        'Value for money hai ghar ke use ke liye.',
        'Effective hai, expectatioin se achha result mila.',
      ];
    }
    if (any(['apple', 'mango', 'banana', 'grapes', 'orange', 'papaya', 'pineapple', 'watermelon', 'kiwi', 'strawberry', 'pomegranate', 'peach', 'plum', 'guava', 'chikoo', 'cherry', 'melon', 'fruit', 'seb', 'aam', 'kela'])) {
      return const [
        'Metha aur fresh taste hai, size bhi badhiya mila.',
        'Ek bhi kharab piece nahi nikla, sab evenly ripe the.',
        'Natural mithaas hai, bilkul ghar jaisa taste aaya.',
        'Size aur colour dono fresh lag rahe the, khane me maza aaya.',
        'Sweet, juicy and fresh — bachcho ko bhi bahut pasand aaya.',
        'Fresh stock mila tha, koi daag bilkul nahi tha.',
        'Ripe bilkul sahi level par tha, zyada kachcha ya gala bilkul nahi.',
        'Juicy and naturally sweet, store jaisi quality mili.',
      ];
    }
    if (any(['tomato', 'onion', 'potato', 'carrot', 'spinach', 'cabbage', 'cauliflower', 'brinjal', 'bhindi', 'methi', 'coriander', 'vegetable', 'sabzi', 'aloo', 'tamatar', 'pyaaz', 'lauki', 'turai', 'gobhi'])) {
      return const [
        'Sabzi bilkul fresh aur crunchy thi, patte bhi hare the.',
        'Size medium tha isliye cooking me easy raha, taste fresh laga.',
        'Mitti wala feel nahi aaya, dhula hua fresh mila.',
        'Fresh aur saaf mila, kharab wala ek bhi piece nahi tha.',
        'Crunchy and fresh, sabzi ka asli taste aaya khane me.',
        'Hare patte dekh ke hi samajh gaya freshness achhi hai.',
      ];
    }
    if (any(['chips', 'namkeen', 'biscuit', 'cookie', 'chocolate', 'candy', 'snack', 'rusk'])) {
      return const [
        'Crunchy aur fresh tha, namak-masala sab sahi laga.',
        'Packet bilkul sealed aaya, fresh taste mila khane me.',
        'Bachcho ko bahut pasand aaya, crunch ekdum sahi tha.',
        'Crispy and tasty, chai ke sath perfect laga.',
        'Fresh stock mila, expiry bhi kaafi aage ki thi.',
      ];
    }
    if (any(['badam', 'almond', 'cashew', 'kaju', 'kishmish', 'raisin', 'akhrot', 'walnut', 'pista', 'dry fruit'])) {
      return const [
        'Size bada aur fresh tha, taste ekdum natural aaya.',
        'Grain sahi mile, koi purana ya geela piece nahi tha.',
        'Fresh dry fruits mile, flavour rich laga.',
        'Quality premium lagi, size bhi uniform tha.',
      ];
    }
    if (any(['rice', 'atta', 'flour', 'dal', 'lentil', 'oil', 'sugar', 'salt', 'poha', 'sooji', 'besan', 'maida', 'masala', 'spice', 'haldi', 'mirchi', 'grocery', 'staple'])) {
      return const [
        'Grain saaf mila, koi kankad ya milawat nahi lagi.',
        'Fresh stock tha, khane me asli taste aaya.',
        'Packing proper thi aur quantity sahi mili.',
        'Quality pure lagi, pehle wale brand se better mila.',
        'Clean grains and good taste, roz ke khane ke liye sahi hai.',
        'Aroma bhi fresh tha, purana stock bilkul nahi laga.',
      ];
    }
    // Generic grocery pool.
    return const [
      'Fresh stock mila, quality dekh ke khushi hui.',
      'Taste aur quality dono hi badhiya lagi.',
      'Saaf-suthra pack mila, fresh feel aaya.',
      'Quantity bhi sahi mili, product genuine laga.',
      'Good quality product, roz ke use ke liye perfect hai.',
      'Premium feel aaya, freshness bilkul sahi thi.',
    ];
  }

  /// Generic noun a customer would actually write — "apples", "doodh",
  /// "chips" — instead of the exact catalogue name ("Apple Kinnaur 1kg").
  /// Returns null for products with no obvious generic noun, in which case
  /// reviews use pronouns only ("yeh", "iska", "this one").
  static String? _genericNoun(ProductModel p) {
    final hay =
        '${p.name} ${p.categoryName} ${p.tags.join(' ')} ${p.brand ?? ''}'
            .toLowerCase();
    bool has(String needle) => hay.contains(needle);

    // Meat / eggs
    if (has('egg') || has('ande')) return 'ande';
    if (has('chicken')) return 'chicken';
    if (has('fish') || has('machhli')) return 'machhli';
    if (has('mutton') || has('meat')) return 'meat';
    // Frozen
    if (has('momos')) return 'momos';
    if (has('nuggets')) return 'nuggets';
    if (has('fries')) return 'fries';
    if (has('frozen')) return null;
    // Dairy
    if (has('milk') || has('doodh')) return 'doodh';
    if (has('curd') || has('dahi') || has('yogurt')) return 'dahi';
    if (has('paneer')) return 'paneer';
    if (has('cheese')) return 'cheese';
    if (has('ghee')) return 'ghee';
    if (has('butter') || has('makhan')) return 'makkhan';
    if (has('cream')) return 'cream';
    // Bakery
    if (has('bread')) return 'bread';
    if (has('cake')) return 'cake';
    if (has('pastry')) return 'pastry';
    if (has('rusk')) return 'rusk';
    if (has('bun')) return 'bun';
    // Beverages
    if (has('juice')) return 'juice';
    if (has('milkshake')) return 'milkshake';
    if (has('coffee')) return 'coffee';
    if (has('tea') || has('chai')) return 'chai';
    if (has('sharbat')) return 'sharbat';
    if (has('cold drink') || has('soda') || has('drink')) return 'drink';
    // Personal care
    if (has('shampoo')) return 'shampoo';
    if (has('soap')) return 'soap';
    if (has('toothpaste')) return 'toothpaste';
    if (has('face wash')) return 'face wash';
    if (has('moisturizer') || has('moisturiser') || has('lotion')) return 'lotion';
    if (has('sunscreen')) return 'sunscreen';
    if (has('hair oil')) return 'hair oil';
    // Household
    if (has('detergent')) return 'detergent';
    if (has('dishwash')) return 'dishwash liquid';
    if (has('cleaner')) return 'cleaner';
    if (has('phenyl')) return 'phenyl';
    if (has('tissue')) return 'tissues';
    // Fruits (specific first, generic last)
    if (has('apple') || has('seb')) return 'apples';
    if (has('mango') || has('aam')) return 'aam';
    if (has('banana') || has('kela')) return 'kele';
    if (has('grapes') || has('angoor')) return 'angoor';
    if (has('orange') || has('santra')) return 'santare';
    if (has('papaya')) return 'papita';
    if (has('pineapple')) return 'ananas';
    if (has('watermelon') || has('tarbooz')) return 'tarbooz';
    if (has('kiwi')) return 'kiwis';
    if (has('strawberry')) return 'strawberries';
    if (has('pomegranate') || has('anar')) return 'anar';
    if (has('peach') || has('aadu')) return 'aadu';
    if (has('guava') || has('amrud')) return 'amrud';
    if (has('cherry') || has('cherries')) return 'cherries';
    if (has('melon')) return 'melon';
    if (has('fruit')) return 'fruit';
    // Vegetables
    if (has('tomato') || has('tamatar')) return 'tamatar';
    if (has('onion') || has('pyaaz')) return 'pyaaz';
    if (has('potato') || has('aloo')) return 'aloo';
    if (has('carrot') || has('gajar')) return 'gajar';
    if (has('spinach') || has('palak')) return 'palak';
    if (has('cabbage')) return 'patta gobhi';
    if (has('cauliflower') || has('gobhi')) return 'gobhi';
    if (has('brinjal') || has('baingan')) return 'baingan';
    if (has('bhindi')) return 'bhindi';
    if (has('methi')) return 'methi';
    if (has('coriander') || has('dhaniya')) return 'dhaniya';
    if (has('lauki')) return 'lauki';
    if (has('vegetable') || has('sabzi')) return 'sabzi';
    // Snacks
    if (has('chips')) return 'chips';
    if (has('namkeen')) return 'namkeen';
    if (has('biscuit')) return 'biscuits';
    if (has('cookie')) return 'cookies';
    if (has('chocolate')) return 'chocolate';
    if (has('candy')) return 'candy';
    if (has('snack')) return 'snacks';
    // Dry fruits
    if (has('badam') || has('almond')) return 'badam';
    if (has('cashew') || has('kaju')) return 'kaju';
    if (has('kishmish') || has('raisin')) return 'kishmish';
    if (has('akhrot') || has('walnut')) return 'akhrot';
    if (has('pista')) return 'pista';
    if (has('dry fruit')) return 'dry fruits';
    // Staples
    if (has('rice') || has('chawal')) return 'chawal';
    if (has('atta') || has('flour') || has('maida')) return 'atta';
    if (has('dal') || has('lentil')) return 'dal';
    if (has('sooji')) return 'sooji';
    if (has('besan')) return 'besan';
    if (has('poha')) return 'poha';
    if (has('sugar') || has('cheeni')) return 'cheeni';
    if (has('salt') || has('namak')) return 'namak';
    if (has('masala') || has('spice')) return 'masala';
    if (has('haldi')) return 'haldi';
    if (has('oil') || has('tel')) return 'tel';

    return null;
  }

  static String _capitalise(String s) =>
      s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';

  // ── Dummy reviews ──────────────────────────────────────────────────────────
  /// [count] unique, deterministic reviews for [p] — different reviewer,
  /// rating, date and text for every entry, and different again for every
  /// other product.
  static List<ReviewModel> reviewsFor(ProductModel p, {int count = 6}) {
    final rng = Random(_seedFor('reviews:${_key(p)}:${p.name}'));
    final noun = _genericNoun(p);

    final templates = <String>[
      ..._hinglishTemplates,
      ..._englishTemplates,
      // Generic-noun templates only when a natural noun exists — the exact
      // product name is never used in review text.
      if (noun != null) ..._hinglishNounTemplates,
      if (noun != null) ..._englishNounTemplates,
    ]..shuffle(rng);
    final critical = [..._criticalTemplates]..shuffle(rng);
    final qualities = [..._qualityPool(p)]..shuffle(rng);
    final names = [..._reviewers]..shuffle(rng);

    // Mostly 5★/4★ with one honest 3★ mixed in — like real review pages.
    final ratings = <double>[5, 5, 4, 4, 5, 4, 4, 5, 3, 4]..shuffle(rng);
    final criticalAt = count >= 5 ? rng.nextInt(count) : -1;

    final reviews = <ReviewModel>[];
    final seenTexts = <String>{};
    final now = DateTime.now();

    for (var i = 0; i < count; i++) {
      final isCritical = i == criticalAt;
      final template = isCritical
          ? critical[i % critical.length]
          : templates[i % templates.length];
      final quality = qualities[i % qualities.length];

      var text = template
          .replaceAll('{N}', noun == null ? 'Yeh' : _capitalise(noun))
          .replaceAll('{n}', noun ?? 'yeh wala')
          .replaceAll('{q}', quality)
          .trim();

      // Guarantee uniqueness even if pools ever collide.
      var guard = 0;
      while (seenTexts.contains(text) && guard < _extraDetails.length) {
        text = '$text ${_extraDetails[guard]}';
        guard++;
      }
      if (seenTexts.contains(text)) continue;
      seenTexts.add(text);

      reviews.add(ReviewModel(
        id: 'dummy-${_seedFor('${_key(p)}:$i')}-$i',
        productId: p.id,
        userId: 'dummy-user-${_seedFor(names[i % names.length])}',
        userName: names[i % names.length],
        rating: ratings[i % ratings.length],
        comment: text,
        createdAt: now.subtract(Duration(days: 3 + rng.nextInt(93))),
        isVerifiedPurchase: rng.nextInt(10) < 9,
      ));
    }
    return reviews;
  }

  /// Real reviews first, then dummy ones to fill the page — never showing
  /// the same text twice.
  static List<ReviewModel> mergeReviews(
    List<ReviewModel> real,
    List<ReviewModel> dummy, {
    int limit = 8,
  }) {
    final seen = <String>{};
    final out = <ReviewModel>[];
    for (final r in [...real, ...dummy]) {
      final key = (r.comment ?? '').trim().toLowerCase();
      if (key.isNotEmpty && !seen.add(key)) continue;
      out.add(r);
      if (out.length >= limit) break;
    }
    return out;
  }
}
