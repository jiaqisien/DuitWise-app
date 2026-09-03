import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/firebase/firebase_providers.dart';
import '../../authentication/application/authentication_providers.dart';
import '../data/data_sources/firestore_personal_transaction_data_source.dart';
import '../data/repositories/firestore_personal_transaction_repository.dart';
import '../domain/entities/personal_transaction.dart';
import '../domain/repositories/personal_transaction_repository.dart';
import 'use_cases/create_personal_transaction.dart';
import 'use_cases/delete_personal_transaction.dart';
import 'use_cases/get_personal_transaction.dart';
import 'use_cases/update_personal_transaction.dart';
import 'use_cases/watch_personal_transactions.dart';

final personalTransactionDataSourceProvider =
    Provider<FirestorePersonalTransactionDataSource>((ref) {
      return FirestorePersonalTransactionDataSource(
        ref.watch(firebaseFirestoreProvider),
      );
    });

final personalTransactionRepositoryProvider =
    Provider<PersonalTransactionRepository>((ref) {
      return FirestorePersonalTransactionRepository(
        ref.watch(personalTransactionDataSourceProvider),
      );
    });

final createPersonalTransactionProvider = Provider<CreatePersonalTransaction>((
  ref,
) {
  return CreatePersonalTransaction(
    ref.watch(personalTransactionRepositoryProvider),
  );
});

final watchPersonalTransactionsProvider = Provider<WatchPersonalTransactions>((
  ref,
) {
  return WatchPersonalTransactions(
    ref.watch(personalTransactionRepositoryProvider),
  );
});

final getPersonalTransactionProvider = Provider<GetPersonalTransaction>((ref) {
  return GetPersonalTransaction(
    ref.watch(personalTransactionRepositoryProvider),
  );
});

final updatePersonalTransactionProvider = Provider<UpdatePersonalTransaction>((
  ref,
) {
  return UpdatePersonalTransaction(
    ref.watch(personalTransactionRepositoryProvider),
  );
});

final deletePersonalTransactionProvider = Provider<DeletePersonalTransaction>((
  ref,
) {
  return DeletePersonalTransaction(
    ref.watch(personalTransactionRepositoryProvider),
  );
});

final personalTransactionsProvider =
    StreamProvider.autoDispose<List<PersonalTransaction>>((ref) {
      final authenticationState = ref.watch(authenticationStateProvider);
      final authenticatedUser = authenticationState.value;

      if (authenticatedUser == null) {
        return const Stream<List<PersonalTransaction>>.empty();
      }

      return ref.watch(watchPersonalTransactionsProvider)(
        ownerId: authenticatedUser.uid,
      );
    });
