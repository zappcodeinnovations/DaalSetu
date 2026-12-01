import 'package:get/get.dart';
import 'package:flutter/material.dart';
import '../../../routes/app_routes.dart';
import '../../../utils/app_preferences.dart';
import '../model/onboarding_model.dart';

class OnboardingController extends GetxController {
  final PageController pageController = PageController();

  int currentPage = 0;

  final List<OnboardingModel> pages = [
    OnboardingModel(
      title: "Welcome to DaalSetu",
      description: "Buy & sell supplies easily.",
      image: "assets/images/onboard1.png",
    ),
    OnboardingModel(
      title: "Secure Businesses",
      description: "Effortlessly track contracts and secure businesses.",
      image: "assets/images/onboard2.png",
    ),
    OnboardingModel(
      title: "Multi Role Platform",
      description: "Buyers, Sellers & Transporters in one app.",
      image: "assets/images/onboard3.png",
    ),
  ];

  Future<void> completeOnboarding() async {
    await AppPreferences.setOnboardingCompleted();

    // Navigate using GetX
    Get.offAllNamed(AppRoutes.login);
  }
}
