import 'package:flutter/material.dart';

// --- Midabada rasmiga ah ---
const kPrimaryColor = Color(0xFF843667);
const kSecondaryColor = Color(0xFF022238);
const kThirdColor = Color(0xFFFFDCBC);
const kLightBackground = Color(0xFFF5F5F5); // Wax yar baa la madooveeyey si uu u cadaado
const kWhiteColor = Colors.white;
const kBlackColor = Colors.black; // Madow saafi ah

class AppTheme {
  // Ciwaannada waaweyn
  static const kBigTitle = TextStyle(
    color: kWhiteColor,
    fontSize: 25,
    fontWeight: FontWeight.bold,
  );

  // Ciwaannada dhex-dhexaadka ah (Madow Saafi ah)
  static const kHeadingOne = TextStyle(
    color: kBlackColor, 
    fontSize: 20,
    fontWeight: FontWeight.bold,
  );

  static const kSeeAllText = TextStyle(
    color: kPrimaryColor,
    fontWeight: FontWeight.bold,
  );

  // Qoraalka jirka (Halkan waxaan ka saaray Grey-gii, waxaan ku beddelay Madow)
  static final kBodyText = TextStyle(
    color: kBlackColor, // Hadda waa madow saafi ah, ma ahan grey
    fontSize: 13,       // Wax yar baa la weyneeyey si loo arko
    fontWeight: FontWeight.w500, // Wax yar baa la buuriyey (Medium)
  );

  // Qoraalka kaararka (Madow Saafi ah)
  static const kCardTitle = TextStyle(
    color: kBlackColor,
    fontSize: 16,
    fontWeight: FontWeight.bold,
  );

  // Haddii aad u baahato qoraal aad u yar laakiin madow ah
  static const kSmallText = TextStyle(
    color: kBlackColor,
    fontSize: 11,
    fontWeight: FontWeight.bold,
  );
}