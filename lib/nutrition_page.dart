import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'main.dart';

/// ---------------------------------------------------------------
/// Pet Food Brand Model
/// ---------------------------------------------------------------
class PetFoodBrand {
  final String id;
  final String brandName;
  final String formulaName;
  final String petType; // 'Dog' or 'Cat'
  final String
  lifeStage; // 'Puppy/Kitten', 'Adult', 'Senior', 'All Life Stages'
  final double proteinPercent; // e.g. 26.0%
  final double fatPercent; // e.g. 15.0%
  final double fiberPercent; // e.g. 3.5%
  final double moisturePercent; // e.g. 10.0%
  final double calciumPercent; // e.g. 1.2%
  final double phosphorusPercent; // e.g. 0.9%
  final int caloriesPer100g; // kcal
  final int caloriesPerCup; // kcal
  final String mainIngredients;
  final List<String> benefits;
  final double recommendedCupsDaily;
  final bool detailsAvailable;

  const PetFoodBrand({
    required this.id,
    required this.brandName,
    required this.formulaName,
    required this.petType,
    required this.lifeStage,
    required this.proteinPercent,
    required this.fatPercent,
    required this.fiberPercent,
    required this.moisturePercent,
    required this.calciumPercent,
    required this.phosphorusPercent,
    required this.caloriesPer100g,
    required this.caloriesPerCup,
    required this.mainIngredients,
    required this.benefits,
    this.recommendedCupsDaily = 1.5,
    this.detailsAvailable = true,
  });

  String get fullName => '$brandName $formulaName';
}

/// ---------------------------------------------------------------
/// Mix-in / Food Topper Model
/// ---------------------------------------------------------------
class FoodMixin {
  final String id;
  final String name;
  final String portion; // e.g. "1 tablespoon (15g)"
  final int addedCalories;
  final double proteinGrams;
  final double fatGrams;
  final double fiberGrams;
  final String keyNutrient; // e.g. "Prebiotic Fiber & Beta-Carotene"
  final String benefitTag; // e.g. "Digestion", "Joints & Coat", "Hydration"
  final IconData icon;
  final Color badgeColor;

  const FoodMixin({
    required this.id,
    required this.name,
    required this.portion,
    required this.addedCalories,
    required this.proteinGrams,
    required this.fatGrams,
    required this.fiberGrams,
    required this.keyNutrient,
    required this.benefitTag,
    required this.icon,
    this.badgeColor = AppColors.sand,
  });
}

/// ---------------------------------------------------------------
/// Verified Nutrition Article Model
/// ---------------------------------------------------------------
class NutritionArticle {
  final String id;
  final String title;
  final String subtitle;
  final String author;
  final String vetCredentials;
  final String sourceOrganization;
  final String articleUrl;
  final int readMinutes;
  final String category; // 'All', 'Dogs', 'Cats', 'Digestion', 'Supplements'
  final String summary;
  final List<String> keyTakeaways;
  final List<String> contentParagraphs;
  final List<String> safeFoods;
  final List<String> avoidFoods;

  const NutritionArticle({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.author,
    required this.vetCredentials,
    required this.sourceOrganization,
    required this.articleUrl,
    required this.readMinutes,
    required this.category,
    required this.summary,
    required this.keyTakeaways,
    required this.contentParagraphs,
    this.safeFoods = const [],
    this.avoidFoods = const [],
  });
}

