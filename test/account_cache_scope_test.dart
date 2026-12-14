import 'package:flutter_test/flutter_test.dart';
import 'package:ramro_postal_service/core/models/user_model.dart';
import 'package:ramro_postal_service/core/storage/account_cache_scope.dart';

void main() {
  test('normalizes role and phone for every authenticated cache', () {
    final scope = AccountCacheScope.fromUser(
      UserData(phone: '98 (000)-00 001'),
      role: ' Driver ',
    );

    expect(scope?.suffix, 'driver_9800000001');
    expect(scope?.profileIdentity, 'phone:9800000001');
  });

  test('uses normalized email only when phone is unavailable', () {
    final scope = AccountCacheScope.fromUser(
      UserData(email: ' Person@Example.COM '),
      role: 'USER',
    );

    expect(scope?.suffix, 'user_person@example.com');
    expect(scope?.profileIdentity, 'email:person@example.com');
  });

  test('fails closed when identity is incomplete', () {
    expect(AccountCacheScope.fromUser(UserData(), role: 'user'), isNull);
    expect(
      AccountCacheScope.fromUser(UserData(phone: '9800000001'), role: null),
      isNull,
    );
    expect(
      AccountCacheScope.fromUser(
        UserData(phone: '9800000001'),
        role: 'merchant',
      ),
      isNull,
    );
  });

  test('compares normalized account scopes by value', () {
    final first = AccountCacheScope.fromUser(
      UserData(phone: '98 (000)-00 001'),
      role: ' Driver ',
    );
    final second = AccountCacheScope.fromUser(
      UserData(phone: '9800000001'),
      role: 'driver',
    );

    expect(first, second);
    expect(first.hashCode, second.hashCode);
  });
}
