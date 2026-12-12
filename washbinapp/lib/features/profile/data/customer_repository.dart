import 'package:washbinapp/core/api/api_client.dart';
import 'package:washbinapp/features/profile/domain/customer.dart';

/// Reads and writes the signed-in customer's profile.
///
/// The server derives the customer id from the bearer token. No user-provided
/// id is sent, so one customer cannot ask for another customer's profile.
class CustomerRepository {
  CustomerRepository({required ApiClient apiClient}) : _api = apiClient;

  final ApiClient _api;

  Future<Customer> getCustomer() async {
    final json = await _api.getJson('/customers/me');
    return Customer.fromJson(json);
  }

  Future<Customer> updateCustomer({
    String? name,
    String? email,
    String? profileImage,
  }) async {
    final json = await _api.patchJson('/customers/me', {
      if (name != null) 'name': name.trim(),
      if (email != null) 'email': email.trim(),
      'profileImage': ?profileImage,
    });

    return Customer.fromJson(json);
  }
}
