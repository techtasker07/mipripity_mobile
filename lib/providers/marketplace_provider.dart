import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/marketplace_listing.dart';

class MarketplaceProvider with ChangeNotifier {
  final SupabaseClient _supabase = Supabase.instance.client;

  List<MarketplaceListing> _listings = [];
  bool _isLoading = false;
  String? _error;

  List<MarketplaceListing> get listings => _listings;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> fetchListings() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final listingsResp = await _supabase
          .from('marketplace_listings')
          .select('*')
          .eq('is_active', true)
          .order('created_at', ascending: false);

      final rows = listingsResp as List;
      if (rows.isEmpty) {
        _listings = [];
        _isLoading = false;
        notifyListeners();
        return;
      }

      final ids = rows.map((r) => r['id'] as String).toList();

      final imagesResp = await _supabase
          .from('marketplace_images')
          .select('id, marketplace_listing_id, image_url, is_primary, display_order')
          .inFilter('marketplace_listing_id', ids)
          .order('display_order', ascending: true);

      final Map<String, List<Map<String, dynamic>>> imagesMap = {};
      for (final img in imagesResp as List) {
        final lid = img['marketplace_listing_id'] as String;
        imagesMap.putIfAbsent(lid, () => []).add(Map<String, dynamic>.from(img));
      }

      final listingTypeIds = rows
          .map((r) => r['listing_type_id'] as String?)
          .whereType<String>()
          .toSet()
          .toList();

      final Map<String, String> listingTypeNames = {};
      if (listingTypeIds.isNotEmpty) {
        final ltResp = await _supabase
            .from('listing_types')
            .select('id, name')
            .inFilter('id', listingTypeIds);
        for (final lt in ltResp as List) {
          listingTypeNames[lt['id'] as String] = lt['name'] as String;
        }
      }

      final propertyTypeIds = rows
          .map((r) => r['property_type_id'] as String?)
          .whereType<String>()
          .toSet()
          .toList();

      final Map<String, String> propertyTypeNames = {};
      if (propertyTypeIds.isNotEmpty) {
        final ptResp = await _supabase
            .from('property_types')
            .select('id, name')
            .inFilter('id', propertyTypeIds);
        for (final pt in ptResp as List) {
          propertyTypeNames[pt['id'] as String] = pt['name'] as String;
        }
      }

      final categoryIds = rows
          .map((r) => r['category_id'] as String?)
          .whereType<String>()
          .toSet()
          .toList();

      final Map<String, String> categoryNames = {};
      if (categoryIds.isNotEmpty) {
        final catResp = await _supabase
            .from('categories')
            .select('id, name')
            .inFilter('id', categoryIds);
        for (final cat in catResp as List) {
          categoryNames[cat['id'] as String] = cat['name'] as String;
        }
      }

      _listings = rows.map((row) {
        final data = Map<String, dynamic>.from(row);
        final id = data['id'] as String;

        data['listing_type'] = {
          'name': listingTypeNames[data['listing_type_id']] ?? 'For Sale'
        };
        data['property_type'] = {
          'name': propertyTypeNames[data['property_type_id']] ?? ''
        };
        data['category'] = {
          'name': categoryNames[data['category_id']] ?? ''
        };
        data['marketplace_images'] = imagesMap[id] ?? [];

        return MarketplaceListing.fromJson(data);
      }).toList();

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<MarketplaceListing?> getListingById(String id) async {
    try {
      final resp = await _supabase
          .from('marketplace_listings')
          .select('*')
          .eq('id', id)
          .single();

      final data = Map<String, dynamic>.from(resp);

      final futures = await Future.wait<dynamic>([
        data['listing_type_id'] != null
            ? _supabase
                .from('listing_types')
                .select('name')
                .eq('id', data['listing_type_id'])
                .maybeSingle()
            : Future<dynamic>.value(null),
        data['property_type_id'] != null
            ? _supabase
                .from('property_types')
                .select('name')
                .eq('id', data['property_type_id'])
                .maybeSingle()
            : Future<dynamic>.value(null),
        data['category_id'] != null
            ? _supabase
                .from('categories')
                .select('name')
                .eq('id', data['category_id'])
                .maybeSingle()
            : Future<dynamic>.value(null),
        _supabase
            .from('marketplace_images')
            .select('id, marketplace_listing_id, image_url, is_primary, display_order')
            .eq('marketplace_listing_id', id)
            .order('display_order', ascending: true),
      ]);

      data['listing_type'] = futures[0] ?? {'name': 'For Sale'};
      data['property_type'] = futures[1] ?? {'name': ''};
      data['category'] = futures[2] ?? {'name': ''};
      data['marketplace_images'] = futures[3] ?? [];

      return MarketplaceListing.fromJson(data);
    } catch (e) {
      debugPrint('Error fetching listing: $e');
      return null;
    }
  }
}