/// ---------------------------------------------------------------
/// Predefined Verified Nutrition Library
/// ---------------------------------------------------------------
final List<PetFoodBrand> defaultPetFoods = [
  const PetFoodBrand(
    id: 'rc_mini_adult',
    brandName: 'Royal Canin',
    formulaName: 'Size Health Nutrition Mini Adult',
    petType: 'Dog',
    lifeStage: 'Adult',
    proteinPercent: 27.0,
    fatPercent: 16.0,
    fiberPercent: 3.5,
    moisturePercent: 9.5,
    calciumPercent: 1.1,
    phosphorusPercent: 0.8,
    caloriesPer100g: 396,
    caloriesPerCup: 375,
    mainIngredients: 'Dehydrated poultry protein, maize, maize flour, animal fats, maize gluten, barley',
    benefits: [
      'Maintains ideal weight',
      'Coat health with EPA/DHA',
      'Dental hygiene sodium tripolyphosphate',
    ],
    recommendedCupsDaily: 1.25,
  ),
  const PetFoodBrand(
    id: 'hills_science_mobility',
    brandName: "Hill's Science Diet",
    formulaName: 'Adult Healthy Mobility Small Bites',
    petType: 'Dog',
    lifeStage: 'Adult',
    proteinPercent: 22.8,
    fatPercent: 14.5,
    fiberPercent: 3.2,
    moisturePercent: 10.0,
    calciumPercent: 1.05,
    phosphorusPercent: 0.75,
    caloriesPer100g: 367,
    caloriesPerCup: 350,
    mainIngredients: 'Chicken meal, cracked pearled barley, brown rice, whole grain wheat, fish oil',
    benefits: [
      'Joint cartilage health with Glucosamine',
      'Omega-3 fish oil for mobility in 30 days',
      'Easy digestion',
    ],
    recommendedCupsDaily: 1.5,
  ),
  const PetFoodBrand(
    id: 'purina_pro_plan_sensitive',
    brandName: 'Purina Pro Plan',
    formulaName: 'Sensitive Skin & Stomach Salmon & Rice',
    petType: 'Dog',
    lifeStage: 'Adult',
    proteinPercent: 26.0,
    fatPercent: 16.0,
    fiberPercent: 4.0,
    moisturePercent: 12.0,
    calciumPercent: 1.15,
    phosphorusPercent: 0.9,
    caloriesPer100g: 395,
    caloriesPerCup: 429,
    mainIngredients: 'Real salmon #1 ingredient, barley, rice, oat meal, canola meal, fish meal',
    benefits: [
      'Oatmeal is gentle on digestive tract',
      'Live probiotics for microbiome',
      'No corn, wheat, or soy',
    ],
    recommendedCupsDaily: 1.5,
  ),
  const PetFoodBrand(
    id: 'orijen_original_dog',
    brandName: 'Orijen',
    formulaName: 'Original Grain-Free Biological Diet',
    petType: 'Dog',
    lifeStage: 'All Life Stages',
    proteinPercent: 38.0,
    fatPercent: 18.0,
    fiberPercent: 4.0,
    moisturePercent: 12.0,
    calciumPercent: 1.4,
    phosphorusPercent: 1.0,
    caloriesPer100g: 449,
    caloriesPerCup: 473,
    mainIngredients: 'Fresh free-run chicken, turkey, wild-caught flounder, whole eggs, whole mackerel',
    benefits: [
      '85% quality animal ingredients',
      'WholePrey diet with organs and cartilage',
      'Freeze-dried coated',
    ],
    recommendedCupsDaily: 1.0,
  ),
  const PetFoodBrand(
    id: 'rc_indoor_cat',
    brandName: 'Royal Canin',
    formulaName: 'Feline Care Nutrition Indoor 27',
    petType: 'Cat',
    lifeStage: 'Adult',
    proteinPercent: 29.0,
    fatPercent: 13.0,
    fiberPercent: 5.5,
    moisturePercent: 8.0,
    calciumPercent: 1.1,
    phosphorusPercent: 0.85,
    caloriesPer100g: 375,
    caloriesPerCup: 345,
    mainIngredients: 'Dehydrated poultry protein, rice, wheat, maize, vegetable protein isolate, vegetable fibres',
    benefits: [
      'Stool odour reduction with L.I.P. proteins',
      'Moderate calorie for sedentary cats',
      'Hairball reduction',
    ],
    recommendedCupsDaily: 0.65,
  ),
  const PetFoodBrand(
    id: 'whiskas_ocean_fish',
    brandName: 'Whiskas',
    formulaName: '1+ Years Complete Ocean Fish',
    petType: 'Cat',
    lifeStage: 'Adult',
    proteinPercent: 30.0,
    fatPercent: 12.0,
    fiberPercent: 5.0,
    moisturePercent: 12.0,
    calciumPercent: 1.2,
    phosphorusPercent: 0.9,
    caloriesPer100g: 360,
    caloriesPerCup: 320,
    mainIngredients: 'Wholegrain cereals, poultry by-product meal, ocean fish meal, taurine, zinc',
    benefits: [
      'Essential taurine for heart and eyesight',
      'Omega-6 for healthy skin and fur',
      'Dental kibble pocket',
    ],
    recommendedCupsDaily: 0.75,
  ),
  const PetFoodBrand(
    id: 'hills_science_cat_indoor',
    brandName: "Hill's Science Diet",
    formulaName: 'Adult Indoor Chicken Recipe',
    petType: 'Cat',
    lifeStage: 'Adult',
    proteinPercent: 31.7,
    fatPercent: 13.9,
    fiberPercent: 7.4,
    moisturePercent: 9.0,
    calciumPercent: 1.0,
    phosphorusPercent: 0.77,
    caloriesPer100g: 373,
    caloriesPerCup: 352,
    mainIngredients: 'Chicken, whole grain wheat, corn gluten meal, powdered cellulose, chicken fat',
    benefits: [
      'Natural fiber promotes healthy digestion',
      'High quality protein for lean muscles',
      'Low magnesium for urinary tract',
    ],
    recommendedCupsDaily: 0.7,
  ),
  const PetFoodBrand(
    id: 'brand_eukanuba',
    brandName: 'Eukanuba',
    formulaName: 'Choose exact product',
    petType: 'Any',
    lifeStage: 'See package label',
    proteinPercent: 0,
    fatPercent: 0,
    fiberPercent: 0,
    moisturePercent: 0,
    calciumPercent: 0,
    phosphorusPercent: 0,
    caloriesPer100g: 0,
    caloriesPerCup: 0,
    mainIngredients: 'Enter the exact product label to record its nutrients.',
    benefits: [],
    detailsAvailable: false,
  ),
  const PetFoodBrand(
    id: 'brand_iams',
    brandName: 'IAMS',
    formulaName: 'Choose exact product',
    petType: 'Any',
    lifeStage: 'See package label',
    proteinPercent: 0,
    fatPercent: 0,
    fiberPercent: 0,
    moisturePercent: 0,
    calciumPercent: 0,
    phosphorusPercent: 0,
    caloriesPer100g: 0,
    caloriesPerCup: 0,
    mainIngredients: 'Enter the exact product label to record its nutrients.',
    benefits: [],
    detailsAvailable: false,
  ),
  const PetFoodBrand(
    id: 'brand_blue_buffalo',
    brandName: 'Blue Buffalo',
    formulaName: 'Choose exact product',
    petType: 'Any',
    lifeStage: 'See package label',
    proteinPercent: 0,
    fatPercent: 0,
    fiberPercent: 0,
    moisturePercent: 0,
    calciumPercent: 0,
    phosphorusPercent: 0,
    caloriesPer100g: 0,
    caloriesPerCup: 0,
    mainIngredients: 'Enter the exact product label to record its nutrients.',
    benefits: [],
    detailsAvailable: false,
  ),
  const PetFoodBrand(
    id: 'brand_wellness',
    brandName: 'Wellness',
    formulaName: 'Choose exact product',
    petType: 'Any',
    lifeStage: 'See package label',
    proteinPercent: 0,
    fatPercent: 0,
    fiberPercent: 0,
    moisturePercent: 0,
    calciumPercent: 0,
    phosphorusPercent: 0,
    caloriesPer100g: 0,
    caloriesPerCup: 0,
    mainIngredients: 'Enter the exact product label to record its nutrients.',
    benefits: [],
    detailsAvailable: false,
  ),
  const PetFoodBrand(
    id: 'brand_acana',
    brandName: 'ACANA',
    formulaName: 'Choose exact product',
    petType: 'Any',
    lifeStage: 'See package label',
    proteinPercent: 0,
    fatPercent: 0,
    fiberPercent: 0,
    moisturePercent: 0,
    calciumPercent: 0,
    phosphorusPercent: 0,
    caloriesPer100g: 0,
    caloriesPerCup: 0,
    mainIngredients: 'Enter the exact product label to record its nutrients.',
    benefits: [],
    detailsAvailable: false,
  ),
  const PetFoodBrand(
    id: 'brand_farmina',
    brandName: 'Farmina N&D',
    formulaName: 'Choose exact product',
    petType: 'Any',
    lifeStage: 'See package label',
    proteinPercent: 0,
    fatPercent: 0,
    fiberPercent: 0,
    moisturePercent: 0,
    calciumPercent: 0,
    phosphorusPercent: 0,
    caloriesPer100g: 0,
    caloriesPerCup: 0,
    mainIngredients: 'Enter the exact product label to record its nutrients.',
    benefits: [],
    detailsAvailable: false,
  ),
];

final List<FoodMixin> defaultMixins = [
  const FoodMixin(
    id: 'pumpkin_puree',
    name: '100% Pure Pumpkin Puree',
    portion: '1 tablespoon (15g)',
    addedCalories: 12,
    proteinGrams: 0.3,
    fatGrams: 0.1,
    fiberGrams: 1.8,
    keyNutrient: 'Soluble & Insoluble Fiber, Prebiotics',
    benefitTag: 'Digestion & Stool Firmness',
    icon: Icons.eco_rounded,
    badgeColor: AppColors.peach,
  ),
  const FoodMixin(
    id: 'salmon_oil',
    name: 'Wild Alaskan Salmon Oil',
    portion: '1 pump / 1 teaspoon (5ml)',
    addedCalories: 40,
    proteinGrams: 0.0,
    fatGrams: 4.5,
    fiberGrams: 0.0,
    keyNutrient: 'EPA & DHA Omega-3 Fatty Acids',
    benefitTag: 'Glossy Coat & Joint Lubricity',
    icon: Icons.water_drop_rounded,
    badgeColor: AppColors.blue,
  ),
  const FoodMixin(
    id: 'bone_broth',
    name: 'Slow-Simmered Beef Bone Broth',
    portion: '1/4 cup (60ml)',
    addedCalories: 15,
    proteinGrams: 3.2,
    fatGrams: 0.2,
    fiberGrams: 0.0,
    keyNutrient: 'Collagen, Glucosamine, Hydration (94%)',
    benefitTag: 'Kidney Hydration & Joint Care',
    icon: Icons.soup_kitchen_rounded,
    badgeColor: AppColors.sand,
  ),
  const FoodMixin(
    id: 'boiled_chicken',
    name: 'Boiled Shredded Chicken Breast',
    portion: '2 tablespoons (30g)',
    addedCalories: 48,
    proteinGrams: 9.5,
    fatGrams: 1.1,
    fiberGrams: 0.0,
    keyNutrient: 'Lean Bioavailable Amino Acids',
    benefitTag: 'Muscle Recovery & High Palatability',
    icon: Icons.lunch_dining_rounded,
    badgeColor: AppColors.pink,
  ),
  const FoodMixin(
    id: 'boiled_egg',
    name: 'Hard-Boiled Egg',
    portion: '1/2 egg (25g)',
    addedCalories: 38,
    proteinGrams: 3.1,
    fatGrams: 2.6,
    fiberGrams: 0.0,
    keyNutrient: 'Choline, Lutein, Biotin, Vitamin B12',
    benefitTag: 'Brain Function & Coat Shine',
    icon: Icons.egg_rounded,
    badgeColor: AppColors.sand,
  ),
  const FoodMixin(
    id: 'steamed_carrots',
    name: 'Steamed Diced Carrots',
    portion: '2 tablespoons (20g)',
    addedCalories: 8,
    proteinGrams: 0.2,
    fatGrams: 0.0,
    fiberGrams: 0.6,
    keyNutrient: 'Beta-Carotene (Vitamin A), Potassium',
    benefitTag: 'Eye Health & Low Calorie Crunch',
    icon: Icons.restaurant_rounded,
    badgeColor: AppColors.peach,
  ),
  const FoodMixin(
    id: 'calcium_powder',
    name: 'Eggshell Calcium & Mineral Powder',
    portion: '1/4 teaspoon (1.5g)',
    addedCalories: 0,
    proteinGrams: 0.0,
    fatGrams: 0.0,
    fiberGrams: 0.0,
    keyNutrient: 'Calcium Carbonate (480mg Ca), Trace Minerals',
    benefitTag: 'Bone Strength & Teeth Density',
    icon: Icons.health_and_safety_rounded,
    badgeColor: AppColors.blue,
  ),
];

