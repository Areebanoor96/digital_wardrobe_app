import 'package:digital_wardrobe_app/core/providers/app_providers.dart';
import 'package:digital_wardrobe_app/data/models/family_member.dart';
import 'package:digital_wardrobe_app/data/models/garment.dart';
import 'package:digital_wardrobe_app/data/models/outfit.dart';
import 'package:digital_wardrobe_app/data/repositories/outfit_repository.dart';
import 'package:digital_wardrobe_app/features/ootd/providers/ootd_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeOutfitRepository implements OutfitRepository {
  final List<Outfit> stored = <Outfit>[];
  int _counter = 0;

  @override
  Future<List<Outfit>> fetchOutfits({required String memberId}) async {
    return List<Outfit>.from(stored);
  }

  @override
  Future<Outfit> saveOutfit({
    required String memberId,
    required String name,
    required List<String> garmentIds,
    String? occasion,
    String? coverPhotoUrl,
  }) async {
    _counter++;
    final Outfit created = Outfit(
      id: 'outfit-$_counter',
      memberId: memberId,
      name: name,
      garmentIds: garmentIds,
      occasion: occasion,
      coverPhotoUrl: coverPhotoUrl,
    );
    stored.add(created);
    return created;
  }

  @override
  Future<void> deleteOutfit({
    required String outfitId,
    required String memberId,
  }) async {
    stored.removeWhere(
      (Outfit o) => o.id == outfitId && o.memberId == memberId,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  const FamilyMember member = FamilyMember(
    id: 'member-1',
    name: 'Test',
    relationship: RelationshipType.self,
  );

  const List<Garment> garments = <Garment>[
    Garment(
      id: 'top-1',
      name: 'White Shirt',
      category: GarmentCategory.top,
      photoPaths: <String>[],
      photoUrls: <String>[],
      memberId: 'member-1',
    ),
    Garment(
      id: 'bottom-1',
      name: 'Black Pants',
      category: GarmentCategory.bottom,
      photoPaths: <String>[],
      photoUrls: <String>[],
      memberId: 'member-1',
    ),
    Garment(
      id: 'shoe-1',
      name: 'Sneakers',
      category: GarmentCategory.shoe,
      photoPaths: <String>[],
      photoUrls: <String>[],
      memberId: 'member-1',
    ),
  ];

  test(
    'toggleSaveOutfit saves once with clean default title and unsaves without duplicates',
    () async {
      final _FakeOutfitRepository fakeRepo = _FakeOutfitRepository();
      final ProviderContainer container = ProviderContainer(
        overrides: <Override>[
          selectedFamilyMemberProvider.overrideWith((Ref ref) => member),
          outfitRepositoryProvider.overrideWithValue(fakeRepo),
          outfitsProvider.overrideWith(
            (Ref ref) => fakeRepo.fetchOutfits(memberId: member.id),
          ),
        ],
      );
      addTearDown(container.dispose);

      // Warm outfitsProvider.
      await container.read(outfitsProvider.future);

      // First tap saves with auto-generated garment title.
      final bool? firstResult = await container
          .read(ootdActionControllerProvider.notifier)
          .toggleSaveOutfit(garments);
      expect(firstResult, isTrue);
      expect(fakeRepo.stored, hasLength(1));
      expect(fakeRepo.stored.single.name, 'White Shirt + Black Pants (+1)');

      // Wait for invalidated outfitsProvider to reload.
      await container.read(outfitsProvider.future);

      // Second tap (even with reordered garments) unsaves rather than duplicating.
      final bool? secondResult = await container
          .read(ootdActionControllerProvider.notifier)
          .toggleSaveOutfit(garments.reversed.toList());
      expect(secondResult, isFalse);
      expect(fakeRepo.stored, isEmpty);
    },
  );
}
