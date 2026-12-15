import 'package:bonkuin/data/models/split_bill_history.dart';
import 'package:bonkuin/data/repositories/split_bill_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SplitBillHistoryState {
  const SplitBillHistoryState({
    this.items = const [],
    this.nextBeforeId,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.errorMessage,
    this.failedToLoadMore = false,
  });

  final List<SplitBillSummary> items;
  final int? nextBeforeId;
  final bool isLoading;
  final bool isLoadingMore;
  final String? errorMessage;
  final bool failedToLoadMore;
}

class SplitBillHistoryCubit extends Cubit<SplitBillHistoryState> {
  SplitBillHistoryCubit(this.repository) : super(const SplitBillHistoryState());

  final SplitBillRepository repository;
  int _generation = 0;

  Future<void> refresh() async {
    if (isClosed) return;
    final generation = ++_generation;
    emit(
      SplitBillHistoryState(
        items: state.items,
        nextBeforeId: state.nextBeforeId,
        isLoading: true,
      ),
    );
    try {
      final page = await repository.fetchHistory();
      if (isClosed || generation != _generation) return;
      emit(
        SplitBillHistoryState(
          items: page.items,
          nextBeforeId: page.nextBeforeId,
        ),
      );
    } catch (error) {
      if (isClosed || generation != _generation) return;
      emit(
        SplitBillHistoryState(
          items: state.items,
          nextBeforeId: state.nextBeforeId,
          errorMessage: error.toString(),
        ),
      );
    }
  }

  Future<void> loadMore() async {
    if (isClosed ||
        state.isLoading ||
        state.isLoadingMore ||
        state.nextBeforeId == null) {
      return;
    }
    final generation = _generation;
    final beforeId = state.nextBeforeId!;
    emit(
      SplitBillHistoryState(
        items: state.items,
        nextBeforeId: beforeId,
        isLoadingMore: true,
      ),
    );
    try {
      final page = await repository.fetchHistory(beforeId: beforeId);
      if (isClosed || generation != _generation) return;
      final seen = state.items.map((bill) => bill.id).toSet();
      emit(
        SplitBillHistoryState(
          items: List.unmodifiable([
            ...state.items,
            ...page.items.where((bill) => seen.add(bill.id)),
          ]),
          nextBeforeId: page.nextBeforeId,
        ),
      );
    } catch (error) {
      if (isClosed || generation != _generation) return;
      emit(
        SplitBillHistoryState(
          items: state.items,
          nextBeforeId: beforeId,
          errorMessage: error.toString(),
          failedToLoadMore: true,
        ),
      );
    }
  }
}
