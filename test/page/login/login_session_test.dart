import 'package:flutter_test/flutter_test.dart';
import 'package:gsy_github_app_flutter/common/config/config.dart';
import 'package:gsy_github_app_flutter/common/local/local_storage.dart';
import 'package:gsy_github_app_flutter/common/net/api.dart';
import 'package:gsy_github_app_flutter/common/repositories/data_result.dart';
import 'package:gsy_github_app_flutter/common/repositories/user_repository.dart';
import 'package:gsy_github_app_flutter/model/user.dart';
import 'package:gsy_github_app_flutter/redux/gsy_state.dart';
import 'package:gsy_github_app_flutter/redux/user_redux.dart';
import 'package:redux/redux.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Store<GSYState> store;
  final updates = <UpdateUserAction>[];
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    updates.clear();
    store = Store<GSYState>((state, action) {
      if (action is UpdateUserAction) updates.add(action);
      return state;
    }, initialState: GSYState());
    addTearDown(store.teardown);
  });

  test('#949 profile parsing failure rolls back both token stores', () async {
    await expectLater(
      UserRepository.loginWithToken(
        'fixture',
        store,
        fetchProfile: () async {
          expect(await httpManager.getAuthorization(), 'token fixture');
          throw const FormatException('invalid fixture');
        },
      ),
      throwsFormatException,
    );
    expect(await LocalStorage.get(Config.TOKEN_KEY), isNull);
    expect(await httpManager.getAuthorization(), isNull);
    expect(updates, isEmpty);
  });

  test(
    '#949 failed profile can be retried, only success updates the store',
    () async {
      final failure = await UserRepository.loginWithToken(
        'fixture',
        store,
        fetchProfile: () async => DataResult(null, false, code: 401),
      );
      expect(failure.result, isFalse);
      expect(failure.code, 401);
      expect(await LocalStorage.get(Config.TOKEN_KEY), isNull);
      expect(updates, isEmpty);

      final user = User.empty()..login = 'reader';
      final success = await UserRepository.loginWithToken(
        'Bearer fixture-retry',
        store,
        fetchProfile: () async => DataResult(user, true, code: 200),
      );
      expect(success.result, isTrue);
      expect(updates.single.userInfo, same(user));
      expect(await LocalStorage.get(Config.TOKEN_KEY), 'token fixture-retry');
    },
  );
}
