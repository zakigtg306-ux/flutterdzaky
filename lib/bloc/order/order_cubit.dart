import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodstore/resource/model/order_model.dart';
import 'package:flutter_foodstore/resource/remote/order_remote_resource.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'order_state.dart';
part 'order_cubit.freezed.dart';

class OrderCubit extends Cubit<OrderState> {
  final OrderRemoteResource orderRemoteResource;

  OrderCubit(this.orderRemoteResource) : super(OrderState.initial());

  int _currentPage = 1;
  bool _hasMore = true;
  bool _isFetching = false;

  final List<OrderModel> _orders = [];

  Future<void> fetchOrders({
    bool isRefresh = false,
    bool isFetching = false,
  }) async {
    // Hindari request bersamaan.
    if (_isFetching) return;

    // Reset pagination ketika refresh.
    if (isRefresh) {
      _currentPage = 1;
      _hasMore = true;
      _orders.clear();
    }

    // Jika tidak ada halaman berikutnya.
    if (!_hasMore) {
      emit(
        OrderState.loadedOrder(
          List<OrderModel>.from(_orders),
          hasMore: false,
        ),
      );
      return;
    }

    _isFetching = true;

    if (_orders.isEmpty) {
      emit(OrderState.loading());
    }

    try {
      final result = await orderRemoteResource.fetchOrders(
        page: _currentPage,
      );

      result.fold(
        (error) {
          emit(OrderState.error(error));
        },
        (paging) {
         final List<OrderModel> newOrders =
            (paging.data ?? []).cast<OrderModel>();

          if (_currentPage == 1) {
            _orders
              ..clear()
              ..addAll(newOrders);
          } else {
            for (final order in newOrders) {
              final alreadyExists = _orders.any(
                (existing) => existing.id == order.id,
              );

              if (!alreadyExists) {
                _orders.add(order);
              }
            }
          }

          // Gunakan nextPageUrl dari respons Laravel.
          _hasMore = paging.nextPageUrl != null;

          if (_hasMore) {
            _currentPage++;
          }

          emit(
            OrderState.loadedOrder(
              List<OrderModel>.from(_orders),
              hasMore: _hasMore,
            ),
          );
        },
      );
    } catch (e) {
      emit(OrderState.error(e.toString()));
    } finally {
      _isFetching = false;
    }
  }

  Future<void> detailOrder(String snapToken) async {
    emit(OrderState.loading());

    final result = await orderRemoteResource.detailOrder(snapToken);

    result.fold(
      (error) => emit(OrderState.error(error)),
      (order) => emit(OrderState.detail(order)),
    );
  }
}
