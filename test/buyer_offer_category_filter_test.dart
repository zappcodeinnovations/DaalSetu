import 'package:daalsetu/modules/buyer/offers/controller/buyer_offers_controller.dart';
import 'package:daalsetu/modules/buyer/offers/model/buyer_offer_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

void main() {
  test('the offer category filter is built from the offers loaded and narrows the list', () {
    // Not put into GetX: no network load, no timers.
    final controller = BuyerOffersController(offerType: 'all');
    BuyerOfferModel offer(int id, String category) =>
        BuyerOfferModel.fromJson({'id': id, 'title': 'Offer $id', 'category_name': category});
    controller.allOffersList.assignAll([offer(1, 'Toor Dal'), offer(2, 'Chana Dal'), offer(3, 'Chana Dal')]);
    controller.searchOffers('');

    expect(controller.categoryOptions, ['Chana Dal', 'Toor Dal']);
    expect(controller.offersList.length, 3);

    controller.filterByCategory('Chana Dal');
    expect(controller.offersList.map((o) => o.id), [2, 3]);

    // The search works inside the chosen category.
    controller.searchOffers('Offer 3');
    expect(controller.offersList.map((o) => o.id), [3]);

    // The category's offers are gone after a refresh: the filter lets go.
    controller.allOffersList.assignAll([offer(1, 'Toor Dal')]);
    controller.searchOffers('');
    expect(controller.selectedCategory.value, '');
    expect(controller.offersList.map((o) => o.id), [1]);
  });
}