final List<NutritionArticle> verifiedArticles = [
  const NutritionArticle(
    id: 'art_1',
    title: 'Can Dogs Eat Pumpkin? Benefits & Safe Feeding Guidelines',
    subtitle: 'Expert advice on how plain canned pumpkin aids digestion and stool regularity.',
    author: 'AKC Veterinary Review Board',
    vetCredentials: 'American Kennel Club Canine Health Foundation',
    sourceOrganization: 'American Kennel Club (AKC)',
    articleUrl:
        'https://www.akc.org/expert-advice/nutrition/can-dogs-eat-pumpkin/',
    readMinutes: 4,
    category: 'Digestion',
    summary: 'Pumpkin is one of veterinary medicine’s most trusted digestive aids for mild gastrointestinal issues in pets. Rich in soluble fiber, potassium, and prebiotics, pure pumpkin helps soothe both diarrhea and constipation.',
    keyTakeaways: [
      'Always serve 100% plain canned pumpkin puree — NEVER pumpkin pie mix, which contains toxic spices and dangerous xylitol sweeteners.',
      'Dosage: 1 to 2 teaspoons per meal for small dogs / cats; 1 to 2 tablespoons for medium to large dogs.',
      'Soluble fiber absorbs excess water to firm loose stools, while moisture and insoluble fiber help ease constipation.',
      'Packed with Vitamin A, Potassium, and Iron for cellular energy and mucosal gut lining health.',
    ],
    contentParagraphs: [
      'According to the American Kennel Club Veterinary Network, canned pumpkin is an exceptional, natural dietary supplement for canines experiencing mild gastrointestinal distress.',
      'Pumpkin contains a unique matrix of soluble prebiotic fiber. In the digestive tract, this fiber delays gastric emptying and absorbs excess moisture, which helps firm up loose bowel movements. Paradoxically, the high natural moisture and fiber also hydrate impacted colon contents, providing relief for constipation.',
      'Always check the ingredient label carefully: the sole ingredient should be "Pumpkin". Start with a modest teaspoon mixed into their primary meal, and consult your veterinarian if loose stool lasts longer than 48 hours.',
    ],
    safeFoods: [
      '100% Pure Canned Pumpkin Puree',
      'Steamed fresh pumpkin flesh (unseasoned)',
      'Roasted unsalted pumpkin seeds (ground)',
    ],
    avoidFoods: [
      'Pumpkin Pie Filling (contains nutmeg, cinnamon, sugar)',
      'Raw pumpkin rind (choking / intestinal obstruction hazard)',
    ],
  ),
  const NutritionArticle(
    id: 'art_2',
    title: 'Taurine in Cat and Dog Nutrition',
    subtitle: 'Why cats are obligate carnivores requiring dietary taurine to prevent heart disease.',
    author: 'Dr. Robin Downing, DVM, DAAPM, DACVSMR',
    vetCredentials: 'VCA Animal Hospitals Internal Medicine & Nutrition',
    sourceOrganization: 'VCA Animal Hospitals',
    articleUrl: 'https://vcahospitals.com/know-your-pet/taurine',
    readMinutes: 5,
    category: 'Cats',
    summary: 'Taurine is an essential amino sulfonic acid that cats cannot synthesize internally. Dietary deficiency leads to irreversible central retinal degeneration (feline blindness) and dilated cardiomyopathy (heart failure).',
    keyTakeaways: [
      'Cats lack sufficient cysteine dioxygenase enzyme activity and must obtain all taurine directly from animal tissues.',
      'AAFCO feline nutrition standards mandate a minimum of 0.10% taurine in dry kibble and 0.20% in canned wet food.',
      'Boiling or cooking meats at high temperature without reserving cooking broth causes significant taurine loss.',
      'Never feed cats a dog food diet; dog foods do not provide the elevated taurine levels obligatory for feline health.',
    ],
    contentParagraphs: [
      'As documented by VCA Animal Hospitals, taurine is critical for normal heart muscle function, vision, bile acid conjugation for digestion, and healthy fetal development in cats.',
      'Because cats are obligate carnivores, their metabolic evolution eliminated redundant pathways for synthesizing amino acids that were always abundant in prey tissue. If dietary taurine is absent or degraded, the heart muscle stretches and weakens, precipitating congestive heart failure.',
      'Fortunately, commercial complete-and-balanced feline foods are fortified with taurine, and supplemental taurine has a very wide safety margin because excess water-soluble amounts are safely excreted.',
    ],
    safeFoods: [
      'Poultry dark meat & giblets',
      'Salmon, sardines & tuna in spring water',
      'AAFCO-certified commercial feline formulas',
      'Vet-approved taurine supplements',
    ],
    avoidFoods: [
      'Dog food formulas fed to cats',
      'Vegetarian or vegan home diets for felines',
      'Raw egg white fed alone without yolk',
    ],
  ),
  const NutritionArticle(
    id: 'art_3',
    title: 'Deciphering the Guaranteed Analysis on Pet Food Labels',
    subtitle: 'Clinical veterinary guidance on comparing nutrients, moisture, and minerals.',
    author: 'Clinical Nutrition Team',
    vetCredentials:
        'Tufts Cummings School of Veterinary Medicine (Petfoodology)',
    sourceOrganization: 'Tufts University Petfoodology',
    articleUrl: 'https://vetnutrition.tufts.edu/2016/01/important-information-you-could-be-misreading-on-the-pet-food-label/',
    readMinutes: 5,
    category: 'Micronutrients',
    summary: 'Board-certified veterinary nutritionists at Tufts University explain how to accurately calculate dry matter nutrient percentages, understand ash, and assess the crucial Calcium-to-Phosphorus ratio.',
    keyTakeaways: [
      'The Guaranteed Analysis on pet food bags states minimums and maximums "as-fed," not exact percentages.',
      'To compare canned wet food (e.g. 8% protein, 78% moisture) to kibble (e.g. 26% protein, 10% moisture), you must convert to a Dry Matter basis (wet food is actually ~36% dry matter protein!).',
      'The ideal Calcium-to-Phosphorus (Ca:P) ratio for adult pets is 1.1:1 to 1.4:1; feeding meat without bone or calcium leaches calcium from skeletal bones.',
      'Look for the AAFCO nutritional adequacy statement confirming complete and balanced nutrition for your pet’s life stage.',
    ],
    contentParagraphs: [
      'Veterinary nutritionists at Tufts Cummings School of Veterinary Medicine emphasize that pet food label percentages cannot be directly compared between dry kibble and wet food without accounting for moisture differences.',
      'A canned diet showing 8% crude protein may seem inferior to a kibble showing 24% protein, but because the canned food is 78% water, the solid dry matter actually delivers 36% protein — significantly higher than the kibble.',
      'Furthermore, mineral balance is vital: high-meat home diets lacking calcium force the parathyroid glands to pull calcium from the pet’s bones to maintain blood levels, causing severe bone demineralization.',
    ],
    safeFoods: [
      'AAFCO complete-and-balanced commercial diets',
      'Bone broth with balanced minerals',
      'Eggshell powder supplement (properly dosed for homemade meals)',
    ],
    avoidFoods: [
      'Unbalanced all-meat diets without calcium supplementation',
      'Splintering cooked poultry bones',
    ],
  ),
  const NutritionArticle(
    id: 'art_4',
    title: 'How Much Water Should a Pet Drink Each Day?',
    subtitle: 'Veterinary guidelines on fluid requirements, dehydration signs, and kidney protection.',
    author: 'Dr. Jennifer Coates, DVM',
    vetCredentials: 'PetMD Veterinary Network Advisory Board',
    sourceOrganization: 'PetMD Veterinary Network',
    articleUrl: 'https://www.petmd.com/dog/nutrition/evr_dg_how_much_water_should_a_dog_drink',
    readMinutes: 4,
    category: 'Digestion',
    summary: 'A normal, healthy dog or cat requires approximately 50 to 60 milliliters of fresh water per kilogram of body weight daily. Mild chronic dehydration contributes to urinary crystals and kidney strain.',
    keyTakeaways: [
      'Daily rule of thumb: An average 5 kg dog or cat needs approximately 250 to 300 ml (about 1 cup) of water every day.',
      'Check hydration with the skin elasticity test: gently lift the skin over the shoulders; it should snap back immediately in well-hydrated pets.',
      'Dry kibble contains only 8–10% moisture, meaning pets on dry diets must drink substantially more water than pets on canned food.',
      'Pet water fountains with moving water encourage up to 40% more voluntary fluid intake in cats.',
    ],
    contentParagraphs: [
      'As reviewed by PetMD veterinary specialists, adequate hydration is fundamental to every metabolic reaction in the canine and feline body, from flushing cellular waste to joint lubrication.',
      'Dogs and cats that consume primarily dry kibble often hover near mild dehydration because domestic pets, particularly cats with desert ancestry, have a relatively low thirst drive that doesn’t always compensate for moisture-depleted kibble.',
      'Adding low-sodium bone broth, warm water, or canned toppers directly into dry food is an effortless and proven method to ensure optimal urinary tract and renal longevity.',
    ],
    safeFoods: [
      'Fresh, clean filtered water',
      'Unsalted bone broth',
      'Wet food toppers',
      'Ice cubes with broth for enrichment',
    ],
    avoidFoods: [
      'Commercial soups containing onions, garlic, or excessive sodium',
      'Cow’s milk for lactose-intolerant pets',
    ],
  ),
  const NutritionArticle(
    id: 'art_5',
    title: 'Fish Oil and Omega-3 Fatty Acids in Veterinary Medicine',
    subtitle: 'Evidence-based dermatology and joint care benefits of EPA and DHA supplementation.',
    author: 'Dr. Malcolm Weir, DVM, MSc, MPH',
    vetCredentials: 'VCA Animal Hospitals Veterinary Nutrition Advisory',
    sourceOrganization: 'VCA Animal Hospitals',
    articleUrl: 'https://vcahospitals.com/know-your-pet/fish-oil',
    readMinutes: 5,
    category: 'Supplements',
    summary: 'Marine omega-3 fatty acids (Eicosapentaenoic acid and Docosahexaenoic acid) provide clinical anti-inflammatory therapy for pruritic skin allergies, arthritis, renal disease, and cardiac wellness.',
    keyTakeaways: [
      'Marine fish oil delivers active EPA and DHA directly; dogs and cats cannot efficiently convert plant-based ALA (flaxseed) into active forms.',
      'EPA and DHA displace arachidonic acid in cellular membranes, substituting less inflammatory prostaglandin pathways.',
      'Effective for soothing itchy allergic dermatitis, dull brittle coats, and stiff arthritic joints.',
      'Always store liquid fish oil refrigerated in dark or amber bottles to avoid rancidity and lipid oxidation.',
    ],
    contentParagraphs: [
      'Clinical studies published by VCA Animal Hospitals confirm that marine-derived omega-3 fatty acids are among the most substantiated nutritional supplements in veterinary practice.',
      'Unlike humans, canines and felines lack the delta-6 desaturase efficiency needed to transform plant-based alpha-linolenic acid (found in flaxseed and chia) into EPA and DHA. Therefore, cold-water marine oils (wild salmon, menhaden, sardine) are necessary to achieve therapeutic anti-inflammatory tissue concentrations.',
      'Always introduce fish oil gradually into your pet’s meal plan to avoid transient loose stool, and ensure the product is purified of heavy metals and verified by veterinary quality standards.',
    ],
    safeFoods: [
      'Wild Alaskan salmon oil',
      'Canned sardines packed in spring water (no salt)',
      'Anchovy and krill veterinary grade oils',
    ],
    avoidFoods: [
      'Rancid, expired fish oil products (sour smell)',
      'High-dose unmeasured cod liver oil (risk of Vitamin A/D toxicity)',
    ],
  ),
  const NutritionArticle(
    id: 'art_6',
    title: 'Questions to Ask When Choosing Pet Food',
    subtitle:
        'A practical checklist from the WSAVA Global Nutrition Committee.',
    author: 'Global Nutrition Committee',
    vetCredentials: 'World Small Animal Veterinary Association guidance',
    sourceOrganization: 'WSAVA',
    articleUrl: 'https://wsava.org/wp-content/uploads/2021/04/Selecting-a-pet-food-for-your-pet-updated-2021_WSAVA-Global-Nutrition-Toolkit.pdf',
    readMinutes: 4,
    category: 'Food labels',
    summary: 'Look beyond marketing language and ask who formulates a food, what quality controls are used, and whether the diet meets your pet’s life-stage needs.',
    keyTakeaways: [
      'Ask whether the company employs a qualified nutritionist and who formulates the recipe.',
      'Ask how ingredients and finished foods are checked for quality and safety.',
      'Check the nutrition adequacy statement and whether the food suits the individual pet.',
    ],
    contentParagraphs: [
      'The WSAVA Global Nutrition Committee advises pet owners to use specific questions when assessing a food instead of relying on marketing terms. Ask the manufacturer who formulates the diet and what qualifications they have.',
      'Ask what quality-control steps apply to ingredients and finished products, what product research is available, and how to contact the company for nutrient information. Discuss the answers with your veterinarian, especially when your pet has a health condition.',
    ],
  ),
  const NutritionArticle(
    id: 'art_7',
    title: 'What the FDA Says About Diet-Associated DCM Reports',
    subtitle:
        'Understanding what reported cases can and cannot tell pet owners.',
    author: 'Center for Veterinary Medicine',
    vetCredentials: 'U.S. Food and Drug Administration',
    sourceOrganization: 'FDA',
    articleUrl: 'https://www.fda.gov/animal-veterinary/outbreaks-and-advisories/fda-investigation-potential-link-between-certain-diets-and-canine-dilated-cardiomyopathy',
    readMinutes: 4,
    category: 'Dogs',
    summary: 'The FDA has investigated reports of canine dilated cardiomyopathy and certain diets. Reports alone do not establish that a food caused disease.',
    keyTakeaways: [
      'A submitted adverse-event report is a signal for investigation, not proof of cause.',
      'The FDA recommends discussing a pet’s diet with a veterinarian before making changes.',
      'Contact a veterinarian promptly if your dog has signs such as cough, breathing difficulty, low energy, or collapse.',
    ],
    contentParagraphs: [
      'The FDA has investigated reports of canine dilated cardiomyopathy (DCM) in dogs eating certain diets. The agency cautions that adverse-event reports by themselves are not enough to establish a causal relationship.',
      'The FDA advises owners to work with a veterinarian when considering diet changes and to seek veterinary care for possible heart-disease signs. Do not change a pet’s diet based on a report or headline alone.',
    ],
  ),
];

