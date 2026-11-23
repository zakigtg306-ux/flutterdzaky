import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodstore/resource/model/checkout_model.dart';
import 'package:flutter_foodstore/resource/remote/checkout_remote_resource.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:uuid/uuid.dart';

part 'checkout_state.dart';
part 'checkout_cubit.freezed.dart';

class CheckoutCubit extends Cubit<CheckoutState> {
  final CheckoutRemoteResource checkoutRemoteResource;

  CheckoutCubit(this.checkoutRemoteResource)
      : super(const CheckoutState.initial());

  String? _idempotencyKey;

  void checkout(CheckoutModel checkout) async {
    if (state.maybeWhen(
      loading: () => true,
      orElse: () => false,
    )) {
      return;
    }

    _idempotencyKey ??= const Uuid().v4();

    emit(const CheckoutState.loading());

    final result = await checkoutRemoteResource.checkOut(
      checkout,
      _idempotencyKey!,
    );

    result.fold(
      (error) {
        emit(CheckoutState.error(error));
      },
      (snapToken) {
        _idempotencyKey = null;
        emit(CheckoutState.success(snapToken));
      },
    );
  }
}