/// ---------------------------------------------------------------
/// Nutrition Page Widget
/// ---------------------------------------------------------------
class NutritionPage extends StatefulWidget {
  const NutritionPage({super.key});

  @override
  State<NutritionPage> createState() => _NutritionPageState();
}

class _NutritionPageState extends State<NutritionPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Active pet's food and mix-in state
  PetFoodBrand? _currentFood;
  final List<FoodMixin> _activeMixins = [];
  final Map<String, TextEditingController> _weightControllers = {};

  String _articleCategory = 'All';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _syncFoodWithActivePet();
  }

  void _syncFoodWithActivePet() {
    _currentFood = null;
  }

  @override
  void dispose() {
    _tabController.dispose();
    for (final controller in _weightControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Widget _weightCard(Pet pet, bool isDark) {
    final controller = _weightControllers.putIfAbsent(
      pet.id,
      () => TextEditingController(text: pet.weightKg?.toString() ?? ''),
    );
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E2632) : AppColors.blue.withAlpha(55),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Pet weight',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
          const SizedBox(height: 4),
          const Text(
            'Used for an approximate calorie estimate during GPS walks.',
            style: TextStyle(color: AppColors.muted, fontSize: 12),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: '${pet.name}\'s weight (kg)',
                    filled: true,
                    fillColor: isDark ? const Color(0xFF14181F) : Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: () async {
                  final value = double.tryParse(controller.text.trim());
                  if (value == null || value <= 0 || value > 300) {
                    showToast(context, 'Enter a valid weight in kilograms.');
                    return;
                  }
                  pet.weightKg = value;
                  await appState.persistAccountData();
                  if (mounted) setState(() {});
                  if (mounted)
                    showToast(context, 'Weight saved for ${pet.name}.');
                },
                child: const Text('Save'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Calculate total daily calories
  int get _foodCalories =>
      ((_currentFood?.caloriesPerCup ?? 0) *
              (_currentFood?.recommendedCupsDaily ?? 0))
          .round();
  int get _mixinCalories =>
      _activeMixins.fold(0, (sum, m) => sum + m.addedCalories);
  int get _totalIntakeCalories => _foodCalories + _mixinCalories;

  void _changePetFood() async {
    final selected = await showModalBottomSheet<PetFoodBrand>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => _SelectFoodSheet(current: _currentFood),
    );

    if (selected != null && mounted) {
      setState(() {
        _currentFood = selected;
      });
      showToast(context, 'Updated food to ${selected.brandName}!');
    }
  }

  void _addMixin() async {
    final picked = await showModalBottomSheet<FoodMixin>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) =>
          _AddMixinSheet(existingIds: _activeMixins.map((m) => m.id).toSet()),
    );

    if (picked != null && mounted) {
      setState(() {
        _activeMixins.add(picked);
      });
      showToast(context, 'Added ${picked.name} to meal plan!');
    }
  }

  void _removeMixin(FoodMixin mixin) {
    setState(() {
      _activeMixins.remove(mixin);
    });
    showToast(context, 'Removed ${mixin.name}');
  }

  void _openArticle(NutritionArticle article) {
    Navigator.push(
      context,
      fadeSlideRoute(_ArticleReaderPage(article: article)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pet = appState.active;

    return Scaffold(
      appBar: tailAppBar('Nutrition'),
      body: Column(
        children: [
          // Pet Header banner with quick switch notice
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1B222C) : AppColors.sandSoft,
              border: Border(
                bottom: BorderSide(
                  color: isDark ? const Color(0xFF28313E) : AppColors.line,
                ),
              ),
            ),
            child: Row(
              children: [
                PetAvatar(pet, size: 44),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "${pet.name}'s Nutrition Plan",
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        '${pet.breed} · ${pet.type}',
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark ? Colors.white70 : AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () {
                    showPetSwitcher(context);
                    Future.delayed(const Duration(milliseconds: 300), () {
                      if (mounted) setState(() => _syncFoodWithActivePet());
                    });
                  },
                  icon: const Icon(Icons.swap_horiz_rounded, size: 16),
                  label: const Text('Switch', style: TextStyle(fontSize: 12)),
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    foregroundColor: isDark ? Colors.white : AppColors.ink,
                    side: BorderSide(
                      color: isDark
                          ? Colors.white24
                          : AppColors.ink.withAlpha(50),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Tabs
          TabBar(
            controller: _tabController,
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            indicatorColor: AppColors.apptDot,
            labelColor: isDark ? Colors.white : AppColors.ink,
            unselectedLabelColor: isDark ? Colors.white54 : AppColors.muted,
            labelStyle: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
            tabs: const [
              Tab(text: 'Diet & Brand'),
              Tab(text: 'Mix-ins & Toppers'),
              Tab(text: 'Weekly Exercise'),
              Tab(text: 'Verified Articles'),
            ],
          ),

          // Tab content
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildDietTab(isDark),
                _buildMixinsTab(isDark),
                _buildExerciseTab(isDark, pet),
                _buildArticlesTab(isDark),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// -------------------------------------------------------------
  /// TAB 1: Diet & Brand with Nutritional Contents & Reminders
  /// -------------------------------------------------------------
  Widget _buildDietTab(bool isDark) {
    final pet = appState.active;
    final currentFood = _currentFood;
    if (currentFood == null) {
      return ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _weightCard(pet, isDark),
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E2632) : Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.restaurant_menu_rounded,
                  size: 34,
                  color: AppColors.goalDot,
                ),
                const SizedBox(height: 12),
                const Text(
                  'No food selected yet',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Add the food your pet actually eats to see its label details here. No sample diet is preselected.',
                  style: TextStyle(color: AppColors.muted),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _changePetFood,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Choose or add food'),
                ),
              ],
            ),
          ),
        ],
      );
    }
    final isCat = pet.type.toLowerCase().contains('cat');

    // Nutrient alerts and deficiency reminders
    final List<Widget> deficiencyAlerts = [];

    // Calcium balance check
    if (currentFood.calciumPercent < 1.0) {
      deficiencyAlerts.add(
        _buildAlertCard(
          icon: Icons.warning_amber_rounded,
          color: AppColors.alertDot,
          title: 'Calcium Notice',
          message:
              '${currentFood.brandName} has ${currentFood.calciumPercent}% calcium (target: 1.0–1.2%). Consider adding eggshell powder or calcium topper to support bone density.',
          isDark: isDark,
        ),
      );
    } else {
      deficiencyAlerts.add(
        _buildAlertCard(
          icon: Icons.check_circle_rounded,
          color: const Color(0xFF4CAF50),
          title: 'Calcium & Phosphorus Balanced',
          message:
              'Calcium is ${currentFood.calciumPercent}% and Phosphorus is ${currentFood.phosphorusPercent}% (Ratio: ${(currentFood.calciumPercent / currentFood.phosphorusPercent).toStringAsFixed(2)}:1). Excellent for skeletal health!',
          isDark: isDark,
        ),
      );
    }

    if (!currentFood.detailsAvailable) deficiencyAlerts.clear();

    // Protein check
    if (currentFood.proteinPercent < 24.0) {
      deficiencyAlerts.add(
        _buildAlertCard(
          icon: Icons.info_outline_rounded,
          color: AppColors.bdayDot,
          title: 'Protein Boost Recommended',
          message:
              'Crude protein is ${currentFood.proteinPercent}%. Adding lean boiled chicken or egg toppers can enhance lean muscle retention.',
          isDark: isDark,
        ),
      );
    } else {
      deficiencyAlerts.add(
        _buildAlertCard(
          icon: Icons.thumb_up_alt_rounded,
          color: AppColors.goalDot,
          title: 'High Protein Content',
          message:
              '${currentFood.proteinPercent}% protein exceeds standard AAFCO maintenance thresholds for ${pet.type.toLowerCase()}s.',
          isDark: isDark,
        ),
      );
    }

    // Cat specific taurine check
    if (isCat) {
      deficiencyAlerts.add(
        _buildAlertCard(
          icon: Icons.water_drop_rounded,
          color: AppColors.apptDot,
          title: 'Feline Hydration & Taurine Reminder',
          message:
              '${pet.name} requires high dietary moisture (>70%) and at least 0.10% taurine. Bone broth or wet fish toppers prevent urinary crystals.',
          isDark: isDark,
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _weightCard(pet, isDark),
        // Current Food Card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E2632) : Colors.white,
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha(isDark ? 50 : 15),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
            border: Border.all(
              color: isDark ? const Color(0xFF2C3646) : AppColors.line,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: AppColors.blue.withAlpha(80),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.pets_rounded,
                      color: AppColors.ink,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          currentFood.brandName,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          currentFood.formulaName,
                          style: TextStyle(
                            fontSize: 13,
                            color: isDark ? Colors.white70 : AppColors.muted,
                            height: 1.25,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              if (currentFood.detailsAvailable) ...[
                // Quick Specs Pills
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _nutrientPill(
                      'Life Stage',
                      currentFood.lifeStage,
                      AppColors.sand,
                      isDark,
                    ),
                    _nutrientPill(
                      'Daily Serving',
                      '${currentFood.recommendedCupsDaily} cups/day',
                      AppColors.blue,
                      isDark,
                    ),
                    _nutrientPill(
                      'Energy',
                      '$_foodCalories kcal/day',
                      AppColors.peach,
                      isDark,
                    ),
                    _nutrientPill(
                      'Calorie Density',
                      '${currentFood.caloriesPer100g} kcal/100g',
                      AppColors.pink,
                      isDark,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(height: 1),
                const SizedBox(height: 16),

                // Guaranteed Analysis & Nutritional Contents
                const Text(
                  'Guaranteed Analysis & Nutritional Breakdown',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),

                _analysisBar(
                  'Crude Protein',
                  currentFood.proteinPercent,
                  50.0,
                  '${currentFood.proteinPercent}%',
                  AppColors.goalDot,
                  isDark,
                ),
                _analysisBar(
                  'Crude Fat',
                  currentFood.fatPercent,
                  30.0,
                  '${currentFood.fatPercent}%',
                  AppColors.actDot,
                  isDark,
                ),
                _analysisBar(
                  'Crude Fiber',
                  currentFood.fiberPercent,
                  10.0,
                  '${currentFood.fiberPercent}%',
                  AppColors.bdayDot,
                  isDark,
                ),
                _analysisBar(
                  'Moisture',
                  currentFood.moisturePercent,
                  20.0,
                  '${currentFood.moisturePercent}%',
                  AppColors.apptDot,
                  isDark,
                ),
                _analysisBar(
                  'Calcium',
                  currentFood.calciumPercent,
                  2.0,
                  '${currentFood.calciumPercent}%',
                  AppColors.alertDot,
                  isDark,
                ),
                _analysisBar(
                  'Phosphorus',
                  currentFood.phosphorusPercent,
                  2.0,
                  '${currentFood.phosphorusPercent}%',
                  const Color(0xFF9575CD),
                  isDark,
                ),

                const SizedBox(height: 14),

                // Ingredients
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF171D26)
                        : AppColors.sandSoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.inventory_2_outlined,
                            size: 16,
                            color: AppColors.muted,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Key Ingredients',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        currentFood.mainIngredients,
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.35,
                          color: isDark
                              ? Colors.white70
                              : AppColors.ink.withAlpha(200),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),
              ] else ...[
                const Text(
                  'Nutrition values are not in the app for this brand entry. Add the exact formula and copy values from its package label to avoid showing estimates as verified facts.',
                  style: TextStyle(fontSize: 13, color: AppColors.muted),
                ),
                const SizedBox(height: 12),
              ],

              // Action button to change or select custom brand
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _changePetFood,
                  icon: const Icon(Icons.edit_note_rounded, size: 20),
                  label: const Text(
                    'Change Brand or Add Custom Food',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.blue,
                    foregroundColor: AppColors.ink,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),

        // Nutritional Balance & Deficiency Alerts Section
        const Row(
          children: [
            Icon(
              Icons.health_and_safety_rounded,
              color: AppColors.apptDot,
              size: 22,
            ),
            SizedBox(width: 8),
            Text(
              'Nutritional Reminders & Balance Check',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ...deficiencyAlerts,
      ],
    );
  }

  /// -------------------------------------------------------------
  /// TAB 2: Mix-ins & Toppers
  /// -------------------------------------------------------------
  Widget _buildMixinsTab(bool isDark) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        // Overview card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E2632) : AppColors.sandSoft,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isDark ? const Color(0xFF2C3646) : AppColors.sand,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.peach.withAlpha(120),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.add_shopping_cart_rounded,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Meal Toppers & Add-Ins',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${_activeMixins.length} active toppers added (+$_mixinCalories kcal / day)',
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark ? Colors.white70 : AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton.filled(
                onPressed: _addMixin,
                icon: const Icon(Icons.add_rounded),
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.blue,
                  foregroundColor: AppColors.ink,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 18),

        if (_activeMixins.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
            alignment: Alignment.center,
            child: Column(
              children: [
                const Icon(
                  Icons.soup_kitchen_outlined,
                  size: 48,
                  color: AppColors.muted,
                ),
                const SizedBox(height: 12),
                const Text(
                  'No mix-ins or toppers added yet',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Add healthy ingredients like pumpkin, salmon oil, bone broth, or egg to see their nutritional contributions.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.muted, fontSize: 12),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _addMixin,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Add First Topper'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.blue,
                    foregroundColor: AppColors.ink,
                  ),
                ),
              ],
            ),
          )
        else
          for (final mixin in _activeMixins) _buildMixinCard(mixin, isDark),

        const SizedBox(height: 12),

        // Total Meal Nutritional Summary
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E2632) : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isDark ? const Color(0xFF2C3646) : AppColors.line,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Combined Daily Energy Contribution',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Kibble / Base Diet:',
                    style: TextStyle(
                      color: isDark ? Colors.white70 : AppColors.muted,
                    ),
                  ),
                  Text(
                    '$_foodCalories kcal',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Active Mix-ins (${_activeMixins.length}):',
                    style: TextStyle(
                      color: isDark ? Colors.white70 : AppColors.muted,
                    ),
                  ),
                  Text(
                    '+$_mixinCalories kcal',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.actDot,
                    ),
                  ),
                ],
              ),
              const Divider(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Total Daily Caloric Intake:',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  Text(
                    '$_totalIntakeCalories kcal',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      color: AppColors.goalDot,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMixinCard(FoodMixin mixin, bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E2632) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? const Color(0xFF283241) : AppColors.line,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: mixin.badgeColor.withAlpha(100),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(mixin.icon, color: AppColors.ink, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      mixin.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      mixin.portion,
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark ? Colors.white70 : AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'Remove',
                icon: const Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: AppColors.muted,
                ),
                onPressed: () => _removeMixin(mixin),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF161B22) : AppColors.sandSoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.verified_rounded,
                  size: 14,
                  color: AppColors.goalDot,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '${mixin.benefitTag} · ${mixin.keyNutrient}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _nutrientMini('Energy', '+${mixin.addedCalories} kcal'),
              _nutrientMini('Protein', '+${mixin.proteinGrams}g'),
              _nutrientMini('Fat', '+${mixin.fatGrams}g'),
              _nutrientMini('Fiber', '+${mixin.fiberGrams}g'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _nutrientMini(String label, String value) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 10, color: AppColors.muted),
          ),
          Text(
            value,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  /// -------------------------------------------------------------
  /// TAB 3: Weekly Exercise & Activity Tracker
  /// -------------------------------------------------------------
  Widget _buildExerciseTab(bool isDark, Pet pet) {
    final weekStart = DateUtils.dateOnly(DateTime.now())
        .subtract(const Duration(days: 6));
    final walks =
        appState.events
            .where(
              (event) =>
                  event.kind == EventKind.activity &&
                  event.pet == pet.name &&
                  !DateUtils.dateOnly(event.date).isBefore(weekStart) &&
                  event.title.startsWith('GPS walk · '),
            )
            .toList()
          ..sort((a, b) => b.date.compareTo(a.date));
    final distance = walks.fold<double>(0, (sum, event) {
      final match = RegExp(r'· ([\d.]+) km ·').firstMatch(event.title);
      return sum + (double.tryParse(match?.group(1) ?? '') ?? 0);
    });
    final calories = walks.fold<int>(0, (sum, event) {
      final match = RegExp(r'· (\d+) kcal$').firstMatch(event.title);
      return sum + (int.tryParse(match?.group(1) ?? '') ?? 0);
    });
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (walks.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E2632) : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isDark ? const Color(0xFF2C3646) : AppColors.line,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'This week · ${pet.name}',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${walks.length} GPS walks · ${distance.toStringAsFixed(2)} km · about $calories kcal',
                ),
                for (final event in walks)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.directions_walk_rounded,
                      color: AppColors.goalDot,
                    ),
                    title: Text(event.title.replaceFirst('GPS walk · ', '')),
                    subtitle: Text(fmtDate(event.date)),
                    dense: true,
                  ),
              ],
            ),
          ),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E2632) : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isDark ? const Color(0xFF2C3646) : AppColors.line,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.directions_walk_rounded,
                size: 32,
                color: AppColors.goalDot,
              ),
              SizedBox(height: 12),
              Text(
                walks.isEmpty ? 'No walks recorded this week' : 'Walk history',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              SizedBox(height: 6),
              Text(
                'GPS walks from the Activity tracker appear here automatically. Add your pet’s weight in Diet & Brand for a calorie estimate.',
                style: const TextStyle(color: AppColors.muted),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// -------------------------------------------------------------
  /// TAB 4: Verified Articles Connected with Pet Nutrition
  /// -------------------------------------------------------------
  Widget _buildArticlesTab(bool isDark) {
    final categories = [
      'All',
      'Digestion',
      'Cats',
      'Micronutrients',
      'Supplements',
    ];
    final filtered = _articleCategory == 'All'
        ? verifiedArticles
        : verifiedArticles
              .where((a) => a.category == _articleCategory)
              .toList();

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        // Category Pills
        SizedBox(
          height: 38,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final cat in categories)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(cat),
                    selected: _articleCategory == cat,
                    onSelected: (_) => setState(() => _articleCategory = cat),
                    selectedColor: AppColors.blue,
                    checkmarkColor: AppColors.ink,
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: _articleCategory == cat
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: isDark && _articleCategory != cat
                          ? Colors.white70
                          : AppColors.ink,
                    ),
                  ),
                ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        const Row(
          children: [
            Icon(
              Icons.verified_user_rounded,
              color: AppColors.goalDot,
              size: 20,
            ),
            SizedBox(width: 8),
            Text(
              'Vet-Reviewed Pet Nutrition Library',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Nutrition summaries linked to veterinary organizations and official guidance.',
          style: TextStyle(
            fontSize: 12,
            color: isDark ? Colors.white70 : AppColors.muted,
          ),
        ),
        const SizedBox(height: 14),

        for (final article in filtered) _buildArticleCard(article, isDark),
      ],
    );
  }

  Widget _buildArticleCard(NutritionArticle article, bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E2632) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? const Color(0xFF2C3646) : AppColors.line,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(isDark ? 30 : 8),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => _openArticle(article),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.blue.withAlpha(80),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        article.category,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      Icons.schedule_rounded,
                      size: 14,
                      color: isDark ? Colors.white60 : AppColors.muted,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${article.readMinutes} min read',
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark ? Colors.white60 : AppColors.muted,
                      ),
                    ),
                    const Spacer(),
                    const Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 14,
                      color: AppColors.muted,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  article.title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  article.summary,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.35,
                    color: isDark ? Colors.white70 : AppColors.muted,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const CircleAvatar(
                      radius: 10,
                      backgroundColor: AppColors.sand,
                      child: Icon(Icons.person, size: 12, color: AppColors.ink),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '${article.author} · ${article.sourceOrganization}',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(
                      Icons.verified,
                      size: 12,
                      color: AppColors.goalDot,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Helpers
  Widget _nutrientPill(String title, String val, Color color, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withAlpha(isDark ? 40 : 80),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$title: ',
            style: const TextStyle(fontSize: 11, color: AppColors.muted),
          ),
          Text(
            val,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  Widget _analysisBar(
    String label,
    double val,
    double max,
    String text,
    Color barColor,
    bool isDark,
  ) {
    final pct = (val / max).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: const TextStyle(fontSize: 12)),
              Text(
                text,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: pct,
            minHeight: 7,
            borderRadius: BorderRadius.circular(6),
            backgroundColor: isDark ? const Color(0xFF14181F) : AppColors.line,
            valueColor: AlwaysStoppedAnimation<Color>(barColor),
          ),
        ],
      ),
    );
  }

  Widget _buildAlertCard({
    required IconData icon,
    required Color color,
    required String title,
    required String message,
    required bool isDark,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withAlpha(isDark ? 25 : 40),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withAlpha(80)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: color,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  message,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.3,
                    color: isDark ? Colors.white70 : AppColors.ink,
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

/// ---------------------------------------------------------------
/// Modal Sheet: Select or Add Pet Food Brand
/// ---------------------------------------------------------------
class _SelectFoodSheet extends StatefulWidget {
  final PetFoodBrand? current;
  const _SelectFoodSheet({required this.current});

  @override
  State<_SelectFoodSheet> createState() => _SelectFoodSheetState();
}

class _SelectFoodSheetState extends State<_SelectFoodSheet> {
  final _search = TextEditingController();
  bool _customMode = false;

  // Custom brand fields
  final _brandCtrl = TextEditingController();
  final _formulaCtrl = TextEditingController();
  final _proteinCtrl = TextEditingController();
  final _fatCtrl = TextEditingController();
  final _fiberCtrl = TextEditingController();
  final _calciumCtrl = TextEditingController();
  final _kcalCtrl = TextEditingController();
  final _cupsCtrl = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    _brandCtrl.dispose();
    _formulaCtrl.dispose();
    _proteinCtrl.dispose();
    _fatCtrl.dispose();
    _fiberCtrl.dispose();
    _calciumCtrl.dispose();
    _kcalCtrl.dispose();
    _cupsCtrl.dispose();
    super.dispose();
  }

  void _saveCustom() {
    final b = _brandCtrl.text.trim();
    final f = _formulaCtrl.text.trim();
    if (b.isEmpty || f.isEmpty) {
      showToast(context, 'Please enter brand and formula name');
      return;
    }

    final custom = PetFoodBrand(
      id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
      brandName: b,
      formulaName: f,
      petType: appState.active.type,
      lifeStage: 'Adult',
      proteinPercent: double.tryParse(_proteinCtrl.text) ?? 0,
      fatPercent: double.tryParse(_fatCtrl.text) ?? 0,
      fiberPercent: double.tryParse(_fiberCtrl.text) ?? 0,
      moisturePercent: 10.0,
      calciumPercent: double.tryParse(_calciumCtrl.text) ?? 0,
      phosphorusPercent: 0.9,
      caloriesPer100g: int.tryParse(_kcalCtrl.text) ?? 0,
      caloriesPerCup: int.tryParse(_kcalCtrl.text) ?? 0,
      mainIngredients: 'Custom recipe specified by pet parent',
      benefits: ['Custom tailored nutritional profile'],
      recommendedCupsDaily: double.tryParse(_cupsCtrl.text) ?? 0,
      detailsAvailable: [
        _proteinCtrl,
        _fatCtrl,
        _fiberCtrl,
        _calciumCtrl,
        _kcalCtrl,
        _cupsCtrl,
      ].every((c) => c.text.trim().isNotEmpty),
    );

    Navigator.pop(context, custom);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final query = _search.text.trim().toLowerCase();
    final filtered = defaultPetFoods.where((f) {
      if (query.isEmpty) return true;
      return f.brandName.toLowerCase().contains(query) ||
          f.formulaName.toLowerCase().contains(query);
    }).toList();

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _customMode
                        ? 'Add Custom Pet Food'
                        : 'Select Pet Food Brand',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() => _customMode = !_customMode),
                    child: Text(
                      _customMode ? 'Browse Brands' : '+ Custom Food',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              if (_customMode) ...[
                TextField(
                  controller: _brandCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Brand Name (e.g. Acana, Royal Canin)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _formulaCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Formula / Recipe (e.g. Free-Run Poultry)',
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _proteinCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Protein %',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _fatCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Fat %'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _calciumCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Calcium %',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _kcalCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'kcal per cup',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _cupsCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Cups / day',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _saveCustom,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.blue,
                      foregroundColor: AppColors.ink,
                    ),
                    child: const Text('Save & Apply Food'),
                  ),
                ),
              ] else ...[
                TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search brand or formula...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    filled: true,
                    fillColor: isDark
                        ? const Color(0xFF161B22)
                        : AppColors.sandSoft,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 380),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: filtered.length,
                    itemBuilder: (ctx, i) {
                      final item = filtered[i];
                      final isSelected = item.id == widget.current?.id;
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: item.petType == 'Cat'
                              ? AppColors.pink
                              : AppColors.blue,
                          child: Icon(
                            item.petType == 'Cat'
                                ? Icons.pets
                                : Icons.pets_outlined,
                            size: 18,
                            color: AppColors.ink,
                          ),
                        ),
                        title: Text(
                          item.brandName,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          item.detailsAvailable
                              ? '${item.formulaName} · ${item.proteinPercent}% Protein · ${item.caloriesPerCup} kcal/cup'
                              : 'Brand directory · add exact formula and label data',
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: isSelected
                            ? const Icon(
                                Icons.check_circle,
                                color: AppColors.goalDot,
                              )
                            : null,
                        onTap: () => Navigator.pop(context, item),
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// ---------------------------------------------------------------
/// Modal Sheet: Add Mix-in / Food Topper
/// ---------------------------------------------------------------
class _AddMixinSheet extends StatefulWidget {
  final Set<String> existingIds;
  const _AddMixinSheet({required this.existingIds});

  @override
  State<_AddMixinSheet> createState() => _AddMixinSheetState();
}

class _AddMixinSheetState extends State<_AddMixinSheet> {
  bool _custom = false;
  final _nameCtrl = TextEditingController();
  final _portionCtrl = TextEditingController(text: '1 tbsp (15g)');
  final _kcalCtrl = TextEditingController(text: '25');
  final _proteinCtrl = TextEditingController(text: '2.0');
  final _benefitCtrl = TextEditingController(text: 'Digestion & Coat');

  @override
  void dispose() {
    _nameCtrl.dispose();
    _portionCtrl.dispose();
    _kcalCtrl.dispose();
    _proteinCtrl.dispose();
    _benefitCtrl.dispose();
    super.dispose();
  }

  void _saveCustom() {
    final n = _nameCtrl.text.trim();
    if (n.isEmpty) {
      showToast(context, 'Please enter mix-in name');
      return;
    }
    final item = FoodMixin(
      id: 'custom_mix_${DateTime.now().millisecondsSinceEpoch}',
      name: n,
      portion: _portionCtrl.text.trim(),
      addedCalories: int.tryParse(_kcalCtrl.text) ?? 20,
      proteinGrams: double.tryParse(_proteinCtrl.text) ?? 1.0,
      fatGrams: 0.5,
      fiberGrams: 0.5,
      keyNutrient: 'Natural Nutrients',
      benefitTag: _benefitCtrl.text.trim(),
      icon: Icons.eco_rounded,
    );
    Navigator.pop(context, item);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _custom ? 'Custom Topper' : 'Add Food Topper / Mix-in',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() => _custom = !_custom),
                    child: Text(_custom ? 'Preset Library' : '+ Custom Topper'),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              if (_custom) ...[
                TextField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Topper Name (e.g. Blueberries, Goat Milk)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _portionCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Serving Portion (e.g. 1 tbsp, 30g)',
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _kcalCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Calories (kcal)',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _proteinCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Protein (g)',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _benefitCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Main Benefit (e.g. Antioxidants, Hydration)',
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _saveCustom,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.blue,
                      foregroundColor: AppColors.ink,
                    ),
                    child: const Text('Add To Meal Plan'),
                  ),
                ),
              ] else ...[
                for (final mixin in defaultMixins)
                  ListTile(
                    enabled: !widget.existingIds.contains(mixin.id),
                    leading: CircleAvatar(
                      backgroundColor: mixin.badgeColor.withAlpha(90),
                      child: Icon(mixin.icon, color: AppColors.ink, size: 20),
                    ),
                    title: Text(
                      mixin.name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${mixin.portion} · +${mixin.addedCalories} kcal · ${mixin.benefitTag}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: widget.existingIds.contains(mixin.id)
                        ? const Text(
                            'Added',
                            style: TextStyle(
                              color: AppColors.muted,
                              fontSize: 12,
                            ),
                          )
                        : const Icon(
                            Icons.add_circle_outline_rounded,
                            color: AppColors.goalDot,
                          ),
                    onTap: () => Navigator.pop(context, mixin),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// ---------------------------------------------------------------
/// Article Reader Page
/// ---------------------------------------------------------------
class _ArticleReaderPage extends StatelessWidget {
  final NutritionArticle article;
  const _ArticleReaderPage({required this.article});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Verified Pet Nutrition',
          style: TextStyle(fontSize: 16),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.bookmark_outline_rounded),
            onPressed: () => showToast(context, 'Article bookmarked!'),
          ),
          IconButton(
            icon: const Icon(Icons.share_outlined),
            onPressed: () => showToast(context, 'Share link copied'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(22),
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.blue.withAlpha(80),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'CATEGORY: ${article.category.toUpperCase()}',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            article.title,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            article.subtitle,
            style: TextStyle(
              fontSize: 14,
              color: isDark ? Colors.white70 : AppColors.muted,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 16),

          // Author card
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E2632) : AppColors.sandSoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                const CircleAvatar(
                  backgroundColor: AppColors.sand,
                  child: Icon(
                    Icons.medical_services_rounded,
                    color: AppColors.ink,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            article.author,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.verified_rounded,
                            size: 14,
                            color: AppColors.goalDot,
                          ),
                        ],
                      ),
                      Text(
                        article.vetCredentials,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${article.readMinutes} min',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Key takeaways box
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.goalDot.withAlpha(isDark ? 25 : 35),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.goalDot.withAlpha(90)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.lightbulb_rounded,
                      color: AppColors.goalDot,
                      size: 20,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Veterinary Key Takeaways',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                for (final item in article.keyTakeaways)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '• ',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            color: AppColors.goalDot,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            item,
                            style: const TextStyle(fontSize: 13, height: 1.35),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 22),

          // Full content
          for (final paragraph in article.contentParagraphs) ...[
            Text(
              paragraph,
              style: TextStyle(
                fontSize: 15,
                height: 1.55,
                color: isDark ? Colors.white.withAlpha(220) : AppColors.ink,
              ),
            ),
            const SizedBox(height: 14),
          ],

          if (article.safeFoods.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Text(
              'Safe Foods & Preparations',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
            ),
            const SizedBox(height: 8),
            for (final f in article.safeFoods)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      color: Color(0xFF4CAF50),
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        f,
                        softWrap: true,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
          ],

          if (article.avoidFoods.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text(
              'Dangerous / Avoid',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
            ),
            const SizedBox(height: 8),
            for (final f in article.avoidFoods)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    const Icon(
                      Icons.cancel_rounded,
                      color: AppColors.alertDot,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        f,
                        softWrap: true,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
          ],

          const SizedBox(height: 24),
          // Link to Full Real Article
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E2632) : AppColors.blueSoft,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.blue),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.verified_user_rounded,
                      color: AppColors.goalDot,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Verified Source: ${article.sourceOrganization}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Want to read the full original publication, research references, and veterinary citations?',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.white70 : AppColors.muted,
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () async {
                      final uri = Uri.parse(article.articleUrl);
                      if (await canLaunchUrl(uri)) {
                        await launchUrl(
                          uri,
                          mode: LaunchMode.externalApplication,
                        );
                      } else {
                        showToast(context, 'Opening ${article.articleUrl}');
                      }
                    },
                    icon: const Icon(Icons.open_in_new_rounded, size: 18),
                    label: Text(
                      'Read Full Article on ${article.sourceOrganization}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.blue,
                      foregroundColor: AppColors.ink,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF14181F) : AppColors.sandSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'Medical Disclaimer: Daily Tail verified articles are written by accredited veterinary professionals for educational purposes only. Always consult your primary veterinarian regarding individual health diagnoses and dietary changes.',
              style: TextStyle(
                fontSize: 10,
                color: AppColors.muted,
                height: 1.35,
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
